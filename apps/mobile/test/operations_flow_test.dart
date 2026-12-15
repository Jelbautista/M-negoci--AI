import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minegocio/app.dart';
import 'package:minegocio/core/pin.dart';
import 'package:minegocio/data/auth/secret_store.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/sales_repository.dart';
import 'package:minegocio/features/auth/application/session_controller.dart';
import 'package:minegocio/features/sell/application/sell_providers.dart';

import 'fakes.dart';

/// Pantallas del incremento 2.3: fiado y abonos, anulación con PIN, caja, gastos, compras y conteo.
void main() {
  late MemorySecretStore store;
  late AppDatabase db;
  late FakeGateway server;

  setUp(() async {
    store = MemorySecretStore();
    db = AppDatabase(NativeDatabase.memory());
    server = FakeGateway();
    await store.write(SecretKeys.refreshToken, 'refresh');
    await store.write('active_business_id', 'b1');
    await store.write(SecretKeys.pinHash, hashPinLocal('2580'));
    await db.setState('business_name', 'Bodega Rosita');
    await db.setState('user_name', 'Rosa');
    await db.setState('device_code', '1');
    await db.setState('device_id', 'dev-1');
  });
  tearDown(() => db.close());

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

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  /// El aviso de "venta registrada" dura 4 s y tapa la parte de abajo: lo dejamos pasar.
  Future<void> waitToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<ProductView> addProduct(String name, String price, {String? stock}) =>
      CatalogRepository(db).createProduct(name: name, price: price, initialStock: stock);

  Future<Map<String, dynamic>> lastPayload(String opType) async {
    final ops = (await db.select(db.outbox).get()).where((o) => o.opType == opType).toList();
    return jsonDecode(ops.last.payload) as Map<String, dynamic>;
  }

  testWidgets('fiado con adelanto y luego abono desde "Te deben"', (tester) async {
    await addProduct('Arroz 5 kg', '19.90');
    await openApp(tester);
    await tap(tester, 'product_Arroz 5 kg');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_credit');
    await type(tester, 'credit_customer_name', 'Doña Carmen');
    await type(tester, 'credit_upfront', '5');
    await tap(tester, 'credit_confirm');
    expect(find.textContaining('Fiado S/ 14.90'), findsOneWidget);
    await waitToast(tester);
    final sale = await lastPayload('sale.complete');
    expect(sale['customer_id'], isNotNull);
    expect((sale['payments'] as List<dynamic>).single, containsPair('amount', '5.00'));

    await tap(tester, 'nav_more');
    await tap(tester, 'more_debtors');
    expect(find.text('En total te deben S/ 14.90'), findsOneWidget);
    await tap(tester, 'abono_Doña Carmen');
    await type(tester, 'abono_amount', '20');
    await tap(tester, 'abono_confirm');
    expect(
      find.byKey(const Key('abono_error')),
      findsOneWidget,
      reason: 'no puede abonar más de lo que debe',
    );
    await type(tester, 'abono_amount', '10');
    await tap(tester, 'abono_method_yape');
    await tap(tester, 'abono_confirm');
    expect(find.text('En total te deben S/ 4.90'), findsOneWidget);
    expect(await lastPayload('payment.record'), containsPair('method', 'yape'));
  });

  testWidgets('fiado elige un cliente existente de la lista', (tester) async {
    await addProduct('Pan', '0.20');
    await openApp(tester);
    await tap(tester, 'product_Pan');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_credit');
    await type(tester, 'credit_customer_name', 'Lucho');
    await tap(tester, 'credit_confirm');
    await waitToast(tester);
    await tap(tester, 'product_Pan');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_credit');
    await type(tester, 'credit_customer_name', 'luc');
    await tap(tester, 'credit_pick_Lucho');
    expect(find.byKey(const Key('credit_selected')), findsOneWidget);
    await tap(tester, 'credit_confirm');
    final customers = await db.select(db.localCustomers).get();
    expect(customers, hasLength(1), reason: 'no duplica al cliente');
    expect(customers.single.balance, '0.40');
  });

  testWidgets('la vendedora anula con el PIN de la dueña; la dueña no necesita PIN', (tester) async {
    final p = await addProduct('Gaseosa', '2.50', stock: '10');
    final sale = await SalesRepository(db).completeSale(
      [
        CartLine(
          variantId: p.variantId,
          description: p.name,
          quantity: Decimal.one,
          unitPrice: p.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'cash', amount: p.price)],
    );
    await openApp(tester, role: 'cashier');
    await tap(tester, 'nav_more');
    expect(find.byKey(const Key('more_expenses')), findsNothing, reason: 'gastos: solo dueño/administrador');
    await tap(tester, 'more_sales');
    await tap(tester, 'void_${sale.localNumber}');
    expect(find.byKey(const Key('void_pin')), findsOneWidget);
    await type(tester, 'void_reason', 'me equivoqué');
    await type(tester, 'void_pin', '25');
    await tap(tester, 'void_confirm');
    expect(find.byKey(const Key('void_error')), findsOneWidget);
    await type(tester, 'void_pin', '4321');
    await tap(tester, 'void_confirm');
    expect(find.byKey(const Key('void_done')), findsOneWidget);
    expect(find.textContaining('Anulación por confirmar'), findsOneWidget);
    expect((await lastPayload('sale.void'))['authorization'], {'pin': '4321'});
  });

  testWidgets('dueña: anular no pide PIN', (tester) async {
    final p = await addProduct('Gaseosa', '2.50');
    final sale = await SalesRepository(db).completeSale(
      [
        CartLine(
          variantId: p.variantId,
          description: p.name,
          quantity: Decimal.one,
          unitPrice: p.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'cash', amount: p.price)],
    );
    await openApp(tester);
    await tap(tester, 'nav_more');
    await tap(tester, 'more_sales');
    await tap(tester, 'void_${sale.localNumber}');
    expect(find.byKey(const Key('void_pin')), findsNothing);
    await type(tester, 'void_reason', 'cliente se arrepintió');
    await tap(tester, 'void_confirm');
    expect((await lastPayload('sale.void')).containsKey('authorization'), isFalse);
  });

  testWidgets('caja: abrir con sencillo, vender, cerrar y ver la diferencia', (tester) async {
    await addProduct('Gaseosa', '2.50');
    await openApp(tester);
    await tap(tester, 'nav_more');
    await tap(tester, 'more_cash');
    await type(tester, 'cash_opening', '50');
    await tap(tester, 'cash_open');
    expect(find.text('S/ 50.00'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(tester, 'nav_sell');
    await tap(tester, 'product_Gaseosa');
    await tap(tester, 'product_Gaseosa');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_exact');
    await waitToast(tester);

    await tap(tester, 'nav_more');
    await tap(tester, 'more_cash');
    expect(find.text('S/ 55.00'), findsOneWidget);
    await type(tester, 'cash_counted', '54');
    await tap(tester, 'cash_close');
    expect(find.text('Faltan S/ 1.00'), findsOneWidget);
    expect(find.byKey(const Key('cash_open')), findsOneWidget, reason: 'se puede volver a abrir');
    expect(find.byKey(const Key('cash_last_close')), findsOneWidget);
  });

  testWidgets('gastos: guardar y anular', (tester) async {
    await openApp(tester);
    await tap(tester, 'nav_more');
    await tap(tester, 'more_expenses');
    await tap(tester, 'expense_cat_transport');
    await type(tester, 'expense_amount', '3,50');
    await type(tester, 'expense_note', 'mototaxi al mercado');
    await tap(tester, 'expense_save');
    expect(find.textContaining('Movilidad · S/ 3.50'), findsOneWidget);
    await tester.tap(find.byTooltip('Anular gasto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('anulado'), findsOneWidget);
    expect((await db.pendingOps()).map((o) => o.opType), ['expense.record', 'expense.void']);
  });

  testWidgets('llegó mercadería y conteo desde Productos (solo dueña/administrador)', (tester) async {
    await addProduct('Leche', '4.20', stock: '5');
    await openApp(tester);
    await tap(tester, 'nav_products');
    await tap(tester, 'stock_Leche');
    await type(tester, 'stock_quantity', '12');
    await type(tester, 'purchase_cost', '38.40');
    await tap(tester, 'stock_save');
    expect(find.textContaining('stock: 17'), findsOneWidget);

    await tap(tester, 'stock_Leche');
    await tester.tap(find.text('Contar'));
    await tester.pumpAndSettle();
    await type(tester, 'stock_quantity', '16');
    await tap(tester, 'stock_save');
    expect(find.textContaining('stock: 16'), findsOneWidget);
    expect((await db.pendingOps()).map((o) => o.opType), [
      'product.upsert',
      'purchase.receive',
      'inventory.count',
    ]);
  });

  testWidgets('la vendedora no abre las acciones de stock', (tester) async {
    await addProduct('Leche', '4.20', stock: '5');
    await openApp(tester, role: 'cashier');
    await tap(tester, 'nav_products');
    await tap(tester, 'stock_Leche');
    expect(find.byKey(const Key('stock_save')), findsNothing);
  });

  testWidgets('accesibilidad: caja, compras y fiado con letra al 200 % sin desbordes', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await addProduct('Gaseosa de litro y medio sabor original', '12.50', stock: '3');
    await openApp(tester);
    await tap(tester, 'product_Gaseosa de litro y medio sabor original');
    await tap(tester, 'charge_button');
    await tap(tester, 'pay_credit');
    await type(tester, 'credit_customer_name', 'Señora del puesto de enfrente');
    await tap(tester, 'credit_confirm');
    await waitToast(tester);
    await tap(tester, 'nav_products');
    await tap(tester, 'stock_Gaseosa de litro y medio sabor original');
    expect(find.byKey(const Key('stock_save')), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key('stock_save')))).pop();
    await tester.pumpAndSettle();
    await tap(tester, 'nav_more');
    await tap(tester, 'more_cash');
    await type(tester, 'cash_opening', '20');
    await tap(tester, 'cash_open');
    expect(tester.takeException(), isNull);
  });
}
