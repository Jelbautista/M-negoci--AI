import 'dart:convert';
import 'dart:math';

import '../api/auth_api.dart';
import '../api/models.dart';
import '../catalog_repository.dart';
import '../db/database.dart';
import '../operations_repository.dart';
import '../sales_repository.dart';

/// Transporte de sincronización (abstracto para probar el motor sin red).
abstract class SyncGateway {
  /// `POST /v1/sync/push`: devuelve el resultado de cada operación (API_CONTRACTS §5.1).
  Future<List<Map<String, dynamic>>> push(List<Map<String, dynamic>> operations);

  /// `GET /v1/sync/changes`: cambios consolidados desde el cursor `since`.
  Future<Map<String, dynamic>> changes(int since, {int limit = 500});
}

class HttpSyncGateway implements SyncGateway {
  HttpSyncGateway(this.api);

  final HttpAuthApi api;

  @override
  Future<List<Map<String, dynamic>>> push(List<Map<String, dynamic>> operations) async {
    final body = await api.request(
      'POST',
      '/v1/sync/push',
      body: {'client_now': DateTime.now().toUtc().toIso8601String(), 'operations': operations},
    );
    return (body!['results'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  @override
  Future<Map<String, dynamic>> changes(int since, {int limit = 500}) async =>
      (await api.request('GET', '/v1/sync/changes?since=$since&limit=$limit'))!;
}

class SyncReport {
  SyncReport();

  int sent = 0;
  int accepted = 0;
  int rejected = 0;
  int pulled = 0;
  String? errorCode;

  bool get ok => errorCode == null;

  @override
  String toString() =>
      'SyncReport(sent=$sent, accepted=$accepted, rejected=$rejected, pulled=$pulled, error=$errorCode)';
}

/// Motor de sincronización del celular (docs/architecture/SYNC_STRATEGY.md §3).
///
/// * **Push** en lotes de hasta 50, en orden de `device_seq`. Antes de enviar, `sending`; al
///   arrancar la app, lo que quedó `sending` vuelve a `pending` (seguro: el servidor es idempotente).
///   `applied`/`duplicate` -> `acked`; `rejected` -> `rejected` (visible en "Requiere atención");
///   `retry` -> vuelve a `pending`.
/// * Sin red, 5xx o 429: todo vuelve a `pending` y se programa el siguiente intento con backoff
///   exponencial con *jitter* (2 s, 4 s, … hasta 15 min).
/// * **Pull** con cursor, aplicando cada página y su cursor en una transacción. Solo se hace si
///   el envío terminó bien: así el stock consolidado del servidor ya incluye las ventas de este
///   celular y no "deshace" el descuento local de una venta aún pendiente.
class SyncEngine {
  SyncEngine({required this.db, required this.gateway, Random? random, DateTime Function()? clock})
    : _catalog = CatalogRepository(db),
      _sales = SalesRepository(db),
      _customers = CustomerRepository(db),
      _cash = CashRepository(db),
      _random = random ?? Random(),
      _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final SyncGateway gateway;
  final CatalogRepository _catalog;
  final SalesRepository _sales;
  final CustomerRepository _customers;
  final CashRepository _cash;
  final Random _random;
  final DateTime Function() _clock;

  static const batchSize = 50;
  static const _cursorKey = 'sync_cursor';

  bool _running = false;
  int consecutiveFailures = 0;
  DateTime? nextAttemptAt;

  bool get running => _running;

  /// Espera antes del próximo intento tras [failures] fallos seguidos.
  Duration backoff(int failures) {
    final base = Duration(seconds: 2 * pow(2, max(0, failures - 1)).toInt());
    const cap = Duration(minutes: 15);
    final limit = base > cap ? cap : base;
    return Duration(milliseconds: _random.nextInt(limit.inMilliseconds + 1)); // jitter completo
  }

  bool get canRunNow => nextAttemptAt == null || !_clock().isBefore(nextAttemptAt!);

  Future<SyncReport> syncNow({bool force = false}) async {
    final report = SyncReport();
    if (_running) return report..errorCode = 'sync.busy';
    if (!force && !canRunNow) return report..errorCode = 'sync.waiting';
    _running = true;
    try {
      await _push(report);
      if (report.ok) await _pull(report);
      if (report.ok) {
        consecutiveFailures = 0;
        nextAttemptAt = null;
      }
    } finally {
      _running = false;
    }
    return report;
  }

  Future<void> _push(SyncReport report) async {
    while (true) {
      final ops = await db.pendingOps(limit: batchSize);
      if (ops.isEmpty) return;
      final ids = [for (final o in ops) o.opId];
      await db.markStatus(ids, OpStatus.sending);
      List<Map<String, dynamic>> results;
      try {
        results = await gateway.push([for (final o in ops) _toWire(o)]);
      } on ApiException catch (e) {
        await db.markStatus(ids, OpStatus.pending, error: e.code);
        _fail(report, e.code);
        return;
      }
      report.sent += ops.length;
      final byId = {for (final r in results) r['op_id'] as String: r};
      var retry = false;
      for (final op in ops) {
        final r = byId[op.opId];
        final status = r?['status'] as String?;
        switch (status) {
          case 'applied' || 'duplicate':
            final error = r!['error'];
            if (status == 'duplicate' && error != null) {
              // Reenvío de algo que el servidor ya había rechazado: sigue rechazado.
              await _reject(op, error);
              report.rejected++;
            } else {
              await db.markStatus([op.opId], OpStatus.acked);
              report.accepted++;
            }
          case 'rejected':
            await _reject(op, r!['error']);
            report.rejected++;
          default: // 'retry' o sin respuesta para esa operación
            await db.markStatus([op.opId], OpStatus.pending, error: 'retry');
            retry = true;
        }
      }
      if (retry) {
        _fail(report, 'sync.retry');
        return;
      }
    }
  }

  /// Marca la operación como rechazada y deshace su efecto local cuando el celular se adelantó
  /// (anulación con PIN incorrecto, abono mayor que la deuda real…). El servidor manda.
  Future<void> _reject(OutboxOp op, Object? error) async {
    await db.transaction(() async {
      await db.markStatus([op.opId], OpStatus.rejected, error: jsonEncode(error));
      switch (op.opType) {
        case 'sale.void':
          await _sales.revertVoid(op.entityId);
        case 'payment.record':
          await _customers.revertPayment(op.entityId);
      }
    });
  }

  void _fail(SyncReport report, String code) {
    report.errorCode = code;
    consecutiveFailures++;
    nextAttemptAt = _clock().add(backoff(consecutiveFailures));
  }

  Map<String, dynamic> _toWire(OutboxOp o) {
    final at = DateTime.fromMillisecondsSinceEpoch(o.occurredAt, isUtc: true).toIso8601String();
    return {
      'op_id': o.opId,
      'device_seq': o.deviceSeq,
      'op_type': o.opType,
      'entity_type': o.entityType,
      'entity_id': o.entityId,
      'occurred_at': at,
      'client_created_at': DateTime.fromMillisecondsSinceEpoch(o.createdAt, isUtc: true).toIso8601String(),
      'schema_version': 1,
      'payload': jsonDecode(o.payload),
    };
  }

  Future<void> _pull(SyncReport report) async {
    var since = int.tryParse(await db.getState(_cursorKey) ?? '') ?? 0;
    final myDevice = await db.getState('device_id');
    while (true) {
      Map<String, dynamic> page;
      try {
        page = await gateway.changes(since);
      } on ApiException catch (e) {
        _fail(report, e.code);
        return;
      }
      final changes = (page['changes'] as List<dynamic>).cast<Map<String, dynamic>>();
      final next = page['next_since'] as int;
      await db.transaction(() async {
        for (final c in changes) {
          final data = c['data'] as Map<String, dynamic>;
          switch (c['entity_type']) {
            case 'product':
              await _catalog.applyServerProduct(data);
            case 'stock_level':
              final levels = (data['levels'] as List<dynamic>).cast<Map<String, dynamic>>();
              if (levels.isNotEmpty) {
                await _catalog.applyServerStock(
                  data['variant_id'] as String,
                  levels.first['quantity'] as String,
                );
              }
            case 'sale':
              await _sales.applyServerSale(data, fromThisDevice: data['device_id'] == myDevice);
            case 'customer':
              await _customers.applyServerCustomer(data);
            case 'cash_session':
              await _cash.applyServerCash(data, fromThisDevice: data['device_id'] == myDevice);
            case 'expense':
              await _cash.applyServerExpense(data);
          }
        }
        await db.setState(_cursorKey, '$next');
      });
      report.pulled += changes.length;
      since = next;
      if (page['has_more'] != true) return;
    }
  }
}
