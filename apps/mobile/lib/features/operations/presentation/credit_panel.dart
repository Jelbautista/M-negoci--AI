import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../data/db/database.dart';
import '../../../data/operations_repository.dart';
import '../application/operations_providers.dart';

/// Venta al fiado (US-I-01): elegir o crear el cliente y, si deja algo, cuánto pagó ahora.
class CreditPanel extends ConsumerStatefulWidget {
  const CreditPanel({required this.total, required this.busy, required this.onConfirm, super.key});

  final Decimal total;
  final bool busy;
  final Future<void> Function(String customerId, Decimal upfront) onConfirm;

  @override
  ConsumerState<CreditPanel> createState() => _CreditPanelState();
}

class _CreditPanelState extends ConsumerState<CreditPanel> {
  final _name = TextEditingController();
  final _upfront = TextEditingController();
  LocalCustomer? _selected;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _upfront.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _error = null);
    var upfront = Decimal.zero;
    final raw = _upfront.text.trim().replaceAll(',', '.');
    if (raw.isNotEmpty) {
      final parsed = Decimal.tryParse(raw);
      if (parsed == null || parsed < Decimal.zero || parsed >= widget.total) {
        setState(() => _error = 'Lo que paga ahora debe ser menor que el total.');
        return;
      }
      upfront = parsed;
    }
    var customer = _selected;
    if (customer == null) {
      try {
        customer = await ref.read(customerRepositoryProvider).createCustomer(name: _name.text);
      } on OperationException catch (e) {
        setState(() => _error = e.message);
        return;
      }
    }
    await widget.onConfirm(customer.id, upfront);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _name.text.trim().toLowerCase();
    final customers = ref.watch(customersProvider).value ?? const <LocalCustomer>[];
    final matches = query.isEmpty
        ? customers.take(5).toList()
        : customers.where((c) => c.name.toLowerCase().contains(query)).take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Fiado: ¿a quién?', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        if (_selected == null) ...[
          TextField(
            key: const Key('credit_customer_name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre del cliente',
              helperText: 'Elige uno de la lista o escribe uno nuevo',
            ),
            onChanged: (_) => setState(() {}),
          ),
          for (final c in matches)
            ListTile(
              key: Key('credit_pick_${c.name}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person),
              title: Text(c.name),
              subtitle: Decimal.parse(c.balance) > Decimal.zero
                  ? Text('Ya debe S/ ${formatMoney(Decimal.parse(c.balance))}')
                  : null,
              onTap: () => setState(() => _selected = c),
            ),
        ] else
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person),
            title: Text(_selected!.name, key: const Key('credit_selected')),
            trailing: TextButton(
              onPressed: () => setState(() => _selected = null),
              child: const Text('Cambiar'),
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('credit_upfront'),
          controller: _upfront,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: const InputDecoration(
            labelText: '¿Te dejó algo ahora? (opcional)',
            prefixText: 'S/ ',
            helperText: 'En efectivo. El resto queda en su cuenta.',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            key: const Key('credit_error'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('credit_confirm'),
          onPressed: widget.busy || (_selected == null && _name.text.trim().isEmpty) ? null : _confirm,
          icon: const Icon(Icons.menu_book),
          label: const Text('Anotar en su cuenta'),
        ),
      ],
    );
  }
}
