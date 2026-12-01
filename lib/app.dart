import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/tema.dart';
import 'domain/entidades/ajustes.dart';
import 'presentation/inicio/inicio_page.dart';
import 'presentation/onboarding/onboarding_page.dart';
import 'presentation/providers.dart';

class StudySmartApp extends ConsumerWidget {
  const StudySmartApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ajustes = ref.watch(ajustesProvider);
    return MaterialApp(
      title: 'StudySmart',
      debugShowCheckedModeBanner: false,
      theme: temaStudySmart(Brightness.light),
      darkTheme: temaStudySmart(Brightness.dark),
      themeMode: switch (ajustes.tema) {
        ModoTema.sistema => ThemeMode.system,
        ModoTema.claro => ThemeMode.light,
        ModoTema.oscuro => ThemeMode.dark,
      },
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ajustes.onboardingVisto ? const InicioPage() : const OnboardingPage(),
    );
  }
}
