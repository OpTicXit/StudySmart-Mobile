import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../domain/riesgo/recomendador.dart';
import '../asignatura/asignatura_page.dart';
import '../comun/indicador_riesgo.dart';
import '../comun/textos.dart';
import '../guiado/consejo.dart';
import '../providers.dart';

/// Mis materias: ordenadas de mayor a menor riesgo para decidir a cuál dedicarle tiempo.
class MateriasPage extends ConsumerWidget {
  const MateriasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(materiasPorRiesgoProvider);
    final esq = ref.watch(esquemaActivoProvider);
    final t = Theme.of(context);
    final altas = lista.where((x) => x.$2?.nivel == NivelRiesgo.alto).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Mis materias')),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Agregar asignatura',
        onPressed: () => abrirFormularioMateria(context),
        child: const Icon(Icons.add),
      ),
      body: lista.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('Aún no tienes materias. Agrega una con el botón +.',
                    textAlign: TextAlign.center, style: t.textTheme.bodyLarge),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                const ConsejoGuiado('La barra de color es el riesgo de perder cada materia. Toca una para abrirla y escribir sus notas.'),
                Text('Ordenadas de mayor a menor riesgo: dedica primero tu tiempo a las de arriba.',
                    style: t.textTheme.bodyMedium),
                const SizedBox(height: 12),
                Row(children: [
                  _Resumen('Materias', '${lista.length}'),
                  const SizedBox(width: 8),
                  _Resumen('En riesgo alto', '$altas'),
                ]),
                const SizedBox(height: 12),
                for (final (i, (m, p)) in lista.indexed) ...[
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        ref.read(seleccionProvider.notifier).set(m.id);
                        ref.read(pestanaProvider.notifier).set(1);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: t.colorScheme.primaryContainer,
                                child: Text('${i + 1}', style: t.textTheme.labelMedium),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(m.nombre,
                                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              ),
                              if (p != null) ChipNivel(p.nivel),
                            ]),
                            if (p != null) ...[
                              const SizedBox(height: 12),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: p.probRiesgo),
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (_, v, _) => ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: v,
                                    minHeight: 10,
                                    color: colorRiesgo(p.nivel, t.brightness),
                                    backgroundColor: t.colorScheme.surfaceContainerHighest,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Riesgo ${pyPct(p.probRiesgo)} · Promedio ${fmtNota(esq, p.promedioActual)} · '
                                'Prevista ${fmtNota(esq, p.notaFinalPrevista)}',
                                style: t.textTheme.bodySmall,
                              ),
                              Text(textoNecesario(esq, p.necesarioParaAprobar) +
                                  (p.necesarioParaAprobar != null &&
                                          p.necesarioParaAprobar! > esq.minimo &&
                                          p.necesarioParaAprobar! <= esq.maximo
                                      ? ' en lo pendiente'
                                      : ''),
                                  style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen(this.etiqueta, this.valor);
  final String etiqueta, valor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(etiqueta, style: t.textTheme.labelMedium?.copyWith(color: t.colorScheme.onSecondaryContainer)),
          Text(valor,
              style: t.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800, color: t.colorScheme.onSecondaryContainer)),
        ]),
      ),
    );
  }
}
