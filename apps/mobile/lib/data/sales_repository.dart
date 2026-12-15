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
  const SaleResult({
    required this.saleId,
    required this.localNumber,
    required this.total,
    required this.change,
  });

  final String saleId;
  final String localNumber;
  final Decimal total;
  final Decimal change;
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
  Future<SaleResult> completeSale(List<CartLine> lines, List<PaymentInput> payments, {DateTime? at}) async {
    if (lines.isEmpty) throw SaleException('Agrega al menos un producto.');
    final deviceCode = int.tryParse(await db.getState('device_code') ?? '');
    if (deviceCode == null) throw SaleException('Este celular aún no está registrado en el negocio.');

    final amounts = [for (final l in lines) l.amounts];
    final head = sumLines(amounts);
    final paid = payments.fold(Decimal.zero, (a, p) => a + p.amount);
    if (paid != head.total) {
      // MVP 2.2: venta al contado. El fiado (con cliente) llega en el incremento 2.3.
      throw SaleException(
        'El cobro (S/ ${formatMoney(paid)}) debe ser igual al total (S/ ${formatMoney(head.total)}).',
      );
    }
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
                ),
              );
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
            if (l.tracksStock) await _decrementStock(l.variantId, l.quantity);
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
    return SaleResult(saleId: saleId, localNumber: localNumber, total: head.total, change: change);
  }

  /// Stock local inmediato. Puede quedar negativo (ADR-008); el servidor manda el valor consolidado.
  Future<void> _decrementStock(String variantId, Decimal quantity) async {
    final row = await (db.select(
      db.localStock,
    )..where((s) => s.variantId.equals(variantId))).getSingleOrNull();
    final current = row == null ? Decimal.zero : Decimal.parse(row.quantity);
    await db
        .into(db.localStock)
        .insertOnConflictUpdate(
          LocalStockCompanion.insert(
            variantId: variantId,
            quantity: (current - quantity).toString(),
            updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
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
        LocalSalesCompanion(synced: const Value(true), status: Value(data['status'] as String)),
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
