import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/data/db/database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('device_seq es monótono y sin huecos', () async {
    for (var i = 0; i < 5; i++) {
      await db.enqueue(opType: 'product.upsert', entityType: 'product', entityId: 'p$i', payload: {'i': i});
    }
    final ops = await db.pendingOps();
    expect(ops.map((o) => o.deviceSeq), [1, 2, 3, 4, 5]);
    expect(ops.map((o) => o.opId).toSet(), hasLength(5));
  });

  test('dato y operación se guardan juntos: si falla la escritura, no queda operación', () async {
    Future<void> failingWrite() async {
      await db.setState('ultima_venta', 'D001-000001');
      throw StateError('falla a mitad de la venta');
    }

    await expectLater(
      db.writeWithOp(
        write: failingWrite,
        opType: 'sale.complete',
        entityType: 'sale',
        entityId: 's1',
        payload: const {},
      ),
      throwsStateError,
    );
    expect(await db.pendingOps(), isEmpty);
    expect(await db.getState('ultima_venta'), isNull, reason: 'la escritura de dominio también se revierte');

    // La secuencia no se consumió: la siguiente operación sigue siendo la 1.
    await db.writeWithOp(
      write: () => db.setState('ultima_venta', 'D001-000001'),
      opType: 'sale.complete',
      entityType: 'sale',
      entityId: 's1',
      payload: const {'total': '10.00'},
    );
    final ops = await db.pendingOps();
    expect(ops.single.deviceSeq, 1);
    expect(await db.getState('ultima_venta'), 'D001-000001');
  });

  test('lo que quedó "enviando" vuelve a pendiente al reiniciar (SYNC §3.2)', () async {
    final a = await db.enqueue(opType: 'x.y', entityType: 'x', entityId: '1', payload: const {});
    final b = await db.enqueue(opType: 'x.y', entityType: 'x', entityId: '2', payload: const {});
    await db.markStatus([a, b], OpStatus.sending);
    expect(await db.pendingOps(), isEmpty);
    expect(await db.recoverInterruptedSends(), 2);
    expect((await db.pendingOps()).map((o) => o.opId), [a, b]);
  });

  test('el contador de no sincronizados excluye las confirmadas', () async {
    final a = await db.enqueue(opType: 'x.y', entityType: 'x', entityId: '1', payload: const {});
    await db.enqueue(opType: 'x.y', entityType: 'x', entityId: '2', payload: const {});
    expect(await db.watchUnsyncedCount().first, 2);
    await db.markStatus([a], OpStatus.acked);
    expect(await db.watchUnsyncedCount().first, 1);
  });

  test('la tabla outbox impide device_seq repetidos', () async {
    await db.enqueue(opType: 'x.y', entityType: 'x', entityId: '1', payload: const {});
    await expectLater(
      db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              opId: 'otro',
              deviceSeq: 1,
              opType: 'x.y',
              entityType: 'x',
              entityId: '2',
              payload: '{}',
              occurredAt: 0,
              createdAt: 0,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
