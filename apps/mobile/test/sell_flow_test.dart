import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minegocio/app.dart';
import 'package:minegocio/core/pin.dart';
import 'package:minegocio/data/auth/secret_store.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/features/auth/application/session_controller.dart';
import 'package:minegocio/features/sell/application/sell_providers.dart';

import 'fakes.dart';

/// Venta rápida y catálogo (US-G-01, US-H-01, US-H-02, US-D-01, US-M-02; FIRST_SALE_FLOW §4).
void main() {
  late MemorySecretStore store;
  late AppDatabase db;
  late FakeGateway server;

  setUp(() async {
    store = MemorySecretStore();
    db = AppDatabase(NativeDatabase.memory());
    server = FakeGateway();
    // Negocio ya configurado en este celular (sesión + PIN), como tras el primer uso.
    await store.write(SecretKeys.refreshToken, 'refresh');
    await store.write('active_business_id', 'b1');
    await store.write(SecretKeys.pinHash, hashPinLocal('2580'));
    await db.setState('business_name', 'Bodega Rosita');
    await db.setState('user_name', 'Rosa');
    await db.setState('device_code', '1');
    await db.setState('device_id', 'dev-1');
  });
  tearDown(() => db.close());

  Future<int> tapCounter = Future.value(0);

  Future<void> openApp(WidgetTester tester, {String role = 'owner'}) async {
    await db.setState('role_code', role);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secretStoreProvider.overrideWithValue(store),
          databaseProvider.overrideWithValue(db),
          authApiProvider.overrideWithValue(FakeAuthApi(store)),
          syncGatewayProvider.overrideWithValue(server),
          autoSyncProvider.overrideWithValue(false),
        ],
        child: const MiNegocioApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('unlock_field')), '2580');
    await tester.tap(find.byKey(const Key('unlock_submit')));
    await tester.pumpAndSettle();
  }

  var taps = 0;
  Future<void> tap(WidgetTester tester, String key) async {
    taps++;
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> addProduct(String name, String price, {String? stock}) =>
      CatalogRepository(db).createProduct(name: name, price: price, initialStock: stock);

  testWidgets('venta rápida en 3 toques: favorito -> Cobrar -> Efectivo exacto (sin internet)', (
    tester,
  ) async {
    await addProduct('Gaseosa', '2.50', stock: '10');
    server.offline = true;
    await openApp(tester);
    expect(find.text('¡Hola, Rosa!'), findsOneWidget);

    taps = 0;
    await tap(tester, 'product_Gaseosa');
    await tap(tester, 'charge_button');
    expect(find.byKey(const Key('payment_total')), findsOneWidget);
    expect(find.text('S/ 2.50'), findsWidgets);
    await tap(tester, 'pay_exact');
    expect(taps, 3, reason: 'meta O2 del PRD: ≤ 3 toques');

    expect(find.textContaining('Venta D001-000001 registrada: S/ 2.50'), findsOneWidget);
    expect(find.textContaining('Quedan 9'), findsOneWidget);
    expect(await db.unsyncedCount(), 2, reason: 'producto + venta esperan la conexión');
    expect(tapCounter, isNotNull);
  });

  testWidgets('me pagó con S/ 20: muestra el vuelto y lo registra', (tester) async {
    await addProduct('Leche tarro', '4.20');
    await openApp(tester);
    await tap(tester, 'product_Leche tarro');
    await tap(tester, 'product_Leche tarro');
    await tap(tester, 'charge_button');
    expect(find.text('S/ 8.40'), findsWidgets);
    await tap(tester, 'bill_20');
    expect(find.text('Vuelto: S/ 11.60'), findsOneWidget);
    await tap(tester, 'pay_cash_change');
    expect(find.textContaining('Vuelto S/ 11.60'), findsOneWidget);
  });

  testWidgets('accesibilidad: letra al 200 % en pantalla angosta, sin desbordes (RNF-11)', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await addProduct('Gaseosa de litro y medio sabor original', '12.50', stock: '3');
    await openApp(tester);
    await tap(tester, 'product_Gaseosa de litro y medio sabor original');
    await tap(tester, 'charge_button');
    await tap(tester, 'bill_20');
    expect(find.text('Vuelto: S/ 7.50'), findsOneWidget);
    await tap(tester, 'pay_cash_change');
    await tap(tester, 'nav_more');
    // Cualquier desborde de diseño se reporta como excepción y haría fallar la prueba.
    expect(tester.takeException(), isNull);
  });

  testWidgets('cobro con Yape guarda el número de operación', (tester) async {
    await addProduct('Arroz 5 kg', '19.90');
    await openApp(tester);
    await tap(tester, 'product_Arroz 5 kg');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_yape');
    await tester.enterText(find.byKey(const Key('wallet_reference')), '00123456');
    await tap(tester, 'pay_wallet_confirm');
    final payment = await db.select(db.localPayments).getSingle();
    expect(payment.method, 'yape');
    expect(payment.reference, '00123456');
  });

  testWidgets('la dueña agrega un producto y aparece para vender', (tester) async {
    await openApp(tester);
    expect(find.textContaining('Agrega tu primer producto'), findsOneWidget);
    await tap(tester, 'empty_add_product');
    await tester.enterText(find.byKey(const Key('new_product_name')), 'Pan francés');
    await tester.enterText(find.byKey(const Key('new_product_price')), '0,20');
    await tap(tester, 'new_product_save');
    expect(find.byKey(const Key('product_Pan francés')), findsOneWidget);
    expect(find.text('S/ 0.20'), findsOneWidget);
  });

  testWidgets('alta con precio inválido muestra el error sin guardar', (tester) async {
    await openApp(tester);
    await tap(tester, 'empty_add_product');
    await tester.enterText(find.byKey(const Key('new_product_name')), 'Pan');
    await tester.enterText(find.byKey(const Key('new_product_price')), '1.23456');
    await tap(tester, 'new_product_save');
    expect(find.byKey(const Key('new_product_error')), findsOneWidget);
    expect(await db.pendingOps(), isEmpty);
  });

  testWidgets('la vendedora vende pero no puede agregar productos', (tester) async {
    await addProduct('Gaseosa', '2.50');
    await openApp(tester, role: 'cashier');
    await tap(tester, 'nav_products');
    expect(find.byKey(const Key('add_product')), findsNothing);
    await tap(tester, 'nav_sell');
    await tap(tester, 'product_Gaseosa');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_exact');
    expect(find.textContaining('registrada'), findsOneWidget);
  });

  testWidgets('indicador de sincronización: pendientes sin red, todo guardado al volver', (tester) async {
    await addProduct('Gaseosa', '2.50');
    server.offline = true;
    await openApp(tester);
    await tap(tester, 'product_Gaseosa');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_exact');
    await tap(tester, 'nav_more');
    expect(find.text('2 por guardar en la nube'), findsOneWidget);
    expect(find.byKey(const Key('today_total')), findsOneWidget);
    expect(find.text('S/ 2.50'), findsWidgets);

    await tap(tester, 'sync_now');
    expect(find.textContaining('Sin internet'), findsOneWidget);
    server.offline = false;
    await tap(tester, 'sync_now');
    expect(find.text('Todo guardado en la nube'), findsOneWidget);
    expect(server.seen, hasLength(2));
  });
}
