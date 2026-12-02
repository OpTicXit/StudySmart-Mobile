import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../domain/calificacion/edicion_notas.dart';
import '../../domain/calificacion/esquema.dart';
import '../../domain/entidades/materia.dart';
import '../../domain/riesgo/recomendador.dart';
import '../comun/campo_nota.dart';
import '../comun/indicador_riesgo.dart';
import '../comun/textos.dart';
import '../guiado/consejo.dart';
import '../providers.dart';
import 'materia_form_page.dart';

Future<void> abrirFormularioMateria(BuildContext context, [Materia? m]) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MateriaFormPage(materia: m)));

class AsignaturaPage extends ConsumerWidget {
  const AsignaturaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materia = ref.watch(materiaActualProvider);
    if (materia == null) return const _SinMaterias();
    final esq = ref.watch(esquemaActivoProvider);
    final notas = materia.notas(esq.nombre);
    final pred = ref.watch(prediccionProvider(materia.id));
    return Scaffold(
      appBar: AppBar(
        title: _SelectorMateria(materia),
        actions: [
          IconButton(
            tooltip: 'Editar asignatura',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => abrirFormularioMateria(context, materia),
          ),
          IconButton(
            tooltip: 'Eliminar asignatura',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmarBorrado(context, ref, materia),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Agregar asignatura',
        onPressed: () => abrirFormularioMateria(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          const ConsejoGuiado('Escribe en cada corte las notas que ya tienes y deja vacío lo pendiente. '
              'Arriba verás cuánto necesitas para aprobar.'),
          Text('Escala: ${esq.nombre}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          _TarjetaResultado(esq: esq, notas: notas),
          const SizedBox(height: 12),
          _TarjetaPrediccion(esq: esq, pred: pred),
          const SizedBox(height: 12),
          _TarjetaNotas(materia: materia, esq: esq, notas: notas),
          const SizedBox(height: 12),
          _TarjetaHabitos(materia: materia),
        ],
      ),
    );
  }

  Future<void> _confirmarBorrado(BuildContext context, WidgetRef ref, Materia m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Eliminar asignatura?'),
        content: Text('Se borrarán las notas y hábitos de «${m.nombre}».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok == true) await ref.read(materiasProvider.notifier).borrar(m.id);
  }
}

class _SinMaterias extends StatelessWidget {
  const _SinMaterias();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi asignatura')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.school_outlined, size: 80, color: t.colorScheme.primary),
              const SizedBox(height: 16),
              Text('Agrega tu primera asignatura', style: t.textTheme.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Luego ingresa las notas que ya tienes y te diremos cuánto necesitas para aprobar.',
                  style: t.textTheme.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => abrirFormularioMateria(context),
                icon: const Icon(Icons.add),
                label: const Text('Agregar asignatura'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorMateria extends ConsumerWidget {
  const _SelectorMateria(this.materia);
  final Materia materia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materias = ref.watch(materiasProvider);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: materias.length < 2
          ? null
          : () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (c) => ListView(
                  shrinkWrap: true,
                  children: [
                    for (final m in materias)
                      ListTile(
                        title: Text(m.nombre),
                        trailing: m.id == materia.id ? const Icon(Icons.check) : null,
                        onTap: () {
                          ref.read(seleccionProvider.notifier).set(m.id);
                          Navigator.pop(c);
                        },
                      ),
                  ],
                ),
              ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(materia.nombre, overflow: TextOverflow.ellipsis)),
          if (materias.length > 1) const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.icono, required this.child});
  final String titulo;
  final IconData icono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icono, color: t.colorScheme.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.etiqueta, this.valor, [this.nota = '']);
  final String etiqueta, valor, nota;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta.toUpperCase(),
                style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant, letterSpacing: .5)),
            const SizedBox(height: 4),
            Text(valor,
                maxLines: 2,
                style: (valor.length > 10 ? t.textTheme.titleSmall : t.textTheme.headlineSmall)
                    ?.copyWith(fontWeight: FontWeight.w800)),
            if (nota.isNotEmpty) Text(nota, style: t.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _TarjetaResultado extends StatefulWidget {
  const _TarjetaResultado({required this.esq, required this.notas});
  final Esquema esq;
  final Notas notas;

  @override
  State<_TarjetaResultado> createState() => _TarjetaResultadoState();
}

class _TarjetaResultadoState extends State<_TarjetaResultado> {
  String? _corte; // null = toda la asignatura

  @override
  Widget build(BuildContext context) {
    final esq = widget.esq;
    if (_corte != null && !esq.cortes.containsKey(_corte)) _corte = null;
    final t = Theme.of(context);
    Resumen r;
    try {
      r = esq.resumen(widget.notas, corte: _corte);
    } on ErrorCalificacion catch (e) {
      return _Seccion(titulo: 'Cuánto necesito', icono: Icons.flag_outlined, child: Text(e.mensaje));
    }
    final alcance = _corte ?? 'La asignatura';
    final m = estadoMeta(esq, r, alcance);
    final (fondo, texto) = switch (m.tono) {
      Tono.ok => (const Color(0xFF067647), const Color(0xFF067647)),
      Tono.info => (t.colorScheme.primary, t.colorScheme.primary),
      Tono.aviso => (const Color(0xFFB54708), const Color(0xFFB54708)),
      Tono.mal => (const Color(0xFFB42318), const Color(0xFFB42318)),
    };
    final colorTexto = t.brightness == Brightness.dark ? Color.lerp(texto, Colors.white, .45)! : texto;
    return _Seccion(
      titulo: 'Cuánto necesito',
      icono: Icons.flag_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (esq.cortes.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final c in [null, ...esq.cortes.keys])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c ?? 'Toda la asignatura'),
                      selected: _corte == c,
                      onSelected: (_) => setState(() => _corte = c),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: fondo.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: fondo.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.etiqueta, style: t.textTheme.labelLarge?.copyWith(color: colorTexto)),
                Text(m.valor,
                    style: t.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, color: colorTexto)),
                Text(m.texto, style: t.textTheme.bodyMedium?.copyWith(color: colorTexto)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _Kpi('Promedio actual', fmtNota(esq, r.promedioActual), 'con lo calificado'),
            const SizedBox(width: 8),
            _Kpi('Calificado', pyPct(r.evaluado), _corte == null ? 'de la asignatura' : 'del corte'),
          ]),
          if (_corte == null && esq.cortes.length > 1) ...[
            const SizedBox(height: 12),
            Table(
              columnWidths: const {0: FlexColumnWidth(2.2)},
              children: [
                TableRow(
                  children: [
                    for (final h in ['Corte', 'Calificado', 'Promedio', 'Necesitas'])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(h, style: t.textTheme.labelSmall),
                      ),
                  ],
                ),
                for (final c in esq.cortes.keys)
                  () {
                    final rc = esq.resumen(widget.notas, corte: c);
                    return TableRow(children: [
                      for (final v in [
                        '$c (${pyPct(esq.cortes[c]!)})',
                        pyPct(rc.evaluado),
                        fmtNota(esq, rc.promedioActual),
                        textoNecesario(esq, rc.necesario).replaceFirst('Necesitas ', ''),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(v, style: t.textTheme.bodySmall),
                        ),
                    ]);
                  }(),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TarjetaPrediccion extends StatelessWidget {
  const _TarjetaPrediccion({required this.esq, required this.pred});
  final Esquema esq;
  final AsyncValue<Prediccion> pred;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return _Seccion(
      titulo: 'Predicción',
      icono: Icons.insights_outlined,
      child: switch (pred) {
        AsyncData(:final value) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: IndicadorRiesgo(prob: value.probRiesgo, nivel: value.nivel)),
              const SizedBox(height: 12),
              Row(children: [
                _Kpi(
                  'Nota final prevista',
                  fmtNota(esq, value.notaFinalPrevista),
                  'aprueba con ${pyG(esq.aprobatoria)}',
                ),
                const SizedBox(width: 8),
                _Kpi('Perfil de estudio',
                    value.perfil == 'sin datos de hábitos' ? 'Completa tus hábitos' : value.perfil),
              ]),
              if (value.cortesPrevistos.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Nota prevista · ${value.cortesPrevistos.entries.map((e) => '${e.key}: ${fmtNota(esq, e.value)}').join(' · ')}',
                  style: t.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Predicción con ${value.cortesConocidos} corte(s) con al menos la mitad calificada. '
                'Es orientativa: el modelo se entrenó con datos simulados.',
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        AsyncError(:final error) => Text('No se pudo calcular: $error'),
        _ => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      },
    );
  }
}

class _TarjetaNotas extends ConsumerWidget {
  const _TarjetaNotas({required this.materia, required this.esq, required this.notas});
  final Materia materia;
  final Esquema esq;
  final Notas notas;

  void _guardar(WidgetRef ref, Notas n) =>
      ref.read(materiasProvider.notifier).guardar(materia.conNotas(esq.nombre, n));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    double? nec;
    try {
      nec = esq.resumen(notas).necesario;
    } on ErrorCalificacion {
      nec = null;
    }
    final ayuda = (nec == null || nec <= esq.minimo || nec > esq.maximo)
        ? 'pendiente'
        : 'pendiente · necesitas ${fmtNota(esq, nec)}';
    return _Seccion(
      titulo: 'Mis notas',
      icono: Icons.edit_note,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Deja vacío lo que aún no te han calificado.', style: t.textTheme.bodySmall),
          for (final c in esq.cortes.keys)
            ExpansionTile(
              key: PageStorageKey('${materia.id}|${esq.nombre}|$c'),
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: c == esq.cortes.keys.first,
              title: Text(c, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Vale ${pyPct(esq.cortes[c]!)} de la asignatura'),
              childrenPadding: const EdgeInsets.only(bottom: 12),
              children: [_corte(context, ref, c, ayuda)],
            ),
        ],
      ),
    );
  }

  Widget _corte(BuildContext context, WidgetRef ref, String c, String ayuda) {
    final comps = esq.componentes?[c];
    final base = '${materia.id}|${esq.nombre}|$c';
    if (comps == null) {
      return CampoNota(
        key: ValueKey('$base|total'),
        esquema: esq,
        etiqueta: 'Nota del corte',
        valor: notas[c],
        ayuda: ayuda,
        alCambiar: (v) => _guardar(ref, fijarTotal(notas, c, v)),
      );
    }
    final total = modoTotal(esq, notas, c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Solo tengo la nota total'),
          value: total,
          onChanged: (v) => _guardar(ref, fijarModoTotal(esq, notas, c, v)),
        ),
        if (total)
          CampoNota(
            key: ValueKey('$base|total'),
            esquema: esq,
            etiqueta: 'Nota total',
            valor: notas[c],
            ayuda: ayuda,
            alCambiar: (v) => _guardar(ref, fijarTotal(notas, c, v)),
          )
        else
          for (final comp in comps.entries) ...[
            const Divider(height: 20),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(comp.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${pyPct(comp.value)} del corte', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              _Contador(
                valor: valoresComponente(notas, c, comp.key).length,
                alCambiar: (n) => _guardar(ref, fijarCantidad(notas, c, comp.key, n)),
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, v) in valoresComponente(notas, c, comp.key).indexed)
                  SizedBox(
                    width: 140,
                    child: CampoNota(
                      key: ValueKey('$base|${comp.key}|$i'),
                      esquema: esq,
                      etiqueta: 'Nota ${i + 1}',
                      valor: v,
                      alCambiar: (nv) => _guardar(ref, fijarNotaComponente(notas, c, comp.key, i, nv)),
                    ),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.valor, required this.alCambiar});
  final int valor;
  final ValueChanged<int> alCambiar;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Quitar una nota',
            onPressed: valor > 1 ? () => alCambiar(valor - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$valor', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            tooltip: 'Agregar una nota',
            onPressed: valor < 10 ? () => alCambiar(valor + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      );
}

class _DefHabito {
  const _DefHabito(this.clave, this.etiqueta, this.min, this.max, {this.decimales = false});
  final String clave, etiqueta;
  final double min, max;
  final bool decimales;
}

const _habitos = [
  _DefHabito('horas_estudio_semana', 'Horas de estudio por semana', 0, 60, decimales: true),
  _DefHabito('asistencia_pct', 'Asistencia (%)', 0, 100),
  _DefHabito('actividades_completadas_pct', 'Actividades entregadas (%)', 0, 100),
  _DefHabito('ejercicios_correctos_pct', 'Ejercicios correctos (%)', 0, 100),
  _DefHabito('horas_sueno', 'Horas de sueño', 0, 14, decimales: true),
];

class _TarjetaHabitos extends ConsumerWidget {
  const _TarjetaHabitos({required this.materia});
  final Materia materia;

  void _fijar(WidgetRef ref, String clave, num? v) {
    final h = Map<String, num>.from(materia.habitos);
    if (v == null) {
      h.remove(clave);
    } else {
      h[clave] = v;
    }
    ref.read(materiasProvider.notifier).guardar(materia.copyWith(habitos: h));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final comp = materia.habitos['comprension_tema']?.toInt();
    return _Seccion(
      titulo: 'Mis hábitos (opcional)',
      icono: Icons.self_improvement,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mejoran la predicción y las recomendaciones. Lo que dejes vacío se completa con el valor típico.',
              style: t.textTheme.bodySmall),
          const SizedBox(height: 12),
          for (final d in _habitos) ...[
            _CampoHabito(
              key: ValueKey('${materia.id}|${d.clave}'),
              def: d,
              valor: materia.habitos[d.clave],
              alCambiar: (v) => _fijar(ref, d.clave, v),
            ),
            const SizedBox(height: 12),
          ],
          Text('Comprensión del tema', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [for (var i = 1; i <= 5; i++) ButtonSegment(value: i, label: Text('$i'))],
            selected: {?comp},
            onSelectionChanged: (s) => _fijar(ref, 'comprension_tema', s.isEmpty ? null : s.first),
          ),
          const SizedBox(height: 4),
          Text('1 = muy baja · 5 = muy buena', style: t.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _CampoHabito extends StatefulWidget {
  const _CampoHabito({super.key, required this.def, required this.valor, required this.alCambiar});
  final _DefHabito def;
  final num? valor;
  final ValueChanged<num?> alCambiar;

  @override
  State<_CampoHabito> createState() => _CampoHabitoState();
}

class _CampoHabitoState extends State<_CampoHabito> {
  late final _c = TextEditingController(text: widget.valor == null ? '' : pyG(widget.valor!));
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.def;
    return TextField(
      controller: _c,
      keyboardType: TextInputType.numberWithOptions(decimal: d.decimales),
      decoration: InputDecoration(labelText: d.etiqueta, hintText: 'sin dato', errorText: _error),
      onChanged: (s) {
        final t = s.trim().replaceAll(',', '.');
        if (t.isEmpty) {
          setState(() => _error = null);
          widget.alCambiar(null);
          return;
        }
        final n = double.tryParse(t);
        if (n == null || n < d.min || n > d.max) {
          setState(() => _error = 'Entre ${pyG(d.min)} y ${pyG(d.max)}');
          return;
        }
        setState(() => _error = null);
        widget.alCambiar(d.decimales ? n : n.round());
      },
    );
  }
}
