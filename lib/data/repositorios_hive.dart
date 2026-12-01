import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../domain/entidades/ajustes.dart';
import '../domain/entidades/materia.dart';
import '../domain/repositorios.dart';

/// Guardado local con Hive: cada materia es un JSON en la caja `materias`.
/// Nada sale del teléfono.
class AlmacenLocal {
  AlmacenLocal._(this._materias, this._ajustes);
  final Box<String> _materias;
  final Box<String> _ajustes;

  static Future<AlmacenLocal> abrir() async {
    await Hive.initFlutter('studysmart');
    return AlmacenLocal._(
      await Hive.openBox<String>('materias'),
      await Hive.openBox<String>('ajustes'),
    );
  }

  RepositorioMaterias get materias => _MateriasHive(_materias);
  RepositorioAjustes get ajustes => _AjustesHive(_ajustes);
}

class _MateriasHive implements RepositorioMaterias {
  _MateriasHive(this._box);
  final Box<String> _box;

  @override
  List<Materia> todas() {
    final out = <Materia>[];
    for (final s in _box.values) {
      try {
        out.add(Materia.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } on Object {
        // registro dañado: se ignora
      }
    }
    out.sort((a, b) => a.creada.compareTo(b.creada));
    return out;
  }

  @override
  Future<void> guardar(Materia m) => _box.put(m.id, jsonEncode(m.toJson()));
  @override
  Future<void> borrar(String id) => _box.delete(id);
  @override
  Future<void> borrarTodo() => _box.clear();
}

class _AjustesHive implements RepositorioAjustes {
  _AjustesHive(this._box);
  final Box<String> _box;
  static const _clave = 'ajustes';

  @override
  Ajustes leer() {
    final s = _box.get(_clave);
    if (s == null) return const Ajustes();
    try {
      return Ajustes.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } on Object {
      return const Ajustes();
    }
  }

  @override
  Future<void> guardar(Ajustes a) => _box.put(_clave, jsonEncode(a.toJson()));
  @override
  Future<void> borrarTodo() => _box.clear();
}
