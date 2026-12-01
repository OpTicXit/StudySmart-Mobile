import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ajustes/ajustes_page.dart';
import '../asignatura/asignatura_page.dart';
import '../materias/materias_page.dart';
import '../providers.dart';
import '../recomendaciones/recomendaciones_page.dart';

class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(pestanaProvider);
    return Scaffold(
      body: IndexedStack(
        index: i,
        children: const [AsignaturaPage(), MateriasPage(), RecomendacionesPage(), AjustesPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: ref.read(pestanaProvider.notifier).set,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Mi asignatura'),
          NavigationDestination(
              icon: Icon(Icons.format_list_numbered_outlined),
              selectedIcon: Icon(Icons.format_list_numbered),
              label: 'Mis materias'),
          NavigationDestination(
              icon: Icon(Icons.lightbulb_outline), selectedIcon: Icon(Icons.lightbulb), label: 'Consejos'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
        ],
      ),
    );
  }
}
