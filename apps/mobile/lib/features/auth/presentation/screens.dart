import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/session_controller.dart';
import 'widgets.dart';

SessionController _controller(WidgetRef ref) => ref.read(sessionControllerProvider.notifier);

/// Bienvenida + número de celular.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    return StepScaffold(
      title: 'Dime qué vendes y te ayudo a organizarlo',
      subtitle: 'Ventas, mercadería y plata claras, aunque no tengas internet.',
      error: state.error,
      busy: state.busy,
      primaryLabel: 'Recibir código',
      primaryKey: const Key('phone_submit'),
      onPrimary: () => _controller(ref).submitPhone(_phone.text),
      children: [
        TextField(
          key: const Key('phone_field'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          style: Theme.of(context).textTheme.headlineSmall,
          decoration: const InputDecoration(
            labelText: 'Tu número de celular',
            prefixText: '+51 ',
            hintText: '987 654 321',
          ),
          onSubmitted: (v) => _controller(ref).submitPhone(v),
        ),
        const SizedBox(height: 8),
        const Text('Te enviaremos un código por WhatsApp. No necesitas contraseña.'),
      ],
    );
  }
}

class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key});

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    return StepScaffold(
      title: 'Escribe el código',
      subtitle: 'Lo enviamos a ${state.phone ?? 'tu celular'}.',
      error: state.error,
      busy: state.busy,
      primaryLabel: 'Entrar',
      primaryKey: const Key('code_submit'),
      onPrimary: () => _controller(ref).submitCode(_code.text),
      footer: TextButton(
        onPressed: state.busy ? null : () => _controller(ref).backToPhone(),
        child: const Text('Cambiar número o pedir otro código'),
      ),
      children: [
        TextField(
          key: const Key('code_field'),
          controller: _code,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 8),
          decoration: const InputDecoration(labelText: 'Código de 6 números'),
          onSubmitted: (v) => _controller(ref).submitCode(v),
        ),
      ],
    );
  }
}

class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    return StepScaffold(
      title: '¿Cómo te llamas?',
      error: state.error,
      busy: state.busy,
      primaryLabel: 'Continuar',
      primaryKey: const Key('name_submit'),
      onPrimary: () => _controller(ref).submitName(_name.text),
      children: [
        TextField(
          key: const Key('name_field'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(labelText: 'Tu nombre'),
          onSubmitted: (v) => _controller(ref).submitName(v),
        ),
      ],
    );
  }
}

class ChooseBusinessScreen extends ConsumerWidget {
  const ChooseBusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    return StepScaffold(
      title: '¿Con qué negocio vas a trabajar?',
      error: state.error,
      busy: state.busy,
      children: [
        for (final m in state.memberships)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OutlinedButton.icon(
              key: Key('business_${m.businessId}'),
              onPressed: state.busy ? null : () => _controller(ref).chooseBusiness(m.businessId),
              icon: const Icon(Icons.storefront),
              label: Text('${m.businessName} · ${roleLabel(m.roleCode)}'),
            ),
          ),
      ],
    );
  }
}

/// Rubros del onboarding (FIRST_SALE_FLOW §3.1). El código coincide con `businesses.business_type`.
const businessTypes = <(String, String, IconData)>[
  ('bodega', 'Bodega', Icons.storefront),
  ('ferreteria', 'Ferretería', Icons.hardware),
  ('panaderia', 'Panadería', Icons.bakery_dining),
  ('comida', 'Menú / comida', Icons.restaurant),
  ('ropa_bazar', 'Ropa / bazar', Icons.checkroom),
  ('otro', 'Otro', Icons.auto_awesome),
];

class CreateBusinessScreen extends ConsumerStatefulWidget {
  const CreateBusinessScreen({super.key});

  @override
  ConsumerState<CreateBusinessScreen> createState() => _CreateBusinessScreenState();
}

class _CreateBusinessScreenState extends ConsumerState<CreateBusinessScreen> {
  final _name = TextEditingController();
  String _type = 'bodega';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    return StepScaffold(
      title: '¿Qué vendes?',
      subtitle: 'Con esto preparamos la app para tu negocio.',
      error: state.error,
      busy: state.busy,
      primaryLabel: 'Crear mi negocio',
      primaryKey: const Key('business_submit'),
      onPrimary: () => _controller(ref).createBusiness(name: _name.text, businessType: _type),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            for (final (code, label, icon) in businessTypes)
              _TypeTile(
                key: Key('type_$code'),
                label: label,
                icon: icon,
                selected: _type == code,
                onTap: () => setState(() => _type = code),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('business_name_field'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombre de tu negocio', hintText: 'Bodega Rosita'),
        ),
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 3),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crear PIN (con confirmación) o desbloquear con PIN.
class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, required this.create});

  final bool create;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Widget _pinField(Key key, TextEditingController c, String label) => TextField(
    key: key,
    controller: c,
    obscureText: true,
    keyboardType: TextInputType.number,
    maxLength: 6,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 12),
    decoration: InputDecoration(labelText: label),
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionControllerProvider);
    final c = _controller(ref);
    if (widget.create) {
      return StepScaffold(
        title: 'Crea tu PIN',
        subtitle: 'Con este PIN abres la app y autorizas anulaciones. Funciona sin internet.',
        error: state.error,
        busy: state.busy,
        primaryLabel: 'Guardar PIN',
        primaryKey: const Key('pin_submit'),
        onPrimary: () => c.createPin(_pin.text, _confirm.text),
        children: [
          _pinField(const Key('pin_field'), _pin, 'PIN de 4 a 6 números'),
          const SizedBox(height: 12),
          _pinField(const Key('pin_confirm_field'), _confirm, 'Repite tu PIN'),
        ],
      );
    }
    return StepScaffold(
      title: state.businessName ?? 'MiNegocio',
      subtitle: 'Escribe tu PIN para entrar.',
      error: state.error,
      primaryLabel: 'Entrar',
      primaryKey: const Key('unlock_submit'),
      onPrimary: () {
        c.unlock(_pin.text);
        _pin.clear();
      },
      footer: TextButton(onPressed: () => c.signOut(), child: const Text('No soy yo / cerrar sesión')),
      children: [_pinField(const Key('unlock_field'), _pin, 'PIN')],
    );
  }
}

String roleLabel(String code) => switch (code) {
  'owner' => 'Dueño',
  'admin' => 'Administrador',
  'cashier' => 'Vendedor',
  'accountant' => 'Contador',
  _ => code,
};
