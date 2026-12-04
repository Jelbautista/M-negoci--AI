import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/application/session_controller.dart';
import '../auth/presentation/screens.dart';

final unsyncedCountProvider = StreamProvider<int>((ref) => ref.watch(databaseProvider).watchUnsyncedCount());

/// Inicio provisional: confirma que el negocio está listo. Ventas, productos y caja llegan en la Fase 2.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final unsynced = ref.watch(unsyncedCountProvider).value ?? 0;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(state.businessName ?? 'MiNegocio'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Semantics(
              label: unsynced == 0 ? 'Todo guardado' : '$unsynced pendientes de guardar en la nube',
              child: Row(
                children: [
                  Icon(unsynced == 0 ? Icons.cloud_done : Icons.cloud_upload),
                  if (unsynced > 0) Text(' $unsynced'),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '¡Hola, ${state.userName ?? ''}!',
            key: const Key('home_greeting'),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Entraste como ${roleLabel(state.roleCode ?? '')}.', style: theme.textTheme.bodyLarge),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(state.error!, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.point_of_sale, size: 40),
                  const SizedBox(height: 12),
                  Text('Tu negocio está listo', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Muy pronto podrás registrar tus productos y tus ventas desde aquí, '
                    'con o sin internet.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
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
