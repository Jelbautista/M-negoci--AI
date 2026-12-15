import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../core/ids.dart';
import '../core/money.dart';
import '../core/tax.dart';
import 'db/database.dart';

/// Línea del carrito.
class CartLine {
  const CartLine({
    required this.variantId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.tracksStock,
    this.igvAffectationCode = '10',
  });

  final String variantId;
  final String description;
  final Decimal quantity;
  final Decimal unitPrice;
  final bool tracksStock;
  final String igvAffectationCode;

  LineAmounts get amounts =>
      computeLine(quantity: quantity, unitPrice: unitPrice, taxRate: taxRateFor(igvAffectationCode));

  CartLine withQuantity(Decimal q) => CartLine(
    variantId: variantId,
    description: description,
    quantity: q,
    unitPrice: unitPrice,
    tracksStock: tracksStock,
    igvAffectationCode: igvAffectationCode,
  );
}

const paymentMethods = ['cash', 'yape', 'plin', 'card', 'transfer', 'other'];

class PaymentInput {
  const PaymentInput({required this.method, required this.amount, this.tendered, this.reference});

  final String method;
  final Decimal amount;
  final Decimal? tendered; // efectivo entregado (para el vuelto)
  final String? reference; // n.º de operación Yape/Plin

  Decimal get change => tendered == null ? Decimal.zero : tendered! - amount;
}

class SaleResult {
  SaleResult({
    required this.saleId,
    required this.localNumber,
    required this.total,
    required this.change,
    Decimal? owed,
  }) : owed = owed ?? Decimal.zero;

  final String saleId;
  final String localNumber;
  final Decimal total;
  final Decimal change;
  final Decimal owed; // lo que quedó fiado
}

abstract final class SaleStatus {
  static const completed = 'completed';
  static const voidPending = 'void_pending';
  static const voided = 'voided';
}

