import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money.dart';
import '../../../data/api/auth_api.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/sales_repository.dart';
import '../../../data/sync/sync_engine.dart';
import '../../auth/application/session_controller.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(databaseProvider)),
);
final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SalesRepository(ref.watch(databaseProvider)),
);

final syncGatewayProvider = Provider<SyncGateway>((ref) {
  final api = ref.watch(authApiProvider);
  if (api is HttpAuthApi) return HttpSyncGateway(api);
  throw StateError('syncGatewayProvider necesita HttpAuthApi o un reemplazo en pruebas');
});

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(db: ref.watch(databaseProvider), gateway: ref.watch(syncGatewayProvider)),
);

/// Sincronización automática (después de cada venta y cada minuto). Se desactiva en pruebas.
final autoSyncProvider = Provider<bool>((ref) => true);

/// ¿Puede este rol crear o editar productos? (MODULE_SPECS §0: dueño y administrador).
final canEditCatalogProvider = Provider<bool>((ref) {
  final role = ref.watch(sessionControllerProvider.select((s) => s.roleCode));
  return role == 'owner' || role == 'admin';
});

/// Sube cada vez que cambian los datos locales (operación propia o sincronización); las listas
/// (ventas del día, deudores, caja, gastos) lo observan para recargarse.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);

// ---------------------------------------------------------------------------------------- catálogo

class CatalogController extends AsyncNotifier<List<ProductView>> {
  String _query = '';

  @override
  Future<List<ProductView>> build() => ref.read(catalogRepositoryProvider).products(query: _query);

  Future<void> reload() async =>
      state = AsyncData(await ref.read(catalogRepositoryProvider).products(query: _query));

  Future<void> search(String query) async {
    _query = query;
    await reload();
  }

  /// Alta rápida. Devuelve un mensaje de error para mostrar, o `null` si salió bien.
  Future<String?> create({
    required String name,
    required String price,
    String? stock,
    bool favorite = true,
  }) async {
    try {
      await ref
          .read(catalogRepositoryProvider)
          .createProduct(name: name, price: price, initialStock: stock, favorite: favorite);
    } on CatalogException catch (e) {
      return e.message;
    }
    await reload();
    unawaited(ref.read(syncStatusProvider.notifier).syncSoon());
    return null;
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogController, List<ProductView>>(CatalogController.new);

// ---------------------------------------------------------------------------------------- carrito

class CartController extends Notifier<List<CartLine>> {
  @override
  List<CartLine> build() => const [];

  void add(ProductView p) {
    final i = state.indexWhere((l) => l.variantId == p.variantId);
    if (i >= 0) {
      final updated = [...state];
      updated[i] = state[i].withQuantity(state[i].quantity + Decimal.one);
      state = updated;
    } else {
      state = [
        ...state,
        CartLine(
          variantId: p.variantId,
          description: p.name,
          quantity: Decimal.one,
          unitPrice: p.price,
          tracksStock: p.tracksStock,
          igvAffectationCode: p.igvAffectationCode,
        ),
      ];
    }
  }

  void decrement(String variantId) {
    final i = state.indexWhere((l) => l.variantId == variantId);
    if (i < 0) return;
    final q = state[i].quantity - Decimal.one;
    final updated = [...state];
    if (q <= Decimal.zero) {
      updated.removeAt(i);
    } else {
      updated[i] = state[i].withQuantity(q);
    }
    state = updated;
  }

  void clear() => state = const [];
}

final cartProvider = NotifierProvider<CartController, List<CartLine>>(CartController.new);

final cartTotalProvider = Provider<Decimal>(
  (ref) => sumLines(ref.watch(cartProvider).map((l) => l.amounts)).total,
);

// ------------------------------------------------------------------------------------------ cobro

class Checkout {
  Checkout(this.ref);
  final Ref ref;

  /// Registra la venta del carrito. Sin conexión funciona igual; se envía después.
  Future<SaleResult> pay(List<PaymentInput> payments, {String? customerId}) async {
    final result = await ref
        .read(salesRepositoryProvider)
        .completeSale(ref.read(cartProvider), payments, customerId: customerId);
    ref.read(cartProvider.notifier).clear();
    await ref.read(catalogProvider.notifier).reload();
    ref.read(dataVersionProvider.notifier).bump();
    unawaited(ref.read(syncStatusProvider.notifier).syncSoon());
    return result;
  }
}

final checkoutProvider = Provider<Checkout>(Checkout.new);

final todaySummaryProvider = FutureProvider<({int count, Decimal total})>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(salesRepositoryProvider).todaySummary();
});

// ---------------------------------------------------------------------------------- sincronización

class SyncStatus {
  const SyncStatus({
    this.pending = 0,
    this.rejected = 0,
    this.running = false,
    this.lastSyncAt,
    this.lastError,
  });

  final int pending;
  final int rejected;
  final bool running;
  final DateTime? lastSyncAt;
  final String? lastError;

  bool get allSaved => pending == 0 && rejected == 0;
}

class SyncStatusController extends Notifier<SyncStatus> {
  Timer? _periodic;
  Timer? _soon;

  @override
  SyncStatus build() {
    ref.onDispose(() {
      _periodic?.cancel();
      _soon?.cancel();
    });
    if (ref.watch(autoSyncProvider)) {
      _periodic = Timer.periodic(const Duration(minutes: 1), (_) => syncNow());
    }
    Future.microtask(refreshCounts);
    return const SyncStatus();
  }

  Future<void> refreshCounts() async {
    final db = ref.read(databaseProvider);
    state = SyncStatus(
      pending: await db.unsyncedCount(),
      rejected: (await db.rejectedOps()).length,
      running: state.running,
      lastSyncAt: state.lastSyncAt,
      lastError: state.lastError,
    );
  }

  /// Programa una sincronización en 2 s (agrupa varias ventas seguidas).
  Future<void> syncSoon() async {
    await refreshCounts();
    if (!ref.read(autoSyncProvider)) return;
    _soon?.cancel();
    _soon = Timer(const Duration(seconds: 2), () => syncNow());
  }

  Future<SyncReport> syncNow({bool force = false}) async {
    state = SyncStatus(
      pending: state.pending,
      rejected: state.rejected,
      running: true,
      lastSyncAt: state.lastSyncAt,
    );
    final report = await ref.read(syncEngineProvider).syncNow(force: force);
    final db = ref.read(databaseProvider);
    state = SyncStatus(
      pending: await db.unsyncedCount(),
      rejected: (await db.rejectedOps()).length,
      lastSyncAt: report.ok ? DateTime.now() : state.lastSyncAt,
      lastError: report.ok ? null : report.errorCode,
    );
    if (report.pulled > 0 || report.rejected > 0) await ref.read(catalogProvider.notifier).reload();
    ref.read(dataVersionProvider.notifier).bump();
    return report;
  }
}

final syncStatusProvider = NotifierProvider<SyncStatusController, SyncStatus>(SyncStatusController.new);
