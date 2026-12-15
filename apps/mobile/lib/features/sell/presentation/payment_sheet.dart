import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../data/sales_repository.dart';
import '../../operations/presentation/credit_panel.dart';
import '../application/sell_providers.dart';

/// Cobro en una sola pantalla (FIRST_SALE_FLOW §4). Devuelve el resultado de la venta o `null`.
class PaymentSheet extends ConsumerStatefulWidget {
  const PaymentSheet({super.key});

  @override
  ConsumerState<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<PaymentSheet> {
  Decimal? _tendered;
  String? _walletMethod; // yape / plin
  bool _credit = false; // fiado
  final _reference = TextEditingController();
  final _other = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    _other.dispose();
    super.dispose();
  }

  Future<void> _pay(List<PaymentInput> payments, {String? customerId}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(checkoutProvider).pay(payments, customerId: customerId);
      if (mounted) Navigator.of(context).pop(result);
    } on SaleException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = ref.watch(cartTotalProvider);
    final theme = Theme.of(context);
    final change = _tendered == null ? null : _tendered! - total;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Total', style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            Text(
              'S/ ${formatMoney(total)}',
              key: const Key('payment_total'),
              style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_credit) ...[
              CreditPanel(
                total: total,
                busy: _busy,
                onConfirm: (customerId, upfront) => _pay([
                  if (upfront > Decimal.zero) PaymentInput(method: 'cash', amount: upfront),
                ], customerId: customerId),
              ),
              TextButton(
                onPressed: () => setState(() => _credit = false),
                child: const Text('Otro medio de pago'),
              ),
            ] else if (_walletMethod == null) ...[
              FilledButton.icon(
                key: const Key('pay_exact'),
                onPressed: _busy ? null : () => _pay([PaymentInput(method: 'cash', amount: total)]),
                icon: const Icon(Icons.payments),
                label: const Text('Efectivo exacto'),
              ),
              const SizedBox(height: 16),
              Text('Me pagó con…', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final bill in ['10', '20', '50', '100'])
                    if (Decimal.parse(bill) >= total)
                      ChoiceChip(
                        key: Key('bill_$bill'),
                        label: Text('S/ $bill', style: const TextStyle(fontSize: 18)),
                        selected: _tendered == Decimal.parse(bill),
                        onSelected: (_) => setState(() => _tendered = Decimal.parse(bill)),
                      ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('tendered_other'),
                controller: _other,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: const InputDecoration(labelText: 'Otro monto', prefixText: 'S/ '),
                onChanged: (v) => setState(() => _tendered = Decimal.tryParse(v.replaceAll(',', '.'))),
              ),
              if (change != null) ...[
                const SizedBox(height: 12),
                Text(
                  change < Decimal.zero
                      ? 'Falta S/ ${formatMoney(-change)}'
                      : 'Vuelto: S/ ${formatMoney(change)}',
                  key: const Key('change_text'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: change < Decimal.zero ? theme.colorScheme.error : theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('pay_cash_change'),
                  onPressed: _busy || change < Decimal.zero
                      ? null
                      : () => _pay([PaymentInput(method: 'cash', amount: total, tendered: _tendered)]),
                  child: const Text('Cobrar en efectivo'),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final (method, label) in [('yape', 'Yape'), ('plin', 'Plin')]) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: Key('pay_$method'),
                        onPressed: _busy ? null : () => setState(() => _walletMethod = method),
                        icon: const Icon(Icons.phone_android),
                        label: Text(label),
                      ),
                    ),
                    if (method == 'yape') const SizedBox(width: 12),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('pay_credit'),
                onPressed: _busy ? null : () => setState(() => _credit = true),
                icon: const Icon(Icons.menu_book),
                label: const Text('Fiado (me paga después)'),
              ),
            ] else ...[
              Text(
                _walletMethod == 'yape' ? 'Cobro con Yape' : 'Cobro con Plin',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('wallet_reference'),
                controller: _reference,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'N.° de operación (opcional)',
                  helperText: 'Te sirve para verificar el pago después',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('pay_wallet_confirm'),
                onPressed: _busy
                    ? null
                    : () => _pay([
                        PaymentInput(
                          method: _walletMethod!,
                          amount: total,
                          reference: _reference.text.trim(),
                        ),
                      ]),
                child: const Text('Ya me pagaron'),
              ),
              TextButton(
                onPressed: () => setState(() => _walletMethod = null),
                child: const Text('Otro medio de pago'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}