/// Stock local inmediato (delta con signo). Puede quedar negativo (ADR-008); el servidor manda el
/// valor consolidado al sincronizar.
Future<void> addLocalStock(AppDatabase db, String variantId, Decimal delta) async {
  final row = await (db.select(db.localStock)..where((s) => s.variantId.equals(variantId))).getSingleOrNull();
  final current = row == null ? Decimal.zero : Decimal.parse(row.quantity);
  await db
      .into(db.localStock)
      .insertOnConflictUpdate(
        LocalStockCompanion.insert(
          variantId: variantId,
          quantity: (current + delta).toString(),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );
}

/// Suma (o resta, con delta negativo) a lo que debe un cliente, en este celular.
Future<void> addCustomerBalance(AppDatabase db, String customerId, Decimal delta) async {
  final c = await (db.select(db.localCustomers)..where((c) => c.id.equals(customerId))).getSingle();
  await (db.update(db.localCustomers)..where((c) => c.id.equals(customerId))).write(
    LocalCustomersCompanion(balance: Value(formatMoney(Decimal.parse(c.balance) + delta))),
  );
}

class SaleException implements Exception {
  SaleException(this.message);
  final String message;
}

class SalesRepository {
  SalesRepository(this.db);

  final AppDatabase db;

  static const _saleCounter = 'sale_number';

  /// Completa una venta (US-G-01). Funciona sin conexión: escribe venta, líneas, cobros y stock
  /// local y encola `sale.complete` en UNA transacción. El contenido coincide con el contrato del
  /// servidor (API_CONTRACTS §5.1), que recalcula y exige los mismos importes (ADR-003).
  Future<SaleResult> completeSale(
    List<CartLine> lines,
    List<PaymentInput> payments, {
    String? customerId,
    DateTime? at,
  }) async {
    if (lines.isEmpty) throw SaleException('Agrega al menos un producto.');
    final deviceCode = int.tryParse(await db.getState('device_code') ?? '');
    if (deviceCode == null) throw SaleException('Este celular aún no está registrado en el negocio.');

    final amounts = [for (final l in lines) l.amounts];
    final head = sumLines(amounts);
    final paid = payments.fold(Decimal.zero, (a, p) => a + p.amount);
    if (paid > head.total) {
      throw SaleException(
        'El cobro (S/ ${formatMoney(paid)}) no puede ser mayor que el total (S/ ${formatMoney(head.total)}).',
      );
    }
    if (paid < head.total && customerId == null) {
      // Lo que no se cobra queda como deuda de un cliente con nombre (fiado, US-I-01).
      throw SaleException(
        'El cobro (S/ ${formatMoney(paid)}) debe ser igual al total (S/ ${formatMoney(head.total)}), '
        'o elige "Fiado" y el cliente.',
      );
    }
    if (customerId != null &&
        await (db.select(db.localCustomers)..where((c) => c.id.equals(customerId))).getSingleOrNull() ==
            null) {
      throw SaleException('Ese cliente no está en este celular.');
    }
    final owed = head.total - paid;
    for (final p in payments) {
      if (!paymentMethods.contains(p.method)) throw SaleException('Método de pago desconocido.');
      if (p.tendered != null && (p.method != 'cash' || p.tendered! < p.amount)) {
        throw SaleException('El efectivo entregado no alcanza.');
      }
    }

    final saleId = newId();
    final occurred = (at ?? DateTime.now()).toUtc();
    final itemIds = [for (final _ in lines) newId()];
    final paymentIds = [for (final _ in payments) newId()];
    late String localNumber;

    await db.transaction(() async {
      final n = await db.nextCounter(_saleCounter);
      localNumber = 'D${deviceCode.toString().padLeft(3, '0')}-${n.toString().padLeft(6, '0')}';
      final payload = <String, dynamic>{
        'id': saleId,
        'local_number': localNumber,
        'mode': 'quick',
        'customer_id': ?customerId,
        'items': [
          for (final (i, l) in lines.indexed)
            {
              'id': itemIds[i],
              'line_no': i + 1,
              'variant_id': l.variantId,
              'description': l.description,
              'quantity': l.quantity.toString(),
              'unit_price': l.unitPrice.toString(),
              'discount': '0.00',
              'igv_affectation_code': l.igvAffectationCode,
              'tax_rate': taxRateFor(l.igvAffectationCode).toString(),
              'line_subtotal': formatMoney(amounts[i].subtotal),
              'line_tax': formatMoney(amounts[i].tax),
              'line_total': formatMoney(amounts[i].total),
            },
        ],
        'totals': {
          'subtotal': formatMoney(head.subtotal),
          'tax_total': formatMoney(head.tax),
          'discount_total': '0.00',
          'total': formatMoney(head.total),
        },
        'payments': [
          for (final (i, p) in payments.indexed)
            {
              'id': paymentIds[i],
              'method': p.method,
              'amount': formatMoney(p.amount),
              if (p.tendered != null) 'tendered': formatMoney(p.tendered!),
              if (p.reference != null && p.reference!.isNotEmpty) 'reference': p.reference,
            },
        ],
      };
      await db.writeWithOp(
        opType: 'sale.complete',
        entityType: 'sale',
        entityId: saleId,
        payload: payload,
        occurredAt: occurred,
        write: () async {
          await db
              .into(db.localSales)
              .insert(
                LocalSalesCompanion.insert(
                  id: saleId,
                  localNumber: localNumber,
                  occurredAt: occurred.millisecondsSinceEpoch,
                  subtotal: formatMoney(head.subtotal),
                  taxTotal: formatMoney(head.tax),
                  total: formatMoney(head.total),
                  customerId: Value(customerId),
                ),
              );
          if (customerId != null && owed > Decimal.zero) await addCustomerBalance(db, customerId, owed);
          for (final (i, l) in lines.indexed) {
            await db
                .into(db.localSaleItems)
                .insert(
                  LocalSaleItemsCompanion.insert(
                    id: itemIds[i],
                    saleId: saleId,
                    lineNo: i + 1,
                    variantId: l.variantId,
                    description: l.description,
                    quantity: l.quantity.toString(),
                    unitPrice: l.unitPrice.toString(),
                    lineTotal: formatMoney(amounts[i].total),
                  ),
                );
            if (l.tracksStock) await addLocalStock(db, l.variantId, -l.quantity);
          }
          for (final (i, p) in payments.indexed) {
            await db
                .into(db.localPayments)
                .insert(
                  LocalPaymentsCompanion.insert(
                    id: paymentIds[i],
                    saleId: saleId,
                    method: p.method,
                    amount: formatMoney(p.amount),
                    tendered: Value(p.tendered == null ? null : formatMoney(p.tendered!)),
                    reference: Value(p.reference),
                  ),
                );
          }
        },
      );
    });
    final change = payments.fold(Decimal.zero, (a, p) => a + p.change);
    return SaleResult(
      saleId: saleId,
      localNumber: localNumber,
      total: head.total,
      change: change,
      owed: owed,
    );
  }

  /// Anula una venta (US-G-04). Queda "anulación pendiente" hasta que el servidor la confirme:
  /// la autorización (permiso o PIN de quien autoriza) se verifica allá, nunca solo en el celular.
  /// El stock y el saldo del cliente se corrigen con lo que devuelve el servidor al sincronizar;
  /// si el servidor la rechaza, la venta vuelve a "completada" ([revertVoid]).
  Future<void> voidSale(String saleId, {required String reason, String? authorizerPin}) async {
    final sale = await (db.select(db.localSales)..where((s) => s.id.equals(saleId))).getSingleOrNull();
    if (sale == null) throw SaleException('No encontramos esa venta.');
    if (sale.status != 'completed') throw SaleException('Esa venta ya fue anulada.');
    final why = reason.trim();
    if (why.length < 3) throw SaleException('Escribe el motivo de la anulación.');
    if (authorizerPin != null && !RegExp(r'^[0-9]{4,6}$').hasMatch(authorizerPin)) {
      throw SaleException('El PIN tiene de 4 a 6 números.');
    }
    await db.writeWithOp(
      opType: 'sale.void',
      entityType: 'sale',
      entityId: saleId,
      payload: {
        'id': saleId,
        'reason': why,
        if (authorizerPin != null) 'authorization': {'pin': authorizerPin},
      },
      write: () => (db.update(db.localSales)..where((s) => s.id.equals(saleId))).write(
        const LocalSalesCompanion(status: Value(SaleStatus.voidPending)),
      ),
    );
  }

  /// El servidor rechazó la anulación (PIN incorrecto, sin permiso…): la venta sigue vigente.
  Future<void> revertVoid(String saleId) =>
      (db.update(db.localSales)..where((s) => s.id.equals(saleId) & s.status.equals(SaleStatus.voidPending)))
          .write(const LocalSalesCompanion(status: Value(SaleStatus.completed)));

  /// Ventas del día, las más recientes primero (incluye anuladas, para que se vea qué pasó).
  Future<List<LocalSale>> todaySales({DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day).toUtc().millisecondsSinceEpoch;
    return (db.select(db.localSales)
          ..where((s) => s.occurredAt.isBiggerOrEqualValue(start))
          ..orderBy([(s) => OrderingTerm.desc(s.occurredAt)]))
        .get();
  }

  /// Ventas registradas hoy en este negocio (hora local del celular).
  Future<({int count, Decimal total})> todaySummary({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day).toUtc().millisecondsSinceEpoch;
    final rows = await (db.select(
      db.localSales,
    )..where((s) => s.occurredAt.isBiggerOrEqualValue(start) & s.status.equals('completed'))).get();
    final total = rows.fold(Decimal.zero, (a, s) => a + Decimal.parse(s.total));
    return (count: rows.length, total: total);
  }

  /// Venta recibida del servidor (de este u otro celular): se guarda o se marca como sincronizada.
  Future<void> applyServerSale(Map<String, dynamic> data, {required bool fromThisDevice}) async {
    final id = data['id'] as String;
    final existing = await (db.select(db.localSales)..where((s) => s.id.equals(id))).getSingleOrNull();
    if (existing != null) {
      await (db.update(db.localSales)..where((s) => s.id.equals(id))).write(
        LocalSalesCompanion(
          synced: const Value(true),
          status: Value(data['status'] as String),
          customerId: Value(data['customer_id'] as String?),
        ),
      );
      return;
    }
    await db.transaction(() async {
      await db
          .into(db.localSales)
          .insert(
            LocalSalesCompanion.insert(
              id: id,
              localNumber: data['local_number'] as String,
              occurredAt: DateTime.parse(data['occurred_at'] as String).toUtc().millisecondsSinceEpoch,
              subtotal: data['subtotal'] as String,
              taxTotal: data['tax_total'] as String,
              total: data['total'] as String,
              status: Value(data['status'] as String),
              fromThisDevice: Value(fromThisDevice),
              synced: const Value(true),
              customerId: Value(data['customer_id'] as String?),
            ),
          );
      for (final i in (data['items'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        await db
            .into(db.localSaleItems)
            .insert(
              LocalSaleItemsCompanion.insert(
                id: i['id'] as String,
                saleId: id,
                lineNo: i['line_no'] as int,
                variantId: i['variant_id'] as String,
                description: i['description'] as String,
                quantity: i['quantity'] as String,
                unitPrice: i['unit_price'] as String,
                lineTotal: i['line_total'] as String,
              ),
            );
      }
    });
  }
}
