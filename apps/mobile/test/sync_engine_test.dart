import 'dart:convert';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/sales_repository.dart';
import 'package:minegocio/data/sync/sync_engine.dart';

import 'fakes.dart';

void main() {
  late AppDatabase db;
  late FakeGateway server;
  late SyncEngine engine;
  late CatalogRepository catalog;
  late SalesRepository sales;
  var now = DateTime.utc(2026, 12, 14, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeGateway();
    engine = SyncEngine(db: db, gateway: server, random: Random(1), clock: () => now);
    catalog = CatalogRepository(db);
    sales = SalesRepository(db);
    await db.setState('device_code', '1');
    await db.setState('device_id', 'dev-1');
  });
  tearDown(() => db.close());

  Future<void> sellOne() async {
    final p = (await catalog.products()).first;
    await sales.completeSale(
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
  }

  test('envía la cola en orden y la marca como confirmada', () async {
    await catalog.createProduct(name: 'Pan', price: '0.20', initialStock: '50');
    await sellOne();
    final report = await engine.syncNow();
    expect(report.ok, isTrue);
    expect(report.accepted, 2);
    expect(await db.unsyncedCount(), 0);
    expect(server.seen.length, 2);
  });

  test('sin red: nada se pierde, se reintenta con backoff y luego se envía', () async {
    await catalog.createProduct(name: 'Pan', price: '0.20');
    server.offline = true;
    final failed = await engine.syncNow();
    expect(failed.errorCode, 'network.unavailable');
    expect(await db.unsyncedCount(), 1);
    expect((await db.pendingOps()).single.status, OpStatus.pending, reason: 'no queda en "enviando"');
    expect(engine.nextAttemptAt, isNotNull);
    expect((await engine.syncNow()).errorCode, 'sync.waiting', reason: 'respeta el backoff');

    server.offline = false;
    now = engine.nextAttemptAt!;
    final ok = await engine.syncNow();
    expect(ok.ok, isTrue);
    expect(await db.unsyncedCount(), 0);
    expect(engine.consecutiveFailures, 0);
  });

  test('respuesta perdida: el reenvío no duplica (idempotencia por op_id)', () async {
    await catalog.createProduct(name: 'Pan', price: '0.20');
    await sellOne();
    server.loseResponse = true;
    expect((await engine.syncNow(force: true)).ok, isFalse);
    expect(server.seen.length, 2, reason: 'el servidor ya las aplicó');
    final retry = await engine.syncNow(force: true);
    expect(retry.ok, isTrue);
    expect(server.seen.length, 2, reason: 'sin duplicados');
    expect(await db.unsyncedCount(), 0);
  });

  test('cierre abrupto durante el envío: se recupera al arrancar', () async {
    await catalog.createProduct(name: 'Pan', price: '0.20');
    final op = (await db.pendingOps()).single;
    await db.markStatus([op.opId], OpStatus.sending); // la app murió aquí
    expect(await db.recoverInterruptedSends(), 1);
    expect((await engine.syncNow()).accepted, 1);
  });

  test('rechazos quedan visibles y no bloquean el resto', () async {
    server.rejectTypes = {'product.upsert'};
    await catalog.createProduct(name: 'Pan', price: '0.20');
    await catalog.createProduct(name: 'Leche', price: '4.20');
    final report = await engine.syncNow();
    expect(report.rejected, 2);
    final rejected = await db.rejectedOps();
    expect(rejected, hasLength(2));
    expect(jsonDecode(rejected.first.lastError!), containsPair('code', 'validation.invalid'));
    expect(await db.unsyncedCount(), 0);
  });

  test('backoff exponencial con tope de 15 minutos', () {
    final e = SyncEngine(db: db, gateway: server, random: _MaxRandom());
    expect(e.backoff(1), const Duration(seconds: 2));
    expect(e.backoff(2), const Duration(seconds: 4));
    expect(e.backoff(5), const Duration(seconds: 32));
    expect(e.backoff(30), const Duration(minutes: 15));
  });

  test('pull aplica productos, stock consolidado y ventas de otros celulares, con cursor', () async {
    server.changeLog.addAll([
      {
        'seq': 1,
        'entity_type': 'product',
        'entity_id': 'p1',
        'change_type': 'upsert',
        'version': 2,
        'data': {
          'id': 'p1',
          'name': 'Gaseosa',
          'tracks_stock': true,
          'is_favorite': true,
          'igv_affectation_code': '10',
          'version': 2,
          'archived': false,
          'variants': [
            {'id': 'v1', 'name': null, 'barcode': null, 'sale_price': '2.5000', 'is_default': true},
          ],
        },
      },
      {
        'seq': 2,
        'entity_type': 'stock_level',
        'entity_id': 'v1',
        'change_type': 'upsert',
        'version': null,
        'data': {
          'variant_id': 'v1',
          'levels': [
            {'establishment_id': 'e1', 'quantity': '-1.000'},
          ],
        },
      },
      {
        'seq': 3,
        'entity_type': 'sale',
        'entity_id': 's9',
        'change_type': 'upsert',
        'version': null,
        'data': {
          'id': 's9',
          'local_number': 'D002-000001',
          'device_id': 'dev-2',
          'status': 'completed',
          'occurred_at': '2026-12-14T09:00:00+00:00',
          'subtotal': '2.12',
          'tax_total': '0.38',
          'total': '2.50',
          'items': [
            {
              'id': 'i9',
              'line_no': 1,
              'variant_id': 'v1',
              'description': 'Gaseosa',
              'quantity': '1.000',
              'unit_price': '2.5000',
              'line_total': '2.50',
            },
          ],
        },
      },
    ]);
    final report = await engine.syncNow();
    expect(report.pulled, 3);
    final p = (await catalog.products()).single;
    expect(p.name, 'Gaseosa');
    expect(p.confirmed, isTrue);
    expect(p.stock, Decimal.parse('-1'));
    final sale = await (db.select(db.localSales)).getSingle();
    expect(sale.fromThisDevice, isFalse);
    expect(await db.getState('sync_cursor'), '3');
    expect((await engine.syncNow()).pulled, 0, reason: 'el cursor evita reaplicar');
  });

  test('si el envío falla no se aplican cambios del servidor sobre el stock local', () async {
    await catalog.createProduct(name: 'Pan', price: '0.20', initialStock: '10');
    final p = (await catalog.products()).single;
    server.changeLog.add({
      'seq': 1,
      'entity_type': 'stock_level',
      'entity_id': p.variantId,
      'change_type': 'upsert',
      'data': {
        'variant_id': p.variantId,
        'levels': [
          {'establishment_id': 'e1', 'quantity': '99.000'},
        ],
      },
    });
    // El envío falla: en ese ciclo no se recibe nada (el stock local, con la venta pendiente, manda).
    server.offline = true;
    await engine.syncNow(force: true);
    expect((await catalog.products()).single.stock, Decimal.parse('10'), reason: 'sin push no hay pull');
  });
}

class _MaxRandom implements Random {
  @override
  int nextInt(int max) => max - 1;
  @override
  bool nextBool() => true;
  @override
  double nextDouble() => 0.999;
}
