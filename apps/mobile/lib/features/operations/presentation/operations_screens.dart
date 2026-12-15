import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../data/db/database.dart';
import '../../../data/operations_repository.dart';
import '../../../data/sales_repository.dart';
import '../../sell/application/sell_providers.dart';
import '../application/operations_providers.dart';

final _moneyInput = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
const _moneyKeyboard = TextInputType.numberWithOptions(decimal: true);

String _time(BuildContext context, int epochMs) =>
    TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(epochMs)).format(context);

void _toast(BuildContext context, String text, {Key? key}) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(key: key, content: Text(text)));

const _methods = {'cash': 'Efectivo', 'yape': 'Yape', 'plin': 'Plin', 'transfer': 'Transferencia'};

class _MethodPicker extends StatelessWidget {
  const _MethodPicker({required this.value, required this.onChanged, this.prefix = 'method'});

  final String value;
  final ValueChanged<String> onChanged;
  final String prefix;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(:key, value: label) in _methods.entries)
        ChoiceChip(
          key: Key('${prefix}_$key'),
          label: Text(label),
          selected: value == key,
          onSelected: (_) => onChanged(key),
        ),
    ],
  );
}

// ------------------------------------------------------------------------------------------- caja

/// Abrir y cerrar caja (US-K-01, US-K-02).
class CashScreen extends ConsumerStatefulWidget {
  const CashScreen({super.key});

