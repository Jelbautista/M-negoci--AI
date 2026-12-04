import 'package:material_ui/material_ui.dart';

/// Tema accesible (RNF-11): objetivos táctiles grandes, texto legible y contraste alto.
ThemeData buildTheme() {
  const seed = Color(0xFF0B6E4F); // verde comercio, contraste AA sobre blanco
  final base = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed), useMaterial3: true);
  // El tamaño del texto sigue la configuración de accesibilidad del sistema (hasta 200 %).
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
  );
}
