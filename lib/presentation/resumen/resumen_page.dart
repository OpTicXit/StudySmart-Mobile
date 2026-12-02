import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../domain/calificacion/esquema.dart';
import '../../domain/entidades/materia.dart';
import '../../domain/riesgo/recomendador.dart';
import '../asignatura/asignatura_page.dart';
import '../comun/indicador_riesgo.dart';
import '../comun/logo.dart';
import '../comun/textos.dart';
import '../guiado/asistente_page.dart';
import '../guiado/consejo.dart';
import '../novedades/novedades_page.dart';
import '../providers.dart';
import '../soporte/soporte_page.dart';

/// Inicio: el resumen del semestre de un vistazo y atajos a lo más usado.
class ResumenPage extends ConsumerWidget {
  const ResumenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final lista = ref.watch(materiasPorRiesgoProvider);
    final esq = ref.watch(esquemaActivoProvider);
    final guiado = ref.watch(ajustesProvider.select((a) => a.modoGuiado));
    final hayVersion = ref.watch(actualizacionProvider.select((a) => a.value?.disponible ?? false));
    final altas = lista.where((x) => x.$2?.nivel == NivelRiesgo.alto).length;
    final aprobando = lista.where((x) => x.$2 != null && x.$2!.notaFinalPrevista >= esq.aprobatoria).length;
    final (prioridad, pPrioridad) = lista.isEmpty ? (null, null) : lista.first;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(children: [
              const LogoStudySmart(tamano: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('StudySmart', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text('Escala ${esq.nombre}', style: t.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              IconButton(
                tooltip: 'Soporte',
                icon: const Icon(Icons.support_agent),
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SoportePage())),
              ),
            ]),
            const SizedBox(height: 16),
            if (hayVersion) ...[
              Card(
                color: t.colorScheme.secondaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.system_update),
                  title: const Text('Hay una versión nueva'),
                  subtitle: const Text('Toca para ver y actualizar'),
                  onTap: () => buscarActualizaciones(context, ref),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const ConsejoGuiado('Este es tu resumen. Arriba ves cuántas materias llevas y cuáles necesitan más atención. '
                'Toca cualquier materia para abrirla.'),
            if (guiado) ...[
              _TarjetaAsistente(),
              const SizedBox(height: 12),
            ],
            if (lista.isEmpty)
              _Vacio()
            else ...[
              Row(children: [
                _Kpi('Materias', '${lista.length}', Icons.menu_book_outlined, t.colorScheme.primary),
                const SizedBox(width: 8),
                _Kpi('Riesgo alto', '$altas', Icons.warning_amber_rounded, colorRiesgo(NivelRiesgo.alto, t.brightness)),
                const SizedBox(width: 8),
                _Kpi('Aprobando', '$aprobando', Icons.check_circle_outline, colorRiesgo(NivelRiesgo.bajo, t.brightness)),
              ]),
              const SizedBox(height: 16),
              if (prioridad != null && pPrioridad != null) _Prioridad(prioridad, pPrioridad, esq),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text('Tus materias', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                TextButton(onPressed: () => ref.read(pestanaProvider.notifier).set(2), child: const Text('Ver todas')),
              ]),
              for (final (m, p) in lista.take(3)) _FilaMateria(m, p, esq),
            ],
            const SizedBox(height: 16),
            Text('Accesos rápidos', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Agregar materia'),
                onPressed: () => abrirFormularioMateria(context),
              ),
              ActionChip(
                avatar: const Icon(Icons.lightbulb_outline, size: 18),
                label: const Text('Consejos'),
                onPressed: () => ref.read(pestanaProvider.notifier).set(3),
              ),
              ActionChip(
                avatar: const Icon(Icons.assistant_outlined, size: 18),
                label: const Text('Asistente'),
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AsistentePage())),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _TarjetaAsistente extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AsistentePage())),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Icon(Icons.assistant, size: 36, color: t.colorScheme.onPrimaryContainer),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('¿No sabes por dónde empezar?',
                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: t.colorScheme.onPrimaryContainer)),
                Text('Abre el asistente y te guiamos paso a paso.',
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onPrimaryContainer)),
              ]),
            ),
            Icon(Icons.chevron_right, color: t.colorScheme.onPrimaryContainer),
          ]),
        ),
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Icon(Icons.school_outlined, size: 56, color: t.colorScheme.primary),
          const SizedBox(height: 12),
          Text('Empieza agregando tu primera materia', textAlign: TextAlign.center, style: t.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text('Con tus notas calculamos cuánto necesitas para aprobar y qué tan en riesgo estás.',
              textAlign: TextAlign.center, style: t.textTheme.bodyMedium),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => abrirFormularioMateria(context),
            icon: const Icon(Icons.add),
            label: const Text('Agregar materia'),
          ),
        ]),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.etiqueta, this.valor, this.icono, this.color);
  final String etiqueta, valor;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(height: 6),
          Text(valor, style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text(etiqueta, style: t.textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

void _abrir(WidgetRef ref, Materia m) {
  ref.read(seleccionProvider.notifier).set(m.id);
  ref.read(pestanaProvider.notifier).set(1);
}

/// La materia que más atención necesita, con la nota que hace falta.
class _Prioridad extends ConsumerWidget {
  const _Prioridad(this.m, this.p, this.esq);
  final Materia m;
  final Prediccion p;
  final Esquema esq;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final color = colorRiesgo(p.nivel, t.brightness);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrir(ref, m),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.flag, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text('Prioridad de hoy', style: t.textTheme.labelLarge?.copyWith(color: color))),
              ChipNivel(p.nivel),
            ]),
            const SizedBox(height: 8),
            Text(m.nombre, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: p.probRiesgo,
                minHeight: 10,
                color: color,
                backgroundColor: t.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 8),
            Text('Riesgo ${pyPct(p.probRiesgo)} · Prevista ${fmtNota(esq, p.notaFinalPrevista)}', style: t.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(textoNecesario(esq, p.necesarioParaAprobar),
                style: t.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

class _FilaMateria extends ConsumerWidget {
  const _FilaMateria(this.m, this.p, this.esq);
  final Materia m;
  final Prediccion? p;
  final Esquema esq;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final p = this.p;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _abrir(ref, m),
        leading: CircleAvatar(
          backgroundColor: p == null ? t.colorScheme.surfaceContainerHighest : colorRiesgo(p.nivel, t.brightness).withValues(alpha: 0.18),
          child: Icon(Icons.menu_book, color: p == null ? null : colorRiesgo(p.nivel, t.brightness)),
        ),
        title: Text(m.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(p == null ? 'Calculando…' : 'Riesgo ${pyPct(p.probRiesgo)} · Promedio ${fmtNota(esq, p.promedioActual)}'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
