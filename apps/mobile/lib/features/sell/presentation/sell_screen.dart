import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/sales_repository.dart';
import '../../auth/application/session_controller.dart';
import '../application/sell_providers.dart';
import 'payment_sheet.dart';
import 'products_screen.dart';

/// Venta rápida (US-G-01): tocar producto (+1) -> "Cobrar" -> medio de pago. 3 toques en el caso simple.
class SellScreen extends ConsumerWidget {
  const SellScreen({super.key});

  Future<void> _charge(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<SaleResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const PaymentSheet(),
    );
    if (result == null || !context.mounted) return;
    final change = result.change > Decimal.zero ? ' · Vuelto S/ ${formatMoney(result.change)}' : '';
    final owed = result.owed > Decimal.zero ? ' · Fiado S/ ${formatMoney(result.owed)}' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('sale_done'),
        content: Text(
          '✔ Venta ${result.localNumber} registrada: S/ ${formatMoney(result.total)}$change$owed',
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(catalogProvider);
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final userName = ref.watch(sessionControllerProvider.select((s) => s.userName));
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '¡Hola, ${userName ?? ''}!',
                  key: const Key('home_greeting'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            key: const Key('product_search'),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar producto'),
            onChanged: (q) => ref.read(catalogProvider.notifier).search(q),
          ),
        ),
        Expanded(
          child: switch (products) {
            AsyncData(:final value) when value.isEmpty => _EmptyCatalog(
              canEdit: ref.watch(canEditCatalogProvider),
            ),
            AsyncData(:final value) => GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                // Las tarjetas crecen con el tamaño de letra del sistema (RNF-11).
                maxCrossAxisExtent: 180 * _scale(context),
                mainAxisExtent: 112 * _scale(context),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: value.length,
              itemBuilder: (_, i) => _ProductTile(product: value[i]),
            ),
            AsyncError(:final error) => Center(child: Text('No se pudo cargar: $error')),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
        if (cart.isNotEmpty)
          Material(
            elevation: 8,
            color: theme.colorScheme.surfaceContainerHigh,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 140),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final l in cart)
                            Row(
                              children: [
                                Expanded(child: Text('${_qty(l.quantity)} × ${l.description}')),
                                Text(formatMoney(l.amounts.total)),
                                IconButton(
                                  tooltip: 'Quitar uno',
                                  onPressed: () => ref.read(cartProvider.notifier).decrement(l.variantId),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      key: const Key('charge_button'),
                      onPressed: () => _charge(context, ref),
                      child: Text('COBRAR  S/ ${formatMoney(total)}'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  static double _scale(BuildContext context) => MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);

  static String _qty(Decimal q) => q.isInteger ? q.toBigInt().toString() : q.toString();
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product});

  final ProductView product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final stock = product.stock;
    return Material(
      color: product.isFavorite ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('product_${product.name}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => ref.read(cartProvider.notifier).add(product),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
              Text(
                'S/ ${formatMoney(product.price)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (stock != null)
                Text(
                  stock <= Decimal.zero ? 'Sin stock' : 'Quedan ${stock.toString()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: stock <= Decimal.zero ? scheme.error : null),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 56),
            const SizedBox(height: 12),
            Text(
              canEdit
                  ? 'Agrega tu primer producto para empezar a vender.'
                  : 'Pide al dueño que agregue los productos.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (canEdit) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('empty_add_product'),
                onPressed: () => showAddProductSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('Agregar producto'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
