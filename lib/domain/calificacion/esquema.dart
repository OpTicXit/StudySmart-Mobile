/// Esquemas de calificación configurables (port de `calificacion.py`).
///
/// El modelo se entrenó en una escala de REFERENCIA 0-5 que aprueba con 3.0.
/// Para cualquier otra escala la nota se convierte por tramos:
/// [mín, aprobatoria] -> [0, 3] y [aprobatoria, máx] -> [3, 5].
///
/// Formato de las notas (`Notas`), igual que en Python:
///   {corte: número | letra | null,
///    corte: {componente: número | letra | null | [n1, n2, null, ...]}}
library;

import '../../core/formato.dart';

const double refMin = 0.0, refAprob = 3.0, refMax = 5.0;

typedef Notas = Map<String, dynamic>;

class ErrorCalificacion implements Exception {
  ErrorCalificacion(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

class Espacio {
  const Espacio({
    required this.corte,
    required this.componente,
    required this.n,
    required this.pesoCorte,
    required this.peso,
    required this.nota,
  });
  final String corte;
  final String? componente;
  final int n;
  final double pesoCorte;
  final double peso;
  final double? nota;
}

class Resumen {
  const Resumen({
    required this.promedioActual,
    required this.evaluado,
    required this.acumulado,
    required this.necesario,
    required this.pendientes,
  });

  /// Promedio ponderado SOLO de lo ya calificado.
  final double? promedioActual;

  /// Fracción del peso ya calificada (0-1).
  final double evaluado;
  final double acumulado;

  /// Nota necesaria en CADA espacio pendiente para llegar al objetivo; null si no queda nada.
  final double? necesario;
  final int pendientes;
}

class Esquema {
  Esquema({
    required this.nombre,
    required this.minimo,
    required this.maximo,
    required this.aprobatoria,
    required this.cortes,
    this.letras,
    this.componentes,
    this.personalizado = false,
  }) {
    if (!(minimo < aprobatoria && aprobatoria < maximo)) {
      throw ErrorCalificacion('Debe cumplirse mínimo < aprobatoria < máximo');
    }
    if (cortes.isEmpty || (_suma(cortes.values) - 1).abs() > 1e-6) {
      throw ErrorCalificacion('Los pesos de los cortes deben sumar 100 %');
    }
    for (final e in (componentes ?? const <String, Map<String, double>>{}).entries) {
      if (!cortes.containsKey(e.key)) {
        throw ErrorCalificacion('Componentes de un corte inexistente: ${e.key}');
      }
      if ((_suma(e.value.values) - 1).abs() > 1e-6) {
        throw ErrorCalificacion('Los pesos de los componentes de ${e.key} deben sumar 100 %');
      }
    }
  }

  final String nombre;
  final double minimo;
  final double maximo;
  final double aprobatoria;

  /// Nombre del corte -> peso (suman 1), en orden cronológico.
  final Map<String, double> cortes;

  /// Opcional: letra -> valor numérico (p. ej. A = 4).
  final Map<String, double>? letras;

  /// Opcional: corte -> {componente: peso} (cada uno suma 1).
  final Map<String, Map<String, double>>? componentes;
  final bool personalizado;

  static double _suma(Iterable<double> xs) => pySum(xs);

  bool get usaLetras => letras != null && letras!.isNotEmpty;

  // --- conversión ---
  double aNumero(Object nota) {
    if (nota is String) {
      final k = nota.trim().toUpperCase();
      if (!usaLetras || !letras!.containsKey(k)) {
        throw ErrorCalificacion('Letra no válida para $nombre: $nota');
      }
      return letras![k]!;
    }
    final n = (nota as num).toDouble();
    if (!(minimo <= n && n <= maximo)) {
      throw ErrorCalificacion('La nota $n está fuera de la escala ${_g(minimo)}-${_g(maximo)}');
    }
    return n;
  }

  double aRef(Object nota) {
    final n = aNumero(nota);
    if (n <= aprobatoria) {
      return refMin + (n - minimo) / (aprobatoria - minimo) * (refAprob - refMin);
    }
    return refAprob + (n - aprobatoria) / (maximo - aprobatoria) * (refMax - refAprob);
  }

  double desdeRef(double r) {
    r = r.clamp(refMin, refMax).toDouble();
    if (r <= refAprob) {
      return minimo + (r - refMin) / (refAprob - refMin) * (aprobatoria - minimo);
    }
    return aprobatoria + (r - refAprob) / (refMax - refAprob) * (maximo - aprobatoria);
  }

  /// Letra más alta cuyo valor no supera n (solo si el esquema usa letras).
  String? aLetra(double n) {
    if (!usaLetras) return null;
    final lista = letras!.entries.toList();
    // Orden estable por valor descendente, como sorted(..., key=-v) en Python.
    final idx = List.generate(lista.length, (i) => i)
      ..sort((i, j) {
        final c = lista[j].value.compareTo(lista[i].value);
        return c != 0 ? c : i.compareTo(j);
      });
    for (final i in idx) {
      if (lista[i].value <= n + 1e-9) return lista[i].key;
    }
    return lista.reduce((a, b) => b.value < a.value ? b : a).key;
  }

  // --- espacios calificables ---
  List<Espacio> espacios(Notas notas) {
    final extra = notas.keys.where((k) => !cortes.containsKey(k)).toList();
    if (extra.isNotEmpty) {
      throw ErrorCalificacion('Cortes no definidos en $nombre: ${extra.join(', ')}');
    }
    final out = <Espacio>[];
    for (final ce in cortes.entries) {
      final c = ce.key, wc = ce.value;
      Object? v = notas[c];
      final comps = componentes?[c];
      if (v is Map || (v == null && comps != null)) {
        if (comps == null) throw ErrorCalificacion('$c no tiene componentes definidos');
        final m = (v as Map?) ?? const {};
        final malos = m.keys.where((k) => !comps.containsKey(k)).toList();
        if (malos.isNotEmpty) {
          throw ErrorCalificacion('Componentes no definidos en $c: ${malos.join(', ')}');
        }
        for (final ke in comps.entries) {
          final k = ke.key, wk = ke.value;
          final raw = m[k];
          var vals = raw is List ? List<Object?>.from(raw) : <Object?>[raw];
          if (vals.isEmpty) vals = [null];
          for (var i = 0; i < vals.length; i++) {
            final x = vals[i];
            out.add(Espacio(
              corte: c,
              componente: k,
              n: i + 1,
              pesoCorte: wk / vals.length,
              peso: wc * wk / vals.length,
              nota: x == null ? null : aNumero(x),
            ));
          }
        }
      } else {
        out.add(Espacio(
          corte: c,
          componente: null,
          n: 1,
          pesoCorte: 1.0,
          peso: wc,
          nota: v == null ? null : aNumero(v),
        ));
      }
    }
    return out;
  }

  /// Estado de un corte (o de toda la asignatura si `corte` es null).
  Resumen resumen(Notas notas, {String? corte, double? objetivo}) {
    final esp = espacios(notas).where((e) => corte == null || e.corte == corte).toList();
    if (esp.isEmpty) throw ErrorCalificacion('Corte no definido: $corte');
    double w(Espacio e) => corte == null ? e.peso : e.pesoCorte;
    final cal = esp.where((e) => e.nota != null).toList();
    final wCal = pySum(cal.map(w));
    final suma = pySum(cal.map((e) => w(e) * e.nota!));
    final wTot = pySum(esp.map(w));
    final wPend = wTot - wCal;
    final obj = objetivo ?? aprobatoria;
    return Resumen(
      promedioActual: wCal > 1e-9 ? suma / wCal : null,
      evaluado: wCal,
      acumulado: suma,
      necesario: wPend > 1e-9 ? (obj - suma) / wPend : null,
      pendientes: esp.length - cal.length,
    );
  }

  /// Nota de cada corte para el modelo (los que tienen al menos `minEvaluado` calificado).
  Map<String, double> conocidos(Notas notas, {double minEvaluado = 0.5}) {
    final out = <String, double>{};
    for (final c in cortes.keys) {
      final r = resumen(notas, corte: c);
      if (r.evaluado >= minEvaluado - 1e-9) out[c] = r.promedioActual!;
    }
    return out;
  }

  /// Nota necesaria en cada espacio pendiente de la asignatura para llegar a `objetivo`.
  double? promedioNecesario(Notas notas, double objetivo) =>
      resumen(notas, objetivo: objetivo).necesario;

  /// Formatea una nota de esta escala para mostrarla.
  String formatear(double n) => usaLetras ? (aLetra(n) ?? '') : _fmt(n);

  static String _fmt(double n) => n.toStringAsFixed(2);
  static String _g(double x) =>
      x == x.roundToDouble() ? x.toInt().toString() : x.toString();

  // --- persistencia ---
  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'minimo': minimo,
        'maximo': maximo,
        'aprobatoria': aprobatoria,
        'cortes': [for (final e in cortes.entries) [e.key, e.value]],
        if (letras != null) 'letras': [for (final e in letras!.entries) [e.key, e.value]],
        if (componentes != null)
          'componentes': [
            for (final e in componentes!.entries)
              [e.key, [for (final c in e.value.entries) [c.key, c.value]]]
          ],
        'personalizado': personalizado,
      };

  static Map<String, double> _pares(List l) =>
      {for (final p in l) p[0] as String: (p[1] as num).toDouble()};

  factory Esquema.fromJson(Map<String, dynamic> j) => Esquema(
        nombre: j['nombre'] as String,
        minimo: (j['minimo'] as num).toDouble(),
        maximo: (j['maximo'] as num).toDouble(),
        aprobatoria: (j['aprobatoria'] as num).toDouble(),
        cortes: _pares(j['cortes'] as List),
        letras: j['letras'] == null ? null : _pares(j['letras'] as List),
        componentes: j['componentes'] == null
            ? null
            : {
                for (final p in j['componentes'] as List)
                  p[0] as String: _pares(p[1] as List),
              },
        personalizado: j['personalizado'] as bool? ?? false,
      );
}
