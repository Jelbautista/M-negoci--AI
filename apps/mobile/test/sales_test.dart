import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/core/money.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/sales_repository.dart';

Decimal d(String v) => Decimal.parse(v);

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late SalesRepository sales;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    sales = SalesRepository(db);
    await db.setState('device_code', '3');
  });
  tearDown(() => db.close());

  CartLine line(ProductView p, String qty) => CartLine(
    variantId: p.variantId,
    description: p.name,
    quantity: d(qty),
    unitPrice: p.price,
    tracksStock: p.tracksStock,
  );

  test('alta de producto: queda local y encola product.upsert en la misma transacción', () async {
    final p = await catalog.createProduct(name: ' Gaseosa 500 ml ', price: '2,50', initialStock: '10');
    final list = await catalog.products();
    expect(list.single.name, 'Gaseosa 500 ml');
    expect(list.single.price, d('2.5'));
    expect(list.single.stock, d('10'));
    expect(list.single.confirmed, isFalse);
    final op = (await db.pendingOps()).single;
    expect(op.opType, 'product.upsert');
    final payload = jsonDecode(op.payload) as Map<String, dynamic>;
    expect(payload['initial_stock'], '10');
    expect((payload['variants'] as List<dynamic>).single, containsPair('id', p.variantId));
  });

  test('alta inválida no deja nada a medias', () async {
    await expectLater(catalog.createProduct(name: ' ', price: '2'), throwsA(isA<CatalogException>()));
    await expectLater(catalog.createProduct(name: 'Pan', price: 'abc'), throwsA(isA<CatalogException>()));
    expect(await catalog.products(), isEmpty);
    expect(await db.pendingOps(), isEmpty);
  });

  test('venta en efectivo con vuelto: totales exactos, numeración local y stock', () async {
    final p = await catalog.createProduct(name: 'Gaseosa', price: '2.50', initialStock: '10');
    final result = await sales.completeSale(
      [line(p, '4')],
      [PaymentInput(method: 'cash', amount: d('10.00'), tendered: d('20.00'))],
    );
    expect(result.localNumber, 'D003-000001');
    expect(formatMoney(result.total), '10.00');
    expect(formatMoney(result.change), '10.00');
    expect((await catalog.products()).single.stock, d('6'));

    final op = (await db.pendingOps()).last;
    expect(op.opType, 'sale.complete');
    final payload = jsonDecode(op.payload) as Map<String, dynamic>;
    final item = (payload['items'] as List<dynamic>).single as Map<String, dynamic>;
    // Mismos importes que verifica el servidor (T03 de la Fase 0).
    expect([item['line_subtotal'], item['line_tax'], item['line_total']], ['8.47', '1.53', '10.00']);
    expect(payload['totals'], containsPair('total', '10.00'));
    expect((payload['payments'] as List<dynamic>).single, containsPair('tendered', '20.00'));

    final second = await sales.completeSale(
      [line(p, '1')],
      [PaymentInput(method: 'yape', amount: d('2.50'))],
    );
    expect(second.localNumber, 'D003-000002');
    final summary = await sales.todaySummary();
    expect(summary.count, 2);
    expect(formatMoney(summary.total), '12.50');
  });

  test('stock puede quedar negativo (ADR-008): la venta no se bloquea', () async {
    final p = await catalog.createProduct(name: 'Leche', price: '4.20', initialStock: '1');
    await sales.completeSale([line(p, '2')], [PaymentInput(method: 'cash', amount: d('8.40'))]);
    expect((await catalog.products()).single.stock, d('-1'));
  });

  test('cobro que no cuadra o efectivo insuficiente se rechaza sin escribir nada', () async {
    final p = await catalog.createProduct(name: 'Pan', price: '0.20', initialStock: '50');
    final before = (await db.pendingOps()).length;
    await expectLater(
      sales.completeSale([line(p, '5')], [PaymentInput(method: 'cash', amount: d('0.50'))]),
      throwsA(isA<SaleException>()),
    );
    await expectLater(
      sales.completeSale(
        [line(p, '5')],
        [PaymentInput(method: 'cash', amount: d('1.00'), tendered: d('0.50'))],
      ),
      throwsA(isA<SaleException>()),
    );
    expect((await db.pendingOps()).length, before);
    expect((await catalog.products()).single.stock, d('50'));
    expect((await sales.todaySummary()).count, 0);
  });

  test('pago mixto efectivo + Yape', () async {
    final p = await catalog.createProduct(name: 'Arroz 5 kg', price: '19.90');
    final r = await sales.completeSale(
      [line(p, '1')],
      [
        PaymentInput(method: 'cash', amount: d('10.00')),
        PaymentInput(method: 'yape', amount: d('9.90'), reference: '123456'),
      ],
    );
    expect(formatMoney(r.total), '19.90');
  });

  test('sin registro del celular en el negocio no se puede vender', () async {
    await db.clearState();
    final p = await catalog.createProduct(name: 'X', price: '1');
    await expectLater(
      sales.completeSale([line(p, '1')], [PaymentInput(method: 'cash', amount: d('1.00'))]),
      throwsA(isA<SaleException>()),
    );
  });
}
