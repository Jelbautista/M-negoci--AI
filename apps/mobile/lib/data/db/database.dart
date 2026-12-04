import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/ids.dart';

part 'database.g.dart';

/// Operaciones pendientes de enviar al servidor (docs/architecture/SYNC_STRATEGY.md §3).
@DataClassName('OutboxOp')
class Outbox extends Table {
  TextColumn get opId => text()();
  IntColumn get deviceSeq => integer().unique()();
  TextColumn get opType => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get payload => text()(); // JSON
  IntColumn get occurredAt => integer()(); // epoch ms UTC
  IntColumn get createdAt => integer()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get nextAttemptAt => integer().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {opId};
}

/// Contadores locales (secuencia de operaciones del dispositivo, numeración de ventas).
class LocalCounters extends Table {
  TextColumn get name => text()();
  IntColumn get value => integer()();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

/// Estado no secreto de la app (negocio activo, rol) para arrancar sin conexión.
class AppState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

abstract final class OpStatus {
  static const pending = 'pending';
  static const sending = 'sending';
  static const acked = 'acked';
  static const rejected = 'rejected';
}

@DriftDatabase(tables: [Outbox, LocalCounters, AppState])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  static const _deviceSeq = 'device_seq';

  /// Ejecuta [write] (escritura de dominio) y encola la operación en UNA transacción:
  /// o quedan las dos, o ninguna. Devuelve el `op_id`.
  Future<String> writeWithOp({
    required Future<void> Function() write,
    required String opType,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    DateTime? occurredAt,
  }) {
    return transaction(() async {
      await write();
      return enqueue(
        opType: opType,
        entityType: entityType,
        entityId: entityId,
        payload: payload,
        occurredAt: occurredAt,
      );
    });
  }

  /// Encola una operación con el siguiente `device_seq` (monótono, sin huecos).
  Future<String> enqueue({
    required String opType,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    DateTime? occurredAt,
  }) {
    return transaction(() async {
      final seq = await _nextCounter(_deviceSeq);
      final opId = newId();
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await into(outbox).insert(
        OutboxCompanion.insert(
          opId: opId,
          deviceSeq: seq,
          opType: opType,
          entityType: entityType,
          entityId: entityId,
          payload: jsonEncode(payload),
          occurredAt: (occurredAt ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
          createdAt: now,
        ),
      );
      return opId;
    });
  }

  Future<int> _nextCounter(String name) async {
    final current = await (select(localCounters)..where((c) => c.name.equals(name))).getSingleOrNull();
    final next = (current?.value ?? 0) + 1;
    await into(localCounters).insertOnConflictUpdate(LocalCountersCompanion.insert(name: name, value: next));
    return next;
  }

  /// Pendientes en orden de `device_seq` (el orden causal del dispositivo, garantía G4).
  Future<List<OutboxOp>> pendingOps({int limit = 50}) {
    return (select(outbox)
          ..where((o) => o.status.equals(OpStatus.pending))
          ..orderBy([(o) => OrderingTerm.asc(o.deviceSeq)])
          ..limit(limit))
        .get();
  }

  Stream<int> watchUnsyncedCount() {
    final count = outbox.opId.count();
    final query = selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.status.isIn([OpStatus.pending, OpStatus.sending]));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<void> markStatus(Iterable<String> opIds, String status, {String? error}) {
    return (update(outbox)..where((o) => o.opId.isIn(opIds))).write(
      OutboxCompanion(status: Value(status), lastError: Value(error)),
    );
  }

  /// Recuperación tras un cierre abrupto: lo que quedó "enviando" vuelve a "pendiente".
  /// Es seguro porque el servidor es idempotente por `op_id`.
  Future<int> recoverInterruptedSends() {
    return (update(outbox)..where((o) => o.status.equals(OpStatus.sending))).write(
      const OutboxCompanion(status: Value(OpStatus.pending)),
    );
  }

  Future<String?> getState(String key) async =>
      (await (select(appState)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setState(String key, String value) =>
      into(appState).insertOnConflictUpdate(AppStateCompanion.insert(key: key, value: value));

  Future<void> clearState() => delete(appState).go();
}
