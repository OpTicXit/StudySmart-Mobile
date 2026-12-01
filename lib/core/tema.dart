import 'package:material_ui/material_ui.dart';

import '../domain/riesgo/recomendador.dart';

/// Identidad visual de StudySmart.
const azulStudySmart = Color(0xFF1F2A5C);
const amarilloStudySmart = Color(0xFFF5B700);

ThemeData temaStudySmart(Brightness brillo) {
  final oscuro = brillo == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: azulStudySmart, brightness: brillo);
  final esquema = base.copyWith(
    primary: oscuro ? const Color(0xFFB8C4FF) : azulStudySmart,
    onPrimary: oscuro ? const Color(0xFF0E1640) : Colors.white,
    primaryContainer: oscuro ? const Color(0xFF2E3A73) : const Color(0xFFDDE1FF),
    secondary: amarilloStudySmart,
    onSecondary: const Color(0xFF2B2000),
    secondaryContainer: oscuro ? const Color(0xFF5A4300) : const Color(0xFFFFE08A),
    onSecondaryContainer: oscuro ? const Color(0xFFFFE08A) : const Color(0xFF2B2000),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    brightness: brillo,
    cardTheme: CardThemeData(
      elevation: 0,
      color: esquema.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: esquema.outlineVariant.withValues(alpha: 0.6)),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: esquema.surface,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: esquema.onSurface),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      isDense: true,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: amarilloStudySmart,
      foregroundColor: Color(0xFF2B2000),
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: esquema.secondaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
  );
}

/// Colores del indicador de riesgo (con contraste en claro y oscuro).
Color colorRiesgo(NivelRiesgo n, Brightness b) {
  final oscuro = b == Brightness.dark;
  return switch (n) {
    NivelRiesgo.bajo => oscuro ? const Color(0xFF6DD58C) : const Color(0xFF067647),
    NivelRiesgo.medio => oscuro ? const Color(0xFFFFB95C) : const Color(0xFFB54708),
    NivelRiesgo.alto => oscuro ? const Color(0xFFFF8A80) : const Color(0xFFB42318),
  };
}

String textoNivel(NivelRiesgo n) => switch (n) {
      NivelRiesgo.bajo => 'Bajo',
      NivelRiesgo.medio => 'Medio',
      NivelRiesgo.alto => 'Alto',
    };
