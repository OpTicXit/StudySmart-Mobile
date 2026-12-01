import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/plan_estudios.dart';
import '../../domain/entidades/materia.dart';
import '../providers.dart';

/// Agregar o editar una materia: del plan de estudios o personalizada.
class MateriaFormPage extends ConsumerStatefulWidget {
  const MateriaFormPage({super.key, this.materia});
  final Materia? materia;

  @override
  ConsumerState<MateriaFormPage> createState() => _MateriaFormPageState();
}

class _MateriaFormPageState extends ConsumerState<MateriaFormPage> {
  static final _semestres = {for (final a in planEstudios) a.semestre}.toList()..sort();
  late bool _otra;
  late int _semestre;
  String? _asignatura;
  late final TextEditingController _nombre;
  late double _dificultad;

  @override
  void initState() {
    super.initState();
    final m = widget.materia;
    final enPlan = m != null && planEstudios.any((a) => a.nombre == m.nombre);
    _otra = m != null && !enPlan;
    _semestre = m?.semestre ?? _semestres.first;
    _asignatura = enPlan ? m.nombre : null;
    _nombre = TextEditingController(text: _otra ? m!.nombre : '');
    _dificultad = (m?.dificultad ?? 3).toDouble();
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  bool get _valido => _otra ? _nombre.text.trim().isNotEmpty : _asignatura != null;

  Future<void> _guardar() async {
    final previa = widget.materia;
    Materia m;
    if (_otra) {
      final datos = (
        nombre: _nombre.text.trim(),
        semestre: _semestre,
        dificultad: _dificultad.round(),
      );
      m = previa == null
          ? Materia(
              id: _nuevoId(),
              nombre: datos.nombre,
              semestre: datos.semestre,
              dificultad: datos.dificultad,
              creada: DateTime.now(),
            )
          : previa.copyWith(
              nombre: datos.nombre,
              semestre: datos.semestre,
              dificultad: datos.dificultad,
              borrarAsignaturaModelo: true,
            );
    } else {
      final a = planEstudios.firstWhere((x) => x.nombre == _asignatura);
      m = previa == null
          ? Materia(
              id: _nuevoId(),
              nombre: a.nombre,
              semestre: a.semestre,
              dificultad: a.dificultad,
              asignaturaModelo: a.equivalente,
              creada: DateTime.now(),
            )
          : previa.copyWith(
              nombre: a.nombre,
              semestre: a.semestre,
              dificultad: a.dificultad,
              asignaturaModelo: a.equivalente,
              borrarAsignaturaModelo: a.equivalente == null,
            );
    }
    await ref.read(materiasProvider.notifier).guardar(m);
    ref.read(seleccionProvider.notifier).set(m.id);
    if (mounted) Navigator.of(context).pop(m);
  }

  static String _nuevoId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0x7fffffff).toRadixString(16)}';

  @override
  Widget build(BuildContext context) {
    final delSemestre = planEstudios.where((a) => a.semestre == _semestre).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.materia == null ? 'Agregar asignatura' : 'Editar asignatura')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Del plan'), icon: Icon(Icons.menu_book)),
              ButtonSegment(value: true, label: Text('Otra'), icon: Icon(Icons.edit)),
            ],
            selected: {_otra},
            onSelectionChanged: (s) => setState(() => _otra = s.first),
          ),
          const SizedBox(height: 20),
          if (!_otra) ...[
            DropdownButtonFormField<int>(
              initialValue: _semestres.contains(_semestre) ? _semestre : _semestres.first,
              decoration: const InputDecoration(labelText: 'Semestre'),
              items: [for (final s in _semestres) DropdownMenuItem(value: s, child: Text('$s.º semestre'))],
              onChanged: (v) => setState(() {
                _semestre = v!;
                _asignatura = null;
              }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: ValueKey('asig$_semestre'),
              initialValue: _asignatura,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Asignatura'),
              items: [
                for (final a in delSemestre) DropdownMenuItem(value: a.nombre, child: Text(a.nombre)),
              ],
              onChanged: (v) => setState(() => _asignatura = v),
            ),
            const SizedBox(height: 12),
            Text(
              'El plan de estudios es el de la versión de escritorio. Si tu materia no está, usa «Otra».',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else ...[
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre de la asignatura'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _semestre.clamp(1, 12),
              decoration: const InputDecoration(labelText: 'Semestre'),
              items: [for (var s = 1; s <= 12; s++) DropdownMenuItem(value: s, child: Text('$s.º semestre'))],
              onChanged: (v) => setState(() => _semestre = v!),
            ),
            const SizedBox(height: 20),
            Text('Dificultad: ${_dificultad.round()} de 5', style: Theme.of(context).textTheme.titleSmall),
            Slider(
              value: _dificultad,
              min: 1,
              max: 5,
              divisions: 4,
              label: '${_dificultad.round()}',
              onChanged: (v) => setState(() => _dificultad = v),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _valido ? _guardar : null,
            icon: const Icon(Icons.check),
            label: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
