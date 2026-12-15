import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:sqlite3/sqlite3.dart';

/// Un celular con la app de la Fase 1 (esquema v1) actualiza a v2 sin perder su cola ni su estado.
void main() {
  test('migración v1 -> v3 conserva cola y estado y crea las tablas nuevas', () async {
    final dir = await Directory.systemTemp.createTemp('minegocio_mig_');
    final file = File('${dir.path}/db.sqlite');
    try {
      // Esquema v1 tal como lo creó el incremento 2 de la Fase 1.
      final v1 = sqlite3.open(file.path);
      v1.execute('''
        CREATE TABLE outbox (op_id TEXT NOT NULL PRIMARY KEY, device_seq INTEGER NOT NULL UNIQUE,
          op_type TEXT NOT NULL, entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, payload TEXT NOT NULL,
          occurred_at INTEGER NOT NULL, created_at INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
          attempts INTEGER NOT NULL DEFAULT 0, next_attempt_at INTEGER NULL, last_error TEXT NULL);
        CREATE TABLE local_counters (name TEXT NOT NULL PRIMARY KEY, value INTEGER NOT NULL);
        CREATE TABLE app_state ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO outbox (op_id, device_seq, op_type, entity_type, entity_id, payload, occurred_at, created_at)
          VALUES ('op-1', 1, 'x.y', 'x', 'e1', '{}', 0, 0);
        INSERT INTO local_counters VALUES ('device_seq', 1);
        INSERT INTO app_state VALUES ('business_name', 'Bodega Rosita');
        PRAGMA user_version = 1;
      ''');
      v1.close();

      final db = AppDatabase(NativeDatabase(file));
      expect((await db.pendingOps()).single.opId, 'op-1');
      expect(await db.getState('business_name'), 'Bodega Rosita');
      expect(await db.select(db.localProducts).get(), isEmpty, reason: 'tabla nueva creada');
      final next = await db.enqueue(opType: 'x.y', entityType: 'x', entityId: 'e2', payload: const {});
      final ops = await db.pendingOps();
      expect(ops.map((o) => o.deviceSeq), [1, 2], reason: 'la secuencia continúa sin huecos');
      expect(ops.last.opId, next);
      await db.close();

      final raw = sqlite3.open(file.path);
      expect(raw.select('PRAGMA user_version').single.values.single, 3);
      raw.close();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
