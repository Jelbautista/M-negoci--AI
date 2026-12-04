import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'features/auth/application/session_controller.dart';
import 'features/auth/presentation/screens.dart';
import 'features/home/home_screen.dart';

class MiNegocioApp extends StatelessWidget {
  const MiNegocioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MiNegocio',
      theme: buildTheme(),
      debugShowCheckedModeBanner: false,
      home: const SessionGate(),
    );
  }
}

/// Muestra la pantalla que corresponde a la etapa de la sesión.
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = ref.watch(sessionControllerProvider.select((s) => s.stage));
    return switch (stage) {
      SessionStage.starting => const Scaffold(body: Center(child: CircularProgressIndicator())),
      SessionStage.enterPhone => const PhoneScreen(),
      SessionStage.enterCode => const CodeScreen(),
      SessionStage.enterName => const NameScreen(),
      SessionStage.chooseBusiness => const ChooseBusinessScreen(),
      SessionStage.createBusiness => const CreateBusinessScreen(),
      SessionStage.createPin => const PinScreen(create: true),
      SessionStage.locked => const PinScreen(create: false),
      SessionStage.ready => const HomeScreen(),
    };
  }
}
