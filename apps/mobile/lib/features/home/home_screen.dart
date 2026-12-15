import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../auth/application/session_controller.dart';
import '../auth/presentation/screens.dart';
import '../operations/application/operations_providers.dart';
import '../operations/presentation/operations_screens.dart';
import '../sell/application/sell_providers.dart';
import '../sell/presentation/products_screen.dart';
import '../sell/presentation/sell_screen.dart';

/// Inicio: Vender · Productos · Más. El estado de sincronización siempre visible, nunca bloqueante.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(state.businessName ?? 'MiNegocio'),
        actions: const [SyncBadge(), SizedBox(width: 8)],
      ),
      body: IndexedStack(index: _tab, children: const [SellScreen(), ProductsScreen(), MoreScreen()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(key: Key('nav_sell'), icon: Icon(Icons.point_of_sale), label: 'Vender'),
          NavigationDestination(key: Key('nav_products'), icon: Icon(Icons.inventory_2), label: 'Productos'),
          NavigationDestination(key: Key('nav_more'), icon: Icon(Icons.menu), label: 'Más'),
        ],
      ),
    );
  }
}

/// ✔ todo guardado · ↻ N pendientes · ⚠ requiere atención. Tocar sincroniza ahora.
class SyncBadge extends ConsumerWidget {
  const SyncBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(syncStatusProvider);
    final (icon, label) = s.rejected > 0
        ? (Icons.warning_amber, '${s.rejected} requiere atención')
        : s.pending > 0
        ? (Icons.cloud_upload, '${s.pending} por guardar')
        : (Icons.cloud_done, 'Todo guardado');
    return Semantics(
      button: true,
      label: '$label. Toca para sincronizar',
      child: TextButton.icon(
        key: const Key('sync_badge'),
        onPressed: s.running ? null : () => ref.read(syncStatusProvider.notifier).syncNow(force: true),
        icon: s.running
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(icon),
        label: Text(s.pending > 0 || s.rejected > 0 ? '${s.pending + s.rejected}' : ''),
      ),
    );
  }
}

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final today = ref.watch(todaySummaryProvider).value;
    final sync = ref.watch(syncStatusProvider);
    final manager = ref.watch(isManagerProvider);
    final theme = Theme.of(context);
    // Columna en un scroll (no ListView): todas las opciones existen aunque no quepan en pantalla.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vendiste hoy', style: theme.textTheme.titleMedium),
                  Text(
                    'S/ ${today == null ? '…' : formatMoney(today.total)}',
                    key: const Key('today_total'),
                    style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text('${today?.count ?? 0} ventas'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(sync.allSaved ? Icons.cloud_done : Icons.cloud_upload),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          sync.allSaved
                              ? 'Todo guardado en la nube'
                              : '${sync.pending} por guardar en la nube',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  for (final line in [
                    if (sync.rejected > 0) '${sync.rejected} requieren atención',
                    if (sync.lastError == 'network.unavailable')
                      'Sin internet: se enviará solo cuando vuelva',
                    if (sync.lastSyncAt != null)
                      'Última vez: ${TimeOfDay.fromDateTime(sync.lastSyncAt!).format(context)}',
                  ])
                    Padding(padding: const EdgeInsets.only(top: 4), child: Text(line)),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('sync_now'),
                    onPressed: sync.running
                        ? null
                        : () => ref.read(syncStatusProvider.notifier).syncNow(force: true),
                    child: const Text('Sincronizar ahora'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                for (final (key, icon, label, screen) in [
                  ('more_cash', Icons.point_of_sale, 'Caja: abrir y cerrar', const CashScreen()),
                  ('more_sales', Icons.receipt_long, 'Ventas de hoy (anular)', const TodaySalesScreen()),
                  ('more_debtors', Icons.menu_book, 'Te deben (fiado)', const DebtorsScreen()),
                  if (manager) ('more_expenses', Icons.payments_outlined, 'Gastos', const ExpensesScreen()),
                ])
                  ListTile(
                    key: Key(key),
                    leading: Icon(icon),
                    title: Text(label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Entraste como ${roleLabel(state.roleCode ?? '')}.', style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            key: const Key('sign_out'),
            onPressed: () => ref.read(sessionControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión en este celular'),
          ),
        ],
      ),
    );
  }
}
