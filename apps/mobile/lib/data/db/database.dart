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

/// Catálogo local (réplica del servidor + altas hechas en este celular).
/// Importes y cantidades se guardan como TEXTO decimal exacto ("2.5000"): nunca `double` (ADR-003, ADR-011).
class LocalProducts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get tracksStock => boolean().withDefault(const Constant(true))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  TextColumn get igvAffectationCode => text().withDefault(const Constant('10'))();
  IntColumn get version =>
      integer().withDefault(const Constant(0))(); // 0 = aún no confirmado por el servidor
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalVariants extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(LocalProducts, #id)();
  TextColumn get name => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get salePrice => text()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Stock por variante (local principal). El servidor manda el valor consolidado al sincronizar.
class LocalStock extends Table {
  TextColumn get variantId => text()();
  TextColumn get quantity => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {variantId};
}

class LocalSales extends Table {
  TextColumn get id => text()();
  TextColumn get localNumber => text()();
  IntColumn get occurredAt => integer()();
  TextColumn get subtotal => text()();
  TextColumn get taxTotal => text()();
  TextColumn get total => text()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  BoolColumn get fromThisDevice => boolean().withDefault(const Constant(true))();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  TextColumn get customerId => text().nullable()(); // v3: venta al fiado

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalSaleItems extends Table {
  TextColumn get id => text()();
  TextColumn get saleId => text().references(LocalSales, #id)();
  IntColumn get lineNo => integer()();
  TextColumn get variantId => text()();
  TextColumn get description => text()();
  TextColumn get quantity => text()();
  TextColumn get unitPrice => text()();
  TextColumn get lineTotal => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalPayments extends Table {
  TextColumn get id => text()();
  TextColumn get saleId => text().references(LocalSales, #id)();
  TextColumn get method => text()();
  TextColumn get amount => text()();
  TextColumn get tendered => text().nullable()();
  TextColumn get reference => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Clientes (v3). `balance` = lo que debe; el servidor manda el saldo consolidado al sincronizar.
class LocalCustomers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get docType => text().withDefault(const Constant('NONE'))();
  TextColumn get docNumber => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get balance => text().withDefault(const Constant('0.00'))();
  BoolColumn get confirmed => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Abonos a la cuenta de un cliente (v3), hechos en este celular.
class LocalAccountPayments extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text()();
  TextColumn get method => text()();
  TextColumn get amount => text()();
  IntColumn get occurredAt => integer()();
  TextColumn get status => text().withDefault(const Constant('confirmed'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Turnos de caja (v3).
class LocalCashSessions extends Table {
  TextColumn get id => text()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  IntColumn get openedAt => integer()();
  TextColumn get openingAmount => text()();
  IntColumn get closedAt => integer().nullable()();
  TextColumn get expectedCash => text().nullable()();
  TextColumn get countedCash => text().nullable()();
  BoolColumn get fromThisDevice => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Compras recibidas en este celular (v3): para el cuadre de caja y el historial.
class LocalPurchases extends Table {
  TextColumn get id => text()();
  IntColumn get occurredAt => integer()();
  TextColumn get total => text()();
  TextColumn get paymentStatus => text()(); // paid / pending
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('received'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Gastos del negocio (v3).
class LocalExpenses extends Table {
  TextColumn get id => text()();
  TextColumn get category => text()();
  TextColumn get description => text().nullable()();
  TextColumn get amount => text()();
  TextColumn get paymentMethod => text()();
  IntColumn get occurredAt => integer()();
  TextColumn get status => text().withDefault(const Constant('recorded'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

abstract final class OpStatus {
  static const pending = 'pending';
  static const sending = 'sending';
  static const acked = 'acked';
  static const rejected = 'rejected';
}

@DriftDatabase(
  tables: [
    Outbox,
    LocalCounters,
    AppState,
    LocalProducts,
    LocalVariants,
    LocalStock,
    LocalSales,
    LocalSaleItems,
    LocalPayments,
    LocalCustomers,
    LocalAccountPayments,
    LocalCashSessions,
    LocalPurchases,
    LocalExpenses,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // v2: catálogo, stock y ventas locales (Fase 2, incremento 2.2).
        for (final TableInfo<Table, dynamic> table in [
          localProducts,
          localVariants,
          localStock,
          localSales,
          localSaleItems,
          localPayments,
        ]) {
          await m.createTable(table);
        }
      }
      if (from < 3) {
        // v3: clientes y fiado, abonos, caja y gastos (Fase 2, incremento 2.3).
        // Si venimos de v1, local_sales ya se creó arriba con la columna nueva.
        if (from >= 2) await m.addColumn(localSales, localSales.customerId);
        for (final TableInfo<Table, dynamic> table in [
          localCustomers,
          localAccountPayments,
          localCashSessions,
          localPurchases,
          localExpenses,
        ]) {
          await m.createTable(table);
        }
      }
    },
    beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
  );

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

  /// Siguiente valor de un contador local (dentro de la transacción que lo llame).
  Future<int> nextCounter(String name) => _nextCounter(name);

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

  Future<int> unsyncedCount() async {
    final count = outbox.opId.count();
    final query = selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.status.isIn([OpStatus.pending, OpStatus.sending]));
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<List<OutboxOp>> rejectedOps() =>
      (select(outbox)..where((o) => o.status.equals(OpStatus.rejected))).get();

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
