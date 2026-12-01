import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../domain/calificacion/esquema.dart';
import '../../domain/calificacion/esquemas_predefinidos.dart';
import '../providers.dart';

class _Fila {
  _Fila(String nombre, double peso)
      : nombre = TextEditingController(text: nombre),
        peso = TextEditingController(text: pyG(peso * 100));
  final TextEditingController nombre, peso;
  List<_Fila> componentes = [];

  void dispose() {
    nombre.dispose();
    peso.dispose();
    for (final c in componentes) {
      c.dispose();
    }
  }
}

/// Crear o editar una escala: rango, nota aprobatoria, cortes y componentes con sus pesos.
class EsquemaEditorPage extends ConsumerStatefulWidget {
  const EsquemaEditorPage({super.key, this.esquema});
  final Esquema? esquema;

  @override
  ConsumerState<EsquemaEditorPage> createState() => _EsquemaEditorPageState();
}

class _EsquemaEditorPageState extends ConsumerState<EsquemaEditorPage> {
  late final _nombre = TextEditingController(text: widget.esquema?.nombre ?? 'Mi escala');
  late final _min = TextEditingController(text: pyG(widget.esquema?.minimo ?? 0));
  late final _max = TextEditingController(text: pyG(widget.esquema?.maximo ?? 5));
  late final _aprob = TextEditingController(text: pyG(widget.esquema?.aprobatoria ?? 3));
  late final List<_Fila> _cortes;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.esquema;
    _cortes = e == null
        ? [_Fila('Corte 1', 0.3), _Fila('Corte 2', 0.3), _Fila('Corte 3', 0.4)]
        : [
            for (final c in e.cortes.entries)
              _Fila(c.key, c.value)
                ..componentes = [
                  for (final k in (e.componentes?[c.key] ?? const <String, double>{}).entries) _Fila(k.key, k.value),
                ],
          ];
  }

  @override
  void dispose() {
    for (final c in [_nombre, _min, _max, _aprob]) {
      c.dispose();
    }
    for (final f in _cortes) {
      f.dispose();
    }
    super.dispose();
  }

  double? _n(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  Esquema? _construir() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return _fallo('Ponle un nombre a la escala.');
    if (esquemasPredefinidos.containsKey(nombre)) return _fallo('Ese nombre ya lo usa una escala predefinida.');
    final mn = _n(_min), mx = _n(_max), ap = _n(_aprob);
    if (mn == null || mx == null || ap == null) return _fallo('Revisa el mínimo, el máximo y la nota aprobatoria.');
    final cortes = <String, double>{};
    final comps = <String, Map<String, double>>{};
    for (final f in _cortes) {
      final n = f.nombre.text.trim();
      final p = _n(f.peso);
      if (n.isEmpty || p == null || p <= 0) return _fallo('Cada corte necesita nombre y un peso mayor que 0.');
      if (cortes.containsKey(n)) return _fallo('Hay dos cortes con el nombre «$n».');
      cortes[n] = p / 100;
      if (f.componentes.isNotEmpty) {
        final m = <String, double>{};
        for (final c in f.componentes) {
          final cn = c.nombre.text.trim();
          final cp = _n(c.peso);
          if (cn.isEmpty || cp == null || cp <= 0) return _fallo('Revisa los componentes de «$n».');
          m[cn] = cp / 100;
        }
        comps[n] = m;
      }
    }
    try {
      return Esquema(
        nombre: nombre,
        minimo: mn,
        maximo: mx,
        aprobatoria: ap,
        cortes: cortes,
        componentes: comps.isEmpty ? null : comps,
        personalizado: true,
      );
    } on ErrorCalificacion catch (e) {
      return _fallo(e.mensaje);
    }
  }

  Esquema? _fallo(String m) {
    setState(() => _error = m);
    return null;
  }

  Future<void> _guardar() async {
    final e = _construir();
    if (e == null) return;
    await ref.read(ajustesProvider.notifier).guardarEsquema(e, reemplaza: widget.esquema?.nombre);
    if (mounted) Navigator.pop(context);
  }

  double _sumaPct(List<_Fila> l) => pySum(l.map((f) => _n(f.peso) ?? 0));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final suma = _sumaPct(_cortes);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.esquema == null ? 'Nueva escala' : 'Editar escala'),
        actions: [
          if (widget.esquema != null)
            IconButton(
              tooltip: 'Eliminar escala',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await ref.read(ajustesProvider.notifier).borrarEsquema(widget.esquema!.nombre);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 12),
          Row(children: [
            for (final (c, l) in [(_min, 'Mínimo'), (_max, 'Máximo'), (_aprob, 'Aprueba con')]) ...[
              Expanded(
                child: TextField(
                  controller: c,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l),
                ),
              ),
              if (c != _aprob) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Text('Cortes o seguimientos', style: t.textTheme.titleMedium)),
            Text('Suman ${pyG(pyRound(suma, 2))} %',
                style: TextStyle(color: (suma - 100).abs() < 1e-4 ? null : t.colorScheme.error)),
          ]),
          const SizedBox(height: 8),
          for (final (i, f) in _cortes.indexed) _tarjetaCorte(i, f),
          TextButton.icon(
            onPressed: () => setState(() => _cortes.add(_Fila('Corte ${_cortes.length + 1}', 0))),
            icon: const Icon(Icons.add),
            label: const Text('Agregar corte'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: t.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _guardar,
            icon: const Icon(Icons.check),
            label: const Text('Guardar y usar esta escala'),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaCorte(int i, _Fila f) {
    final t = Theme.of(context);
    final sumaComp = _sumaPct(f.componentes);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(
              flex: 3,
              child: TextField(controller: f.nombre, decoration: const InputDecoration(labelText: 'Nombre')),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: f.peso,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso %'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              tooltip: 'Quitar corte',
              onPressed: _cortes.length > 1 ? () => setState(() => _cortes.removeAt(i).dispose()) : null,
              icon: const Icon(Icons.close),
            ),
          ]),
          for (final (j, c) in f.componentes.indexed)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: Row(children: [
                Expanded(
                  flex: 3,
                  child: TextField(controller: c.nombre, decoration: const InputDecoration(labelText: 'Componente')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: c.peso,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: '% del corte'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar componente',
                  onPressed: () => setState(() => f.componentes.removeAt(j).dispose()),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ]),
            ),
          Row(children: [
            TextButton.icon(
              onPressed: () => setState(() => f.componentes.add(_Fila('Componente ${f.componentes.length + 1}', 0))),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Componente'),
            ),
            const Spacer(),
            if (f.componentes.isNotEmpty)
              Text('Suman ${pyG(pyRound(sumaComp, 2))} %',
                  style: t.textTheme.bodySmall
                      ?.copyWith(color: (sumaComp - 100).abs() < 1e-4 ? null : t.colorScheme.error)),
          ]),
        ]),
      ),
    );
  }
}
