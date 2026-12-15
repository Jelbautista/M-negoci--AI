import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/operations_repository.dart';
import 'package:minegocio/data/sales_repository.dart';
import 'package:minegocio/data/sync/sync_engine.dart';
import 'package:sqlite3/sqlite3.dart';

import 'fakes.dart';

Decimal d(String v) => Decimal.parse(v);

/// Casos de uso del incremento 2.3 en el celular: fiado y abonos, anulación, compras, conteo,
/// caja y gastos (US-I-01, US-I-02, US-G-04, US-E-01, US-E-03, US-F-04, US-K-01..03).
void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late SalesRepository sales;
  late CustomerRepository customers;
  late StockRepository stock;
  late CashRepository cash;
  late FakeGateway server;
  late SyncEngine engine;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    sales = SalesRepository(db);
    customers = CustomerRepository(db);
    stock = StockRepository(db);
    cash = CashRepository(db);
    server = FakeGateway();
    engine = SyncEngine(db: db, gateway: server, random: Random(1));
    await db.setState('device_code', '1');
    await db.setState('device_id', 'dev-1');
  });
  tearDown(() => db.close());

  CartLine line(ProductView p, String qty) => CartLine(
    variantId: p.variantId,
    description: p.name,
    quantity: d(qty),
    unitPrice: p.price,
    tracksStock: p.tracksStock,
  );

  Future<Map<String, dynamic>> lastPayload(String opType) async {
    final ops = (await db.select(db.outbox).get()).where((o) => o.opType == opType).toList();
    return jsonDecode(ops.last.payload) as Map<String, dynamic>;
  }

  Future<String> balanceOf(String id) async =>
      (await (db.select(db.localCustomers)..where((c) => c.id.equals(id))).getSingle()).balance;

  test('fiado: la deuda queda a nombre del cliente; abono la baja; abono mayor se rechaza', () async {
    final p = await catalog.createProduct(name: 'Arroz', price: '15.00', initialStock: '10');
    final rosa = await customers.createCustomer(name: 'Sra. Rosa', docNumber: '12345678');
    expect(rosa.docType, 'DNI');

    final result = await sales.completeSale(
      [line(p, '3')],
      [PaymentInput(method: 'cash', amount: d('10.00'))],
      customerId: rosa.id,
    );
    expect(result.owed, d('35.00'));
    expect(await balanceOf(rosa.id), '35.00');
    expect(await lastPayload('sale.complete'), containsPair('customer_id', rosa.id));
    expect((await customers.debtors()).single.id, rosa.id);

    await customers.recordPayment(customerId: rosa.id, amount: '20');
    expect(await balanceOf(rosa.id), '15.00');
    expect(await lastPayload('payment.record'), containsPair('amount', '20.00'));
    await expectLater(
      customers.recordPayment(customerId: rosa.id, amount: '15.01'),
      throwsA(isA<OperationException>().having((e) => e.message, 'message', contains('15.00'))),
    );
    await customers.recordPayment(customerId: rosa.id, amount: '15');
    expect(await customers.debtors(), isEmpty);
  });

  test('sin cliente no se puede dejar saldo; tampoco cobrar de más', () async {
    final p = await catalog.createProduct(name: 'Arroz', price: '15.00');
    await expectLater(
      sales.completeSale([line(p, '1')], [PaymentInput(method: 'cash', amount: d('5.00'))]),
      throwsA(isA<SaleException>().having((e) => e.message, 'm', contains('Fiado'))),
    );
    final rosa = await customers.createCustomer(name: 'Rosa');
    await expectLater(
      sales.completeSale(
        [line(p, '1')],
        [PaymentInput(method: 'cash', amount: d('16.00'))],
        customerId: rosa.id,
      ),
      throwsA(isA<SaleException>()),
    );
    expect((await db.pendingOps()).map((o) => o.opType), ['product.upsert', 'customer.upsert']);
    await expectLater(
      customers.createCustomer(name: 'Ana', docNumber: '1234'),
      throwsA(isA<OperationException>()),
    );
  });

  test(
    'anulación: queda pendiente (fuera del total del día) y se revierte si el servidor la rechaza',
    () async {
      final p = await catalog.createProduct(name: 'Pan', price: '0.50', initialStock: '20');
      final sale = await sales.completeSale(
        [line(p, '4')],
        [PaymentInput(method: 'cash', amount: d('2.00'))],
      );
      await expectLater(sales.voidSale(sale.saleId, reason: 'x'), throwsA(isA<SaleException>()));
      await expectLater(
        sales.voidSale(sale.saleId, reason: 'me equivoqué', authorizerPin: '12'),
        throwsA(isA<SaleException>()),
      );

      await sales.voidSale(sale.saleId, reason: 'me equivoqué', authorizerPin: '2580');
      final payload = await lastPayload('sale.void');
      expect(payload['authorization'], {'pin': '2580'});
      expect((await sales.todaySales()).single.status, SaleStatus.voidPending);
      expect((await sales.todaySummary()).count, 0);
      await expectLater(
        sales.voidSale(sale.saleId, reason: 'otra vez'),
        throwsA(isA<SaleException>()),
        reason: 'no se anula dos veces',
      );

      server.rejectTypes = {'sale.void'};
      final report = await engine.syncNow(force: true);
      expect(report.rejected, 1);
      expect((await sales.todaySales()).single.status, SaleStatus.completed, reason: 'el servidor manda');
      expect((await sales.todaySummary()).total, d('2.00'));
    },
  );

  test('abono rechazado por el servidor devuelve la deuda en este celular', () async {
    final p = await catalog.createProduct(name: 'Arroz', price: '15.00');
    final rosa = await customers.createCustomer(name: 'Rosa');
    await sales.completeSale([line(p, '2')], const [], customerId: rosa.id);
    await customers.recordPayment(customerId: rosa.id, amount: '10');
    expect(await balanceOf(rosa.id), '20.00');
    server.rejectTypes = {'payment.record'};
    await engine.syncNow(force: true);
    expect(await balanceOf(rosa.id), '30.00');
  });

  test('llegó mercadería y conteo: el stock local cambia al instante y la operación se encola', () async {
    final p = await catalog.createProduct(name: 'Leche', price: '4.20', initialStock: '5');
    await stock.receivePurchase([
      PurchaseLine(variantId: p.variantId, quantity: '12', lineTotal: '38,40'),
    ], at: DateTime(2026, 12, 14, 9));
    var view = (await catalog.products()).single;
    expect(view.stock, d('17'));
    final purchase = await lastPayload('purchase.receive');
    expect(purchase['purchase_date'], '2026-12-14');
    expect(purchase['total'], '38.40');
    expect(purchase['payment_method'], 'cash');
    expect((purchase['items'] as List<dynamic>).single, containsPair('line_total', '38.40'));

    await stock.count(p.variantId, '15');
    view = (await catalog.products()).single;
    expect(view.stock, d('15'));
    final count = await lastPayload('inventory.count');
    expect(count['counted'], '15');
    expect(
      (await db.select(db.outbox).get()).last.entityType,
      'inventory_movement',
      reason: 'contrato del servidor',
    );
    expect(DateTime.parse(count['counted_at'] as String).isUtc, isTrue);

    await expectLater(
      stock.receivePurchase([PurchaseLine(variantId: p.variantId, quantity: '0', lineTotal: '1')]),
      throwsA(isA<OperationException>()),
    );
    await expectLater(stock.count(p.variantId, '-1'), throwsA(isA<OperationException>()));
  });

  test('caja: lo esperado suma cobros en efectivo y resta gastos y compras en efectivo', () async {
    final opened = DateTime.now().subtract(const Duration(minutes: 5));
    await cash.openCash('50', at: opened);
    await expectLater(cash.openCash('10'), throwsA(isA<OperationException>()));
    final p = await catalog.createProduct(name: 'Gaseosa', price: '2.50', initialStock: '100');
    final rosa = await customers.createCustomer(name: 'Rosa');

    await sales.completeSale([line(p, '4')], [PaymentInput(method: 'cash', amount: d('10.00'))]); // +10
    await sales.completeSale([line(p, '2')], [PaymentInput(method: 'yape', amount: d('5.00'))]); // no
    await sales.completeSale([line(p, '8')], const [], customerId: rosa.id); // fiado: no
    await customers.recordPayment(customerId: rosa.id, amount: '6'); // +6
    await cash.recordExpense(category: 'transport', amount: '3.50'); // -3.50
    await cash.recordExpense(category: 'utilities', amount: '40', paymentMethod: 'yape'); // no
    await stock.receivePurchase([PurchaseLine(variantId: p.variantId, quantity: '6', lineTotal: '9')]); // -9
    await stock.receivePurchase([
      PurchaseLine(variantId: p.variantId, quantity: '6', lineTotal: '9'),
    ], paid: false); // a crédito: no

    expect((await cash.summary())!.expected, d('53.50'));
    final closed = await cash.closeCash('52');
    expect(closed.expected, d('53.50'));
    expect(closed.difference, d('-1.50'));
    expect(await cash.currentCash(), isNull);
    expect((await cash.lastClosed())!.countedCash, '52.00');
    expect(await lastPayload('cash.close'), containsPair('counted_cash', '52.00'));
    await expectLater(cash.closeCash('1'), throwsA(isA<OperationException>()));
  });

  test('gastos: categoría válida, monto positivo y anulación', () async {
    await expectLater(
      cash.recordExpense(category: 'fiesta', amount: '5'),
      throwsA(isA<OperationException>()),
    );
    await expectLater(cash.recordExpense(category: 'rent', amount: '0'), throwsA(isA<OperationException>()));
    await cash.recordExpense(
      category: 'rent',
      amount: '800',
      paymentMethod: 'transfer',
      description: 'diciembre',
    );
    final e = (await cash.todayExpenses()).single;
    await cash.voidExpense(e.id);
    expect((await cash.todayExpenses()).single.status, 'voided');
    expect(await lastPayload('expense.void'), containsPair('id', e.id));
  });

  test('pull aplica clientes, caja y gastos del servidor', () async {
    server.changeLog.addAll([
      {
        'seq': 1,
        'entity_type': 'customer',
        'data': {
          'id': 'c1',
          'name': 'Don Lucho',
          'doc_type': 'NONE',
          'doc_number': null,
          'phone': null,
          'balance': '12.00',
        },
      },
      {
        'seq': 2,
        'entity_type': 'cash_session',
        'data': {
          'id': 'k1',
          'device_id': 'dev-1',
          'status': 'closed',
          'opened_at': '2026-12-14T13:00:00+00:00',
          'opening_amount': '50.00',
          'closed_at': '2026-12-14T23:00:00+00:00',
          'expected_cash': '61.00',
          'counted_cash': '60.00',
        },
      },
      {
        'seq': 3,
        'entity_type': 'expense',
        'data': {
          'id': 'e1',
          'category': 'rent',
          'description': null,
          'amount': '800.00',
          'payment_method': 'transfer',
          'occurred_at': '2026-12-14T15:00:00+00:00',
          'status': 'recorded',
        },
      },
    ]);
    final report = await engine.syncNow(force: true);
    expect(report.pulled, 3);
    expect((await customers.debtors()).single.name, 'Don Lucho');
    expect((await cash.lastClosed())!.expectedCash, '61.00');
    expect((await db.select(db.localExpenses).get()).single.amount, '800.00');
  });

  test('migración v2 -> v3 agrega clientes, caja y gastos sin perder ventas', () async {
    final dir = await Directory.systemTemp.createTemp('minegocio_v3_');
    final file = File('${dir.path}/db.sqlite');
    try {
      final v2 = sqlite3.open(file.path);
      v2.execute('''
        CREATE TABLE outbox (op_id TEXT NOT NULL PRIMARY KEY, device_seq INTEGER NOT NULL UNIQUE,
          op_type TEXT NOT NULL, entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, payload TEXT NOT NULL,
          occurred_at INTEGER NOT NULL, created_at INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
          attempts INTEGER NOT NULL DEFAULT 0, next_attempt_at INTEGER NULL, last_error TEXT NULL);
        CREATE TABLE local_counters (name TEXT NOT NULL PRIMARY KEY, value INTEGER NOT NULL);
        CREATE TABLE app_state ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
        CREATE TABLE local_products (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
          tracks_stock INTEGER NOT NULL DEFAULT 1, is_favorite INTEGER NOT NULL DEFAULT 0,
          igv_affectation_code TEXT NOT NULL DEFAULT '10', version INTEGER NOT NULL DEFAULT 0,
          archived INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL);
        CREATE TABLE local_variants (id TEXT NOT NULL PRIMARY KEY, product_id TEXT NOT NULL
          REFERENCES local_products (id), name TEXT NULL, barcode TEXT NULL, sale_price TEXT NOT NULL,
          is_default INTEGER NOT NULL DEFAULT 0);
        CREATE TABLE local_stock (variant_id TEXT NOT NULL PRIMARY KEY, quantity TEXT NOT NULL,
          updated_at INTEGER NOT NULL);
        CREATE TABLE local_sales (id TEXT NOT NULL PRIMARY KEY, local_number TEXT NOT NULL,
          occurred_at INTEGER NOT NULL, subtotal TEXT NOT NULL, tax_total TEXT NOT NULL, total TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'completed', from_this_device INTEGER NOT NULL DEFAULT 1,
          synced INTEGER NOT NULL DEFAULT 0);
        CREATE TABLE local_sale_items (id TEXT NOT NULL PRIMARY KEY, sale_id TEXT NOT NULL
          REFERENCES local_sales (id), line_no INTEGER NOT NULL, variant_id TEXT NOT NULL,
          description TEXT NOT NULL, quantity TEXT NOT NULL, unit_price TEXT NOT NULL, line_total TEXT NOT NULL);
        CREATE TABLE local_payments (id TEXT NOT NULL PRIMARY KEY, sale_id TEXT NOT NULL
          REFERENCES local_sales (id), method TEXT NOT NULL, amount TEXT NOT NULL, tendered TEXT NULL,
          reference TEXT NULL);
        INSERT INTO local_sales (id, local_number, occurred_at, subtotal, tax_total, total)
          VALUES ('s1', 'D001-000001', 0, '8.47', '1.53', '10.00');
        PRAGMA user_version = 2;
      ''');
      v2.close();

      final migrated = AppDatabase(NativeDatabase(file));
      final sale = await migrated.select(migrated.localSales).getSingle();
      expect(sale.total, '10.00');
      expect(sale.customerId, isNull);
      expect(await migrated.select(migrated.localCustomers).get(), isEmpty);
      expect(await migrated.select(migrated.localCashSessions).get(), isEmpty);
      await migrated.close();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