  @override
  ConsumerState<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends ConsumerState<CashScreen> {
  final _amount = TextEditingController();
  String? _error;
  String? _result;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final message = await action();
      _amount.clear();
      await ref.read(refresherProvider).afterOperation();
      setState(() => _result = message);
    } on OperationException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(cashSummaryProvider);
    final last = ref.watch(lastClosedCashProvider).value;
    final theme = Theme.of(context);
    final repo = ref.read(cashRepositoryProvider);
    final open = summary.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Caja')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (summary.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (open == null) ...[
              Text('La caja está cerrada', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Ábrela con el sencillo que tienes para dar vuelto.'),
              const SizedBox(height: 12),
              TextField(
                key: const Key('cash_opening'),
                controller: _amount,
                keyboardType: _moneyKeyboard,
                inputFormatters: _moneyInput,
                decoration: const InputDecoration(labelText: 'Sencillo inicial', prefixText: 'S/ '),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('cash_open'),
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await repo.openCash(_amount.text.trim().isEmpty ? '0' : _amount.text);
                        return null;
                      }),
                child: const Text('Abrir caja'),
              ),
            ] else ...[
              Text(
                'Abierta desde las ${_time(context, open.session.openedAt)}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('Debería haber en efectivo', style: theme.textTheme.titleMedium),
              Text(
                'S/ ${formatMoney(open.expected)}',
                key: const Key('cash_expected'),
                style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                'Sencillo S/ ${open.session.openingAmount} + cobros en efectivo − gastos y compras en efectivo.',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('cash_counted'),
                controller: _amount,
                keyboardType: _moneyKeyboard,
                inputFormatters: _moneyInput,
                decoration: const InputDecoration(labelText: '¿Cuánto contaste?', prefixText: 'S/ '),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('cash_close'),
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        final r = await repo.closeCash(_amount.text);
                        final diff = r.difference;
                        return diff == Decimal.zero
                            ? 'Caja cuadrada: S/ ${formatMoney(r.expected)}'
                            : diff > Decimal.zero
                            ? 'Sobran S/ ${formatMoney(diff)}'
                            : 'Faltan S/ ${formatMoney(-diff)}';
                      }),
                child: const Text('Cerrar caja'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('cash_error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 16),
              Text(
                _result!,
                key: const Key('cash_result'),
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
            if (open == null && last != null) ...[
              const SizedBox(height: 24),
              Text('Último cierre', style: theme.textTheme.titleMedium),
              Text(
                'Esperado S/ ${last.expectedCash ?? '…'} · contado S/ ${last.countedCash ?? '…'}',
                key: const Key('cash_last_close'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------- ventas de hoy

/// Ventas del día con opción de anular (US-G-04). El vendedor necesita el PIN de quien autoriza.
class TodaySalesScreen extends ConsumerWidget {
  const TodaySalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(todaySalesProvider).value ?? const <LocalSale>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Ventas de hoy')),
      body: sales.isEmpty
          ? const Center(child: Text('Todavía no hay ventas hoy.'))
          : ListView.separated(
              itemCount: sales.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = sales[i];
                final status = switch (s.status) {
                  SaleStatus.voidPending => 'Anulación por confirmar',
                  SaleStatus.voided => 'Anulada',
                  _ => null,
                };
                return ListTile(
                  key: Key('sale_${s.localNumber}'),
                  title: Text('S/ ${s.total}'),
                  subtitle: Text(
                    '${s.localNumber} · ${_time(context, s.occurredAt)}'
                    '${s.customerId != null ? ' · fiado' : ''}${status == null ? '' : ' · $status'}',
                  ),
                  trailing: s.status == SaleStatus.completed
                      ? TextButton(
                          key: Key('void_${s.localNumber}'),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => VoidSaleDialog(sale: s),
                          ),
                          child: const Text('Anular'),
                        )
                      : null,
                );
              },
            ),
    );
  }
}

class VoidSaleDialog extends ConsumerStatefulWidget {
  const VoidSaleDialog({required this.sale, super.key});

  final LocalSale sale;

  @override
  ConsumerState<VoidSaleDialog> createState() => _VoidSaleDialogState();
}

class _VoidSaleDialogState extends ConsumerState<VoidSaleDialog> {
  final _reason = TextEditingController();
  final _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit(bool manager) async {
    try {
      await ref
          .read(salesRepositoryProvider)
          .voidSale(widget.sale.id, reason: _reason.text, authorizerPin: manager ? null : _pin.text.trim());
    } on SaleException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    await ref.read(refresherProvider).afterOperation();
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(context, 'Anulación enviada. Se confirma al sincronizar.', key: const Key('void_done'));
  }

  @override
  Widget build(BuildContext context) {
    final manager = ref.watch(isManagerProvider);
    return AlertDialog(
      title: Text('Anular venta de S/ ${widget.sale.total}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('El stock y la deuda del cliente se corrigen solos. Queda registrado quién anuló.'),
            const SizedBox(height: 12),
            TextField(
              key: const Key('void_reason'),
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Motivo', hintText: 'Me equivoqué de producto'),
            ),
            if (!manager) ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('void_pin'),
                controller: _pin,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'PIN de la dueña o del administrador',
                  helperText: 'Pídele que lo escriba',
                ),
              ),
            ],
            if (_error != null)
              Text(
                _error!,
                key: const Key('void_error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('void_confirm'),
          onPressed: () => _submit(manager),
          child: const Text('Anular'),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------------------------- deudores

/// Clientes que deben y abonos (US-I-02).
class DebtorsScreen extends ConsumerWidget {
  const DebtorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtors = ref.watch(debtorsProvider).value ?? const <LocalCustomer>[];
    final total = debtors.fold(Decimal.zero, (a, c) => a + Decimal.parse(c.balance));
    return Scaffold(
      appBar: AppBar(title: const Text('Te deben')),
      body: debtors.isEmpty
          ? const Center(child: Text('Nadie te debe. ¡Bien!'))
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'En total te deben S/ ${formatMoney(total)}',
                    key: const Key('debt_total'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                for (final c in debtors)
                  ListTile(
                    key: Key('debtor_${c.name}'),
                    leading: const Icon(Icons.person),
                    title: Text(c.name),
                    subtitle: Text('Debe S/ ${c.balance}${c.phone == null ? '' : ' · ${c.phone}'}'),
                    trailing: TextButton(
                      key: Key('abono_${c.name}'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => AccountPaymentDialog(customer: c),
                      ),
                      child: const Text('Abonar'),
                    ),
                  ),
              ],
            ),
    );
  }
}

class AccountPaymentDialog extends ConsumerStatefulWidget {
  const AccountPaymentDialog({required this.customer, super.key});

  final LocalCustomer customer;

  @override
  ConsumerState<AccountPaymentDialog> createState() => _AccountPaymentDialogState();
}

class _AccountPaymentDialogState extends ConsumerState<AccountPaymentDialog> {
  final _amount = TextEditingController();
  String _method = 'cash';
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await ref
          .read(customerRepositoryProvider)
          .recordPayment(customerId: widget.customer.id, amount: _amount.text, method: _method);
    } on OperationException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    await ref.read(refresherProvider).afterOperation();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Abono de ${widget.customer.name}'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Debe S/ ${widget.customer.balance}'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('abono_amount'),
            controller: _amount,
            keyboardType: _moneyKeyboard,
            inputFormatters: _moneyInput,
            decoration: const InputDecoration(labelText: '¿Cuánto te paga?', prefixText: 'S/ '),
          ),
          const SizedBox(height: 12),
          _MethodPicker(
            value: _method,
            prefix: 'abono_method',
            onChanged: (m) => setState(() => _method = m),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                key: const Key('abono_error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
      FilledButton(key: const Key('abono_confirm'), onPressed: _submit, child: const Text('Registrar abono')),
    ],
  );
}

// --------------------------------------------------------------------------------------- gastos

/// Gastos del negocio (US-K-03): solo dueño y administrador.
class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _category = 'supplies';
  String _method = 'cash';
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    try {
      await ref
          .read(cashRepositoryProvider)
          .recordExpense(
            category: _category,
            amount: _amount.text,
            paymentMethod: _method,
            description: _note.text,
          );
    } on OperationException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    _amount.clear();
    _note.clear();
    await ref.read(refresherProvider).afterOperation();
  }

  @override
  Widget build(BuildContext context) {
    final expenses = ref.watch(todayExpensesProvider).value ?? const <LocalExpense>[];
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Gastos')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('¿En qué gastaste?', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(:key, value: label) in expenseCategories.entries)
                ChoiceChip(
                  key: Key('expense_cat_$key'),
                  label: Text(label),
                  selected: _category == key,
                  onSelected: (_) => setState(() => _category = key),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('expense_amount'),
            controller: _amount,
            keyboardType: _moneyKeyboard,
            inputFormatters: _moneyInput,
            decoration: const InputDecoration(labelText: 'Monto', prefixText: 'S/ '),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('expense_note'),
            controller: _note,
            decoration: const InputDecoration(labelText: 'Detalle (opcional)'),
          ),
          const SizedBox(height: 12),
          _MethodPicker(
            value: _method,
            prefix: 'expense_method',
            onChanged: (m) => setState(() => _method = m),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                key: const Key('expense_error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(key: const Key('expense_save'), onPressed: _save, child: const Text('Guardar gasto')),
          const SizedBox(height: 24),
          Text('Hoy', style: theme.textTheme.titleMedium),
          if (expenses.isEmpty) const Text('Sin gastos hoy.'),
          for (final e in expenses)
            ListTile(
              key: Key('expense_${e.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text('${expenseCategories[e.category] ?? e.category} · S/ ${e.amount}'),
              subtitle: Text(
                '${_methods[e.paymentMethod] ?? e.paymentMethod}'
                '${e.description == null ? '' : ' · ${e.description}'}'
                '${e.status == 'voided' ? ' · anulado' : ''}',
              ),
              trailing: e.status == 'recorded'
                  ? IconButton(
                      tooltip: 'Anular gasto',
                      icon: const Icon(Icons.undo),
                      onPressed: () async {
                        await ref.read(cashRepositoryProvider).voidExpense(e.id);
                        await ref.read(refresherProvider).afterOperation();
                      },
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------ stock y compras

/// Acciones de stock de un producto (dueño/administrador): "Llegó mercadería" y "Contar".
class StockActionsSheet extends ConsumerStatefulWidget {
  const StockActionsSheet({required this.variantId, required this.name, required this.stock, super.key});

  final String variantId;
  final String name;
  final Decimal? stock;

  @override
  ConsumerState<StockActionsSheet> createState() => _StockActionsSheetState();
}

class _StockActionsSheetState extends ConsumerState<StockActionsSheet> {
  bool _counting = false;
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  bool _paid = true;
  String _method = 'cash';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(stockRepositoryProvider);
    try {
      if (_counting) {
        await repo.count(widget.variantId, _quantity.text);
      } else {
        await repo.receivePurchase(
          [PurchaseLine(variantId: widget.variantId, quantity: _quantity.text, lineTotal: _cost.text)],
          paid: _paid,
          paymentMethod: _method,
        );
      }
    } on OperationException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
      return;
    }
    await ref.read(refresherProvider).afterOperation();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.name, style: theme.textTheme.titleLarge),
            if (widget.stock != null) Text('Stock en el celular: ${widget.stock}'),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Llegó mercadería'),
                  icon: Icon(Icons.local_shipping),
                ),
                ButtonSegment(value: true, label: Text('Contar'), icon: Icon(Icons.fact_check)),
              ],
              selected: {_counting},
              onSelectionChanged: (s) => setState(() => _counting = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('stock_quantity'),
              controller: _quantity,
              keyboardType: _moneyKeyboard,
              inputFormatters: _moneyInput,
              decoration: InputDecoration(
                labelText: _counting ? '¿Cuántos hay ahora?' : '¿Cuántos llegaron?',
              ),
            ),
            if (!_counting) ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('purchase_cost'),
                controller: _cost,
                keyboardType: _moneyKeyboard,
                inputFormatters: _moneyInput,
                decoration: const InputDecoration(
                  labelText: '¿Cuánto pagaste por todo?',
                  prefixText: 'S/ ',
                  helperText: 'Con esto calculamos tu ganancia',
                ),
              ),
              SwitchListTile(
                key: const Key('purchase_paid'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Ya lo pagué'),
                subtitle: Text(
                  _paid ? 'Si fue en efectivo, sale de la caja' : 'Queda como deuda con el proveedor',
                ),
                value: _paid,
                onChanged: (v) => setState(() => _paid = v),
              ),
              if (_paid)
                _MethodPicker(
                  value: _method,
                  prefix: 'purchase_method',
                  onChanged: (m) => setState(() => _method = m),
                ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Si alguien vende mientras cuentas, no pasa nada: se respeta la hora del conteo.',
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  key: const Key('stock_error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('stock_save'),
              onPressed: _busy ? null : _save,
              child: Text(_counting ? 'Guardar conteo' : 'Sumar al stock'),
            ),
          ],
        ),
      ),
    );
  }
}
