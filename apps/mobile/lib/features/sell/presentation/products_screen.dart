import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../operations/presentation/operations_screens.dart';
import '../application/sell_providers.dart';

Future<void> showAddProductSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const AddProductSheet(),
);

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(catalogProvider).value ?? const [];
    final canEdit = ref.watch(canEditCatalogProvider);
    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              key: const Key('add_product'),
              onPressed: () => showAddProductSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Agregar producto'),
            )
          : null,
      body: products.isEmpty
          ? const Center(child: Text('Todavía no hay productos.'))
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: products.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = products[i];
                return ListTile(
                  key: Key('stock_${p.name}'),
                  onTap: canEdit && p.tracksStock
                      ? () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) =>
                              StockActionsSheet(variantId: p.variantId, name: p.name, stock: p.stock),
                        )
                      : null,
                  leading: Icon(p.isFavorite ? Icons.star : Icons.inventory_2_outlined),
                  title: Text(p.name),
                  subtitle: Text(
                    'S/ ${formatMoney(p.price)} · ${p.stock == null ? 'sin control de stock' : 'stock: ${p.stock}'}',
                    style: TextStyle(color: p.lowStock ? Theme.of(context).colorScheme.error : null),
                  ),
                  trailing: Tooltip(
                    message: p.confirmed ? 'Guardado en la nube' : 'Pendiente de guardar en la nube',
                    child: Icon(p.confirmed ? Icons.cloud_done : Icons.cloud_upload, size: 20),
                  ),
                );
              },
            ),
    );
  }
}

/// Alta rápida de producto (US-D-01): nombre y precio; stock opcional.
class AddProductSheet extends ConsumerStatefulWidget {
  const AddProductSheet({super.key});

  @override
  ConsumerState<AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends ConsumerState<AddProductSheet> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  bool _favorite = true;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final error = await ref
        .read(catalogProvider.notifier)
        .create(name: _name.text, price: _price.text, stock: _stock.text, favorite: _favorite);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nuevo producto', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              key: const Key('new_product_name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Gaseosa 500 ml'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('new_product_price'),
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: money,
              decoration: const InputDecoration(labelText: 'Precio de venta', prefixText: 'S/ '),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('new_product_stock'),
              controller: _stock,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: money,
              decoration: const InputDecoration(
                labelText: '¿Cuántos tienes ahora? (opcional)',
                helperText: 'Así te avisamos cuando se esté acabando',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar primero al vender (favorito)'),
              value: _favorite,
              onChanged: (v) => setState(() => _favorite = v),
            ),
            if (_error != null)
              Text(
                _error!,
                key: const Key('new_product_error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('new_product_save'),
              onPressed: _busy ? null : _save,
              child: const Text('Guardar producto'),
            ),
          ],
        ),
      ),
    );
  }
}
