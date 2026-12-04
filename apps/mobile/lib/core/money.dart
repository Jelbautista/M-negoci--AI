import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

/// Dinero exacto y cálculo de impuestos por línea (ADR-003). Debe coincidir al céntimo con
/// `services/api/app/core/money.py`; ambos se verifican contra `shared/money_vectors.json`.
///
/// Precio con impuestos incluidos. Por línea:
///   line_total    = round2(quantity × unit_price) − discount
///   line_subtotal = round2(line_total / (1 + tax_rate))
///   line_tax      = line_total − line_subtotal
/// Redondeo "half up" (los importes son no negativos).
class MoneyError implements Exception {
  MoneyError(this.message);
  final String message;

  @override
  String toString() => 'MoneyError: $message';
}

final Decimal _zero = Decimal.zero;
final Decimal _one = Decimal.one;
final BigInt _hundred = BigInt.from(100);

Decimal _parse(String value, int maxScale, String kind) {
  final d = Decimal.tryParse(value.trim());
  if (d == null) throw MoneyError('$kind: valor no numérico "$value"');
  if (d.scale > maxScale) throw MoneyError('$kind: admite como máximo $maxScale decimales ("$value")');
  return d;
}

Decimal parseMoney(String v) => _parse(v, 2, 'importe');
Decimal parseUnitPrice(String v) => _parse(v, 4, 'precio unitario');
Decimal parseQuantity(String v) => _parse(v, 3, 'cantidad');
Decimal parseRate(String v) => _parse(v, 4, 'tasa');

/// Redondea un racional exacto a 2 decimales (mitades hacia arriba).
Decimal round2(Rational value) {
  final cents = (value * Rational(_hundred)).round();
  return (Rational(cents) / Rational(_hundred)).toDecimal();
}

/// Representación de dinero en la API y en pantalla: siempre 2 decimales ("10.00").
String formatMoney(Decimal value) => value.toStringAsFixed(2);

class LineAmounts {
  const LineAmounts({required this.subtotal, required this.tax, required this.total});

  final Decimal subtotal;
  final Decimal tax;
  final Decimal total;

  static final LineAmounts zero = LineAmounts(subtotal: _zero, tax: _zero, total: _zero);

  LineAmounts operator +(LineAmounts o) =>
      LineAmounts(subtotal: subtotal + o.subtotal, tax: tax + o.tax, total: total + o.total);
}

LineAmounts computeLine({
  required Decimal quantity,
  required Decimal unitPrice,
  required Decimal taxRate,
  Decimal? discount,
}) {
  final disc = discount ?? _zero;
  if (quantity <= _zero) throw MoneyError('la cantidad debe ser mayor que cero');
  if (unitPrice < _zero) throw MoneyError('el precio unitario no puede ser negativo');
  if (disc < _zero) throw MoneyError('el descuento no puede ser negativo');
  if (taxRate < _zero || taxRate >= _one) throw MoneyError('la tasa de impuesto debe estar entre 0 y 1');
  final gross = round2((quantity * unitPrice).toRational());
  if (disc > gross) throw MoneyError('el descuento no puede superar el importe de la línea');
  final total = gross - disc;
  final subtotal = round2(total.toRational() / (_one + taxRate).toRational());
  return LineAmounts(subtotal: subtotal, tax: total - subtotal, total: total);
}

/// Totales de la venta = suma de líneas (igual que el trigger del servidor).
LineAmounts sumLines(Iterable<LineAmounts> lines) => lines.fold(LineAmounts.zero, (a, b) => a + b);
