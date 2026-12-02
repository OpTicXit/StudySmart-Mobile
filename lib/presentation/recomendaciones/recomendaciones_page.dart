import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../comun/indicador_riesgo.dart';
import '../guiado/consejo.dart';
import '../providers.dart';

/// Recomendaciones de cada materia (misma lógica que recomendar.py), por prioridad.
class RecomendacionesPage extends ConsumerWidget {
  const RecomendacionesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(materiasPorRiesgoProvider);
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Recomendaciones')),
      body: lista.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('Agrega una materia para recibir recomendaciones.',
                    textAlign: TextAlign.center, style: t.textTheme.bodyLarge),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ConsejoGuiado('Estos consejos salen de tus notas y hábitos. Mientras más datos llenes en "Mi asignatura", más precisos son.'),
                for (final (m, p) in lista)
                  if (p != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                child: Text(m.nombre,
                                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              ),
                              ChipNivel(p.nivel),
                            ]),
                            const SizedBox(height: 4),
                            Text('Perfil: ${p.perfil}', style: t.textTheme.bodySmall),
                            const SizedBox(height: 8),
                            for (final (i, r) in p.recomendaciones.indexed)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: t.colorScheme.secondaryContainer,
                                    child: Text('${i + 1}',
                                        style: t.textTheme.labelSmall
                                            ?.copyWith(color: t.colorScheme.onSecondaryContainer)),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(r, style: t.textTheme.bodyMedium)),
                                ]),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                Text(
                  'Las recomendaciones comparan tus hábitos con los de estudiantes típicos y priorizan lo que más pesa en el modelo. Son orientativas.',
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
    );
  }
}
