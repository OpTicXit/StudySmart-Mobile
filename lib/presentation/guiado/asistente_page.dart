import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../asignatura/asignatura_page.dart';
import '../providers.dart';
import '../soporte/soporte_page.dart';

/// Un paso de una guía: qué hacer y a dónde lleva.
class PasoGuia {
  const PasoGuia(this.titulo, this.explicacion, this.boton, this.accion);
  final String titulo;
  final String explicacion;
  final String boton;

  /// Lleva al usuario al lugar del paso.
  final void Function(BuildContext, WidgetRef) accion;
}

class Guia {
  const Guia(this.icono, this.titulo, this.subtitulo, this.pasos);
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final List<PasoGuia> pasos;
}

void _pestana(BuildContext c, WidgetRef ref, int i) {
  Navigator.of(c).popUntil((r) => r.isFirst);
  ref.read(pestanaProvider.notifier).set(i);
}

final guias = [
  Guia(Icons.calculate, 'Saber cuánto necesito', 'Quiero saber qué nota sacar para aprobar', [
    PasoGuia('Agrega tu materia', 'Elige tu semestre y la materia del plan, o escribe el nombre si no está.', 'Agregar materia',
        (c, ref) => abrirFormularioMateria(c)),
    PasoGuia('Escribe las notas que ya tienes', 'En "Mi asignatura", abre cada corte y escribe tus notas. Deja vacío lo que todavía no te califican.',
        'Ir a Mi asignatura', (c, ref) => _pestana(c, ref, 1)),
    PasoGuia('Mira cuánto necesitas', 'Arriba aparece la nota que necesitas en cada evaluación pendiente para aprobar. Toca un corte para verlo por separado.',
        'Ver el resultado', (c, ref) => _pestana(c, ref, 1)),
  ]),
  Guia(Icons.insights, 'Saber si voy a perder una materia', 'Quiero ver mi riesgo', [
    PasoGuia('Llena tus hábitos', 'En "Mi asignatura", abajo, escribe tus horas de estudio, asistencia y ejercicios. Así la predicción es más precisa.',
        'Ir a Mi asignatura', (c, ref) => _pestana(c, ref, 1)),
    PasoGuia('Revisa el indicador de riesgo', 'El semicírculo muestra la probabilidad de perder la materia y la nota final prevista. Es una estimación para priorizar.',
        'Ver mi riesgo', (c, ref) => _pestana(c, ref, 1)),
  ]),
  Guia(Icons.format_list_numbered, 'Organizar mis materias', 'Tengo varias materias y no sé por dónde empezar', [
    PasoGuia('Mira tus materias por prioridad', 'En "Mis materias" quedan ordenadas de mayor a menor riesgo: dedica primero tu tiempo a las de arriba.',
        'Ver Mis materias', (c, ref) => _pestana(c, ref, 2)),
    PasoGuia('Sigue los consejos', 'En "Consejos" hay recomendaciones concretas para cada materia según tus hábitos.', 'Ver consejos',
        (c, ref) => _pestana(c, ref, 3)),
  ]),
  Guia(Icons.support_agent, 'Necesito ayuda', 'Quiero hablar con alguien', [
    PasoGuia('Soporte por WhatsApp', 'Te atendemos personalmente. El mensaje sale con la versión de StudySmart y tu escala.', 'Abrir soporte',
        (c, ref) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const SoportePage()))),
  ]),
];

class AsistentePage extends StatelessWidget {
  const AsistentePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Asistente')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('¿Qué quieres hacer hoy?', style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Elige una opción y te llevamos paso a paso.', style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          for (final g in guias) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GuiaPage(g))),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: t.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(16)),
                      child: Icon(g.icono, size: 30, color: t.colorScheme.onSecondaryContainer),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(g.titulo, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        Text(g.subtitulo, style: t.textTheme.bodySmall),
                      ]),
                    ),
                    const Icon(Icons.chevron_right),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class GuiaPage extends ConsumerStatefulWidget {
  const GuiaPage(this.guia, {super.key});
  final Guia guia;

  @override
  ConsumerState<GuiaPage> createState() => _GuiaPageState();
}

class _GuiaPageState extends ConsumerState<GuiaPage> {
  int _paso = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final pasos = widget.guia.pasos;
    final p = pasos[_paso];
    final ultimo = _paso == pasos.length - 1;
    return Scaffold(
      appBar: AppBar(title: Text(widget.guia.titulo)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            for (var i = 0; i < pasos.length; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i <= _paso ? t.colorScheme.secondary : t.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Paso ${_paso + 1} de ${pasos.length}', style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.primary)),
                const SizedBox(height: 24),
                Text(p.titulo, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(p.explicacion, style: t.textTheme.bodyLarge),
                const SizedBox(height: 28),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () => p.accion(context, ref),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(p.boton),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            if (_paso > 0) ...[
              Expanded(child: OutlinedButton(onPressed: () => setState(() => _paso--), child: const Text('Anterior'))),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton.tonal(
                onPressed: ultimo ? () => Navigator.pop(context) : () => setState(() => _paso++),
                child: Text(ultimo ? 'Terminar' : 'Siguiente paso'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
