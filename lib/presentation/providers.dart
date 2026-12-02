import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/cargador_modelo.dart';
import '../domain/calificacion/esquema.dart';
import '../domain/actualizaciones/novedades.dart';
import '../domain/actualizaciones/servicio_actualizaciones.dart';
import '../domain/entidades/ajustes.dart';
import '../domain/entidades/materia.dart';
import '../domain/repositorios.dart';
import '../domain/riesgo/modelo_riesgo.dart';
import '../domain/riesgo/recomendador.dart';

/// Se sobrescriben en main() con Hive y en las pruebas con versiones en memoria.
final repoMateriasProvider = Provider<RepositorioMaterias>((ref) => MateriasEnMemoria());
final repoAjustesProvider = Provider<RepositorioAjustes>((ref) => AjustesEnMemoria());

/// Modelo de riesgo empaquetado en la app.
final modeloProvider = FutureProvider<ModeloRiesgo>((ref) => cargarModelo());

class AjustesNotifier extends Notifier<Ajustes> {
  @override
  Ajustes build() => ref.read(repoAjustesProvider).leer();

  Future<void> actualizar(Ajustes Function(Ajustes) cambio) async {
    state = cambio(state);
    await ref.read(repoAjustesProvider).guardar(state);
  }

  Future<void> guardarEsquema(Esquema e, {String? reemplaza}) => actualizar((a) {
        final lista = [
          for (final x in a.personalizados)
            if (x.nombre != e.nombre && x.nombre != reemplaza) x,
          e,
        ];
        return a.copyWith(personalizados: lista, esquema: e.nombre);
      });

  Future<void> borrarEsquema(String nombre) => actualizar((a) => a.copyWith(
        personalizados: [for (final x in a.personalizados) if (x.nombre != nombre) x],
        esquema: a.esquema == nombre ? const Ajustes().esquema : a.esquema,
      ));
}

final ajustesProvider = NotifierProvider<AjustesNotifier, Ajustes>(AjustesNotifier.new);

final esquemaActivoProvider = Provider<Esquema>((ref) => ref.watch(ajustesProvider).esquemaActivo);

class MateriasNotifier extends Notifier<List<Materia>> {
  @override
  List<Materia> build() => ref.read(repoMateriasProvider).todas();

  Future<void> guardar(Materia m) async {
    final i = state.indexWhere((x) => x.id == m.id);
    state = i < 0 ? [...state, m] : [for (final x in state) x.id == m.id ? m : x];
    await ref.read(repoMateriasProvider).guardar(m);
  }

  Future<void> borrar(String id) async {
    state = [for (final x in state) if (x.id != id) x];
    await ref.read(repoMateriasProvider).borrar(id);
  }

  Future<void> borrarTodo() async {
    state = [];
    await ref.read(repoMateriasProvider).borrarTodo();
  }
}

final materiasProvider = NotifierProvider<MateriasNotifier, List<Materia>>(MateriasNotifier.new);

class _Valor<T> extends Notifier<T> {
  _Valor(this._inicial);

  final T _inicial;
  @override
  T build() => _inicial;
  void set(T v) => state = v;
}

/// Pestaña visible en el inicio (0 = Mi asignatura).
class PestanaInicial extends _Valor<int> {
  PestanaInicial([super.inicial = 0]);
}

final pestanaProvider = NotifierProvider<_Valor<int>, int>(PestanaInicial.new);

/// Id de la materia abierta en "Mi asignatura".
final seleccionProvider = NotifierProvider<_Valor<String?>, String?>(() => _Valor(null));

/// Materia abierta (la seleccionada o la primera).
final materiaActualProvider = Provider<Materia?>((ref) {
  final materias = ref.watch(materiasProvider);
  if (materias.isEmpty) return null;
  final id = ref.watch(seleccionProvider);
  return materias.firstWhere((m) => m.id == id, orElse: () => materias.first);
});

/// Predicción de una materia con el esquema y el umbral actuales.
final prediccionProvider = Provider.family<AsyncValue<Prediccion>, String>((ref, id) {
  final modelo = ref.watch(modeloProvider);
  final ajustes = ref.watch(ajustesProvider);
  final materia = ref.watch(materiasProvider.select((l) => l.where((m) => m.id == id).firstOrNull));
  if (materia == null) return AsyncValue.error(StateError('Materia no encontrada'), StackTrace.current);
  return modelo.whenData((p) {
    final esq = ajustes.esquemaActivo;
    return recomendar(p, materia.registro(ajustes.perfil), materia.notas(esq.nombre), esq,
        umbralAlerta: ajustes.umbral);
  });
});

/// Materias con su predicción, de mayor a menor riesgo.
final materiasPorRiesgoProvider = Provider<List<(Materia, Prediccion?)>>((ref) {
  final lista = [
    for (final m in ref.watch(materiasProvider)) (m, ref.watch(prediccionProvider(m.id)).value),
  ];
  lista.sort((a, b) => (b.$2?.probRiesgo ?? -1).compareTo(a.$2?.probRiesgo ?? -1));
  return lista;
});

// --- actualizaciones y novedades ---
final servicioActualizacionesProvider = Provider<ServicioActualizaciones>((_) => throw UnimplementedError());

final actualizacionProvider =
    FutureProvider<EstadoActualizacion>((ref) => ref.watch(servicioActualizacionesProvider).buscar());

final versionProvider = FutureProvider<(String, String)>((ref) => ref.watch(servicioActualizacionesProvider).versionActual());

/// Se sobrescribe en main() con assets/novedades.json.
final novedadesProvider = FutureProvider<List<Novedad>>((ref) async => const []);
