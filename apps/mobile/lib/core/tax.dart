import 'package:decimal/decimal.dart';

/// Tasa de impuesto por afectación (catálogo SUNAT, ver docs/sunat/INTEGRATION_PLAN.md §2.4).
///
/// PENDIENTE (T1–T2 del plan SUNAT): las tasas deben venir de reglas tributarias versionadas por
/// fecha y régimen, descargadas del servidor. Mientras tanto: gravado (10) = 18 %; exonerado (20) e
/// inafecto (30) = 0 %. La tasa usada queda copiada en cada línea de venta.
Decimal taxRateFor(String igvAffectationCode) => switch (igvAffectationCode) {
  '10' => Decimal.parse('0.18'),
  _ => Decimal.zero,
};
