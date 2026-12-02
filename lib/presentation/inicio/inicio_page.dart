import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/actualizaciones/novedades.dart';
import '../ajustes/ajustes_page.dart';
import '../asignatura/asignatura_page.dart';
import '../materias/materias_page.dart';
import '../novedades/novedades_page.dart';
import '../providers.dart';
import '../recomendaciones/recomendaciones_page.dart';
import '../resumen/resumen_page.dart';

class InicioPage extends ConsumerStatefulWidget {
  const InicioPage({super.key});

  @override
  ConsumerState<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends ConsumerState<InicioPage> {
  final _visitadas = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revisarNovedades());
  }

  /// Después de una actualización muestra la versión nueva y sus novedades.
  Future<void> _revisarNovedades() async {
    try {
      final (v, b) = await ref.read(versionProvider.future);
      final actual = '$v+$b';
      final nuevas = novedadesParaMostrar(
        await ref.read(novedadesProvider.future),
        // La 1.0.0 no guardaba la versión vista: si ya hay materias, viene de la 1.0.0.
        ultimaVista: ref.read(ajustesProvider).ultimaVersionVista ??
            (ref.read(materiasProvider).isNotEmpty ? '1.0.0' : null),
        actual: actual,
      );
      await ref.read(ajustesProvider.notifier).actualizar((a) => a.copyWith(ultimaVersionVista: actual));
      if (nuevas.isNotEmpty && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => NovedadesPage(solo: nuevas)),
        );
      }
    } catch (_) {
      // sin versión o sin novedades: no se muestra nada
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = ref.watch(pestanaProvider);
    _visitadas.add(i);
    return Scaffold(
      // Cada pestaña se construye la primera vez que se visita y luego se conserva.
      body: IndexedStack(
        index: i,
        children: [
          for (var k = 0; k < 5; k++)
            _visitadas.contains(k)
                ? switch (k) {
                    0 => const ResumenPage(),
                    1 => const AsignaturaPage(),
                    2 => const MateriasPage(),
                    3 => const RecomendacionesPage(),
                    _ => const AjustesPage(),
                  }
                : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: ref.read(pestanaProvider.notifier).set,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Asignatura'),
          NavigationDestination(
              icon: Icon(Icons.format_list_numbered_outlined),
              selectedIcon: Icon(Icons.format_list_numbered),
              label: 'Materias'),
          NavigationDestination(
              icon: Icon(Icons.lightbulb_outline), selectedIcon: Icon(Icons.lightbulb), label: 'Consejos'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
        ],
      ),
    );
  }
}
