import 'entidades/ajustes.dart';
import 'entidades/materia.dart';

/// Contratos de persistencia (la implementación vive en data/).
abstract class RepositorioMaterias {
  List<Materia> todas();
  Future<void> guardar(Materia m);
  Future<void> borrar(String id);
  Future<void> borrarTodo();
}

abstract class RepositorioAjustes {
  Ajustes leer();
  Future<void> guardar(Ajustes a);
  Future<void> borrarTodo();
}

/// Implementaciones en memoria para pruebas.
class MateriasEnMemoria implements RepositorioMaterias {
  MateriasEnMemoria([List<Materia> iniciales = const []]) {
    for (final m in iniciales) {
      _datos[m.id] = m;
    }
  }
  final _datos = <String, Materia>{};
  @override
  List<Materia> todas() => _datos.values.toList();
  @override
  Future<void> guardar(Materia m) async => _datos[m.id] = m;
  @override
  Future<void> borrar(String id) async => _datos.remove(id);
  @override
  Future<void> borrarTodo() async => _datos.clear();
}

class AjustesEnMemoria implements RepositorioAjustes {
  AjustesEnMemoria([this._a = const Ajustes()]);
  Ajustes _a;
  @override
  Ajustes leer() => _a;
  @override
  Future<void> guardar(Ajustes a) async => _a = a;
  @override
  Future<void> borrarTodo() async => _a = const Ajustes();
}
