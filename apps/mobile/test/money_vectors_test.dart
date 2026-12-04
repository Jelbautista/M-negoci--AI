import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/core/money.dart';

/// La app calcula exactamente igual que el servidor (ADR-003): mismos vectores que
/// `services/api/tests/test_money_vectors.py`.
void main() {
  final file = File('../../shared/money_vectors.json');

  test('vectores compartidos con el servidor', () {
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final cases = (data['cases'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(cases.length, greaterThanOrEqualTo(200));
    final mismatches = <String>[];
    for (final (i, c) in cases.indexed) {
      final line = computeLine(
        quantity: Decimal.parse(c['quantity'] as String),
        unitPrice: Decimal.parse(c['unit_price'] as String),
        taxRate: Decimal.parse(c['tax_rate'] as String),
        discount: Decimal.parse(c['discount'] as String),
      );
      final got = [formatMoney(line.subtotal), formatMoney(line.tax), formatMoney(line.total)];
      final want = [c['line_subtotal'], c['line_tax'], c['line_total']];
      if (got.join('|') != want.join('|')) mismatches.add('#$i got=$got want=$want');
    }
    expect(mismatches, isEmpty);
  });

  test('validaciones', () {
    expect(() => parseMoney('10.005'), throwsA(isA<MoneyError>()));
    expect(() => parseMoney('abc'), throwsA(isA<MoneyError>()));
    expect(parseUnitPrice('0.0833').toString(), '0.0833');
    expect(
      () => computeLine(quantity: Decimal.zero, unitPrice: Decimal.one, taxRate: Decimal.zero),
      throwsA(isA<MoneyError>()),
    );
    expect(
      () => computeLine(
        quantity: Decimal.one,
        unitPrice: Decimal.one,
        taxRate: Decimal.zero,
        discount: Decimal.parse('1.01'),
      ),
      throwsA(isA<MoneyError>()),
    );
  });

  test('suma de líneas', () {
    final a = computeLine(
      quantity: Decimal.parse('4'),
      unitPrice: Decimal.parse('2.5'),
      taxRate: Decimal.parse('0.18'),
    );
    final b = computeLine(
      quantity: Decimal.one,
      unitPrice: Decimal.parse('2.5'),
      taxRate: Decimal.parse('0.18'),
    );
    final head = sumLines([a, b]);
    expect(formatMoney(head.total), '12.50');
    expect(head.subtotal + head.tax, head.total);
  });
}
