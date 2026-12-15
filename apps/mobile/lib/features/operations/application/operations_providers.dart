import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/database.dart';
import '../../../data/operations_repository.dart';
import '../../auth/application/session_controller.dart';
import '../../sell/application/sell_providers.dart';

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepository(ref.watch(databaseProvider)),
);
final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(ref.watch(databaseProvider)),
);
final cashRepositoryProvider = Provider<CashRepository>((ref) => CashRepository(ref.watch(databaseProvider)));

bool _isManager(Ref ref) {
  final role = ref.watch(sessionControllerProvider.select((s) => s.roleCode));
  return role == 'owner' || role == 'admin';
}

/// Dueño y administrador: compras, conteos, gastos y anular sin pedir PIN (MODULE_SPECS §0).
/// Solo decide qué se muestra; el servidor vuelve a verificar cada permiso.
final isManagerProvider = Provider<bool>(_isManager);

final debtorsProvider = FutureProvider<List<LocalCustomer>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(customerRepositoryProvider).debtors();
});
final customersProvider = FutureProvider<List<LocalCustomer>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(customerRepositoryProvider).customers();
});
final todaySalesProvider = FutureProvider<List<LocalSale>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(salesRepositoryProvider).todaySales();
});
final cashSummaryProvider = FutureProvider<CashSummary?>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(cashRepositoryProvider).summary();
});
final lastClosedCashProvider = FutureProvider<LocalCashSession?>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(cashRepositoryProvider).lastClosed();
});
final todayExpensesProvider = FutureProvider<List<LocalExpense>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(cashRepositoryProvider).todayExpenses();
});

/// Después de cualquier operación: refresca lo que se ve y programa el envío.
class Refresher {
  Refresher(this.ref);
  final Ref ref;

  Future<void> afterOperation() async {
    ref.read(dataVersionProvider.notifier).bump();
    await ref.read(catalogProvider.notifier).reload();
    unawaited(ref.read(syncStatusProvider.notifier).syncSoon());
  }
}

final refresherProvider = Provider<Refresher>(Refresher.new);
