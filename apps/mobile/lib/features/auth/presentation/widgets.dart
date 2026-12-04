import 'package:material_ui/material_ui.dart';

/// Pantalla de un paso: título grande, una sola decisión, error visible y botón principal abajo.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.error,
    this.busy = false,
    this.primaryLabel,
    this.onPrimary,
    this.primaryKey,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String? error;
  final bool busy;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final Key? primaryKey;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // SingleChildScrollView construye todo el formulario (corto): TalkBack lo recorre completo.
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.headlineMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(subtitle!, style: theme.textTheme.bodyLarge),
              ],
              const SizedBox(height: 24),
              ...children,
              if (error != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: theme.colorScheme.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          error!,
                          key: const Key('error_text'),
                          style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (primaryLabel != null) ...[
                const SizedBox(height: 24),
                FilledButton(
                  key: primaryKey,
                  onPressed: busy ? null : onPrimary,
                  child: busy
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : Text(primaryLabel!),
                ),
              ],
              if (footer != null) ...[const SizedBox(height: 12), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
