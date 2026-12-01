import 'esquema.dart';

/// Edición inmutable de `Notas` desde la interfaz, sin salir del formato de Python:
///  - corte con componentes en modo detallado: {componente: [n1, n2, ...]} (o sin clave)
///  - corte en modo "solo la nota total": la clave existe con un número, letra o null
///    (null con componentes equivale a todo pendiente, igual que en Python).

int cantidadPorDefecto(String componente) => componente.contains('Actividades') ? 2 : 1;

bool modoTotal(Esquema esq, Notas notas, String corte) {
  final comps = esq.componentes?[corte];
  if (comps == null) return true;
  return notas.containsKey(corte) && notas[corte] is! Map;
}

Notas fijarModoTotal(Esquema esq, Notas notas, String corte, bool total) {
  final n = Map<String, dynamic>.from(notas);
  if (total) {
    n[corte] = null;
  } else {
    n.remove(corte);
  }
  return n;
}

Notas fijarTotal(Notas notas, String corte, Object? valor) => {...notas, corte: valor};

/// Valores de un componente (rellena con null hasta la cantidad por defecto).
List<Object?> valoresComponente(Notas notas, String corte, String comp) {
  final c = notas[corte];
  if (c is Map && c[comp] is List) return List<Object?>.from(c[comp] as List);
  if (c is Map && c.containsKey(comp) && c[comp] != null) return [c[comp]];
  return List<Object?>.filled(cantidadPorDefecto(comp), null);
}

Notas _conComponente(Notas notas, String corte, String comp, List<Object?> valores) {
  final c = notas[corte];
  final m = c is Map ? Map<String, dynamic>.from(c) : <String, dynamic>{};
  m[comp] = valores;
  return {...notas, corte: m};
}

Notas fijarNotaComponente(Notas notas, String corte, String comp, int i, Object? valor) {
  final vals = valoresComponente(notas, corte, comp);
  while (vals.length <= i) {
    vals.add(null);
  }
  vals[i] = valor;
  return _conComponente(notas, corte, comp, vals);
}

Notas fijarCantidad(Notas notas, String corte, String comp, int cantidad) {
  final vals = valoresComponente(notas, corte, comp);
  final n = cantidad.clamp(1, 10);
  final nuevos = [for (var i = 0; i < n; i++) i < vals.length ? vals[i] : null];
  return _conComponente(notas, corte, comp, nuevos);
}
