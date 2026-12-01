import 'dart:math' as math;

import '../../core/formato.dart';
import '../calificacion/esquema.dart';
import 'modelo_riesgo.dart';

/// Columnas del modelo (features.py).
const featuresModelo = [
  'semestre', 'creditos', 'dificultad_asignatura', 'trabaja',
  'asignaturas_reprobadas_previas', 'horas_estudio_semana', 'asistencia_pct',
  'inasistencias', 'actividades_completadas_pct', 'ejercicios_correctos_pct',
  'comprension_tema', 'nota_corte1', 'nota_corte2', 'horas_sueno',
  'dias_a_proxima_evaluacion', 'promedio_cortes', 'tendencia_notas',
  'asignatura', 'jornada',
];

const _textos = {
  'ejercicios_correctos_pct':
      'Practica más ejercicios del tema y revisa cada error: aciertas {v0} % (la mediana es {m0} %).',
  'comprension_tema':
      'Refuerza el tema con tutoría o asesoría del profesor: tu comprensión es {v0}/5 (mediana {m0}/5).',
  'actividades_completadas_pct':
      'Ponte al día con las actividades: llevas {v0} % entregadas (mediana {m0} %).',
  'asistencia_pct': 'Sube tu asistencia: estás en {v0} % (mediana {m0} %).',
  'horas_estudio_semana': 'Aumenta las horas de estudio semanales: {v1} h (mediana {m1} h).',
};

enum NivelRiesgo { bajo, medio, alto }

class Prediccion {
  const Prediccion({
    required this.asignatura,
    required this.esquema,
    required this.cortesConocidos,
    required this.etapaModelo,
    required this.probRiesgo,
    required this.nivel,
    required this.alerta,
    required this.cluster,
    required this.perfil,
    required this.notaFinalPrevista,
    required this.letraPrevista,
    required this.cortesPrevistos,
    required this.promedioActual,
    required this.evaluado,
    required this.necesarioParaAprobar,
    required this.porCorte,
    required this.recomendaciones,
  });

  final String? asignatura;
  final String esquema;
  final int cortesConocidos;
  final int etapaModelo;

  /// Probabilidad de perder la materia (0-1), sin redondear.
  final double probRiesgo;
  final NivelRiesgo nivel;
  final bool alerta;
  final int cluster;
  final String perfil;
  final double notaFinalPrevista;
  final String? letraPrevista;
  final Map<String, double> cortesPrevistos;
  final double? promedioActual;
  final double evaluado;
  final double? necesarioParaAprobar;
  final Map<String, Resumen> porCorte;
  final List<String> recomendaciones;
}

bool _falta(Object? v) => v == null || (v is double && v.isNaN);

/// Port de `recomendar()` de la versión de escritorio.
///
/// `registro`: datos de la asignatura y hábitos (claves de features.py, más
/// `asignatura_modelo` opcional). Lo que falte se imputa con la mediana.
Prediccion recomendar(
  ModeloRiesgo p,
  Map<String, Object?> registro,
  Notas notas,
  Esquema esq, {
  double? umbralAlerta,
}) {
  final umbral = umbralAlerta ?? p.umbralProb;
  final conocidos = esq.conocidos(notas);
  final faltan = [for (final c in esq.cortes.keys) if (!conocidos.containsKey(c)) c];
  final etapa = p.etapaPara(conocidos.length);
  final m = p.etapas[etapa];
  final fila = _aFeatures(registro, [for (final v in conocidos.values) esq.aRef(v)]);
  final x = m.vector(fila, p.habitos);

  final cluster = p.kmeans.cluster([
    for (final h in p.habitos) fila[h] is num ? (fila[h] as num).toDouble() : null,
  ]);
  var perfil = p.nombresClusters[cluster]!;
  if (p.habitos.every((h) => _falta(registro[h]))) perfil = 'sin datos de hábitos';

  final rAsig = esq.resumen(notas);
  double prob, finalP;
  final previstos = <String, double>{};
  if (rAsig.pendientes == 0) {
    finalP = rAsig.acumulado;
    prob = finalP < esq.aprobatoria ? 1.0 : 0.0;
  } else {
    prob = m.clf.predecir(x);
    finalP = esq.desdeRef(m.regFinal.predecir(x));
    if (m.regSiguiente != null && faltan.length >= 2) {
      previstos[faltan.first] = esq.desdeRef(m.regSiguiente!.predecir(x));
    }
    final resto = [for (final c in faltan) if (!previstos.containsKey(c)) c];
    if (resto.isNotEmpty) {
      final prom = esq.promedioNecesario({...conocidos, ...previstos}, finalP)!;
      for (final c in resto) {
        previstos[c] = prom.clamp(esq.minimo, esq.maximo).toDouble();
      }
    }
  }

  final alerta = prob >= umbral;
  final nivel = alerta
      ? NivelRiesgo.alto
      : prob >= 0.6 * umbral
          ? NivelRiesgo.medio
          : NivelRiesgo.bajo;
  final porCorte = {for (final c in esq.cortes.keys) c: esq.resumen(notas, corte: c)};
  final recs = _recomendaciones(p, registro, etapa, alerta, perfil, esq, notas, finalP);
  for (final e in porCorte.entries.toList().reversed) {
    // En Python estos valores se redondean a 3 decimales antes de usarlos.
    final ev = pyRound(e.value.evaluado, 3);
    if (0 < ev && ev < 1) {
      final n = pyRound(e.value.necesario!, 3);
      final prom = pyRound(e.value.promedioActual!, 3);
      recs.insert(
        0,
        n <= esq.maximo
            ? 'En ${e.key} llevas ${pyPct(ev)} calificado (promedio ${pyFixed(prom, 2)}): '
                'necesitas ${pyFixed(math.max(n, esq.minimo), 2)} en cada nota pendiente para aprobarlo.'
            : 'En ${e.key} ya no alcanzas ${pyG(esq.aprobatoria)} con lo pendiente; compénsalo en los siguientes.',
      );
    }
  }
  return Prediccion(
    asignatura: registro['asignatura'] as String?,
    esquema: esq.nombre,
    cortesConocidos: conocidos.length,
    etapaModelo: etapa,
    probRiesgo: prob,
    nivel: nivel,
    alerta: alerta,
    cluster: cluster,
    perfil: perfil,
    notaFinalPrevista: finalP,
    letraPrevista: esq.aLetra(finalP),
    cortesPrevistos: previstos,
    promedioActual: rAsig.promedioActual,
    evaluado: rAsig.evaluado,
    necesarioParaAprobar: rAsig.necesario,
    porCorte: porCorte,
    recomendaciones: recs.take(3).toList(),
  );
}

/// Registro + notas (en escala de referencia) -> fila con las columnas del modelo.
Map<String, Object?> _aFeatures(Map<String, Object?> registro, List<double> conocidosRef) {
  final fila = <String, Object?>{for (final c in featuresModelo) c: registro[c]};
  final am = registro['asignatura_modelo'];
  final a = registro['asignatura'];
  fila['asignatura'] = (am is String && am.isNotEmpty) ? am : (a is String && a.isNotEmpty ? a : null);
  if (conocidosRef.isNotEmpty) {
    // Atajo de escritorio: con 3+ cortes, corte1 = promedio de los anteriores y corte2 = el último.
    double c1;
    if (conocidosRef.length >= 2) {
      final previos = conocidosRef.sublist(0, conocidosRef.length - 1);
      var s = 0.0;
      for (final v in previos) {
        s += v;
      }
      c1 = s / previos.length;
    } else {
      c1 = conocidosRef.first;
    }
    fila['nota_corte1'] = c1;
    if (conocidosRef.length >= 2) {
      final c2 = conocidosRef.last;
      fila['nota_corte2'] = c2;
      fila['promedio_cortes'] = (c1 + c2) / 2;
      fila['tendencia_notas'] = c2 - c1;
    }
  }
  return fila;
}

List<String> _recomendaciones(
  ModeloRiesgo p,
  Map<String, Object?> registro,
  int etapa,
  bool alerta,
  String perfil,
  Esquema esq,
  Notas notas,
  double finalPrevista, {
  int maxN = 3,
}) {
  final imp = p.etapas[etapa].importancia;
  final puntajes = <String, double>{};
  for (final c in p.accionables) {
    final v = registro[c];
    if (_falta(v)) continue;
    final deficit = (p.refMediana[c]! - (v as num)) / p.refStd[c]!;
    final ic = math.max(imp[c] ?? 0.0, 0.0);
    if (deficit > 0 && ic > 0) puntajes[c] = ic * deficit;
  }
  final recs = <String>[];
  final asig = registro.containsKey('asignatura') ? '${registro['asignatura']}' : 'esta asignatura';
  if (alerta) {
    final necesario = esq.promedioNecesario(notas, esq.aprobatoria);
    if (necesario == null) {
      recs.add('Prioriza $asig: la nota final ya está definida y no alcanza el aprobado.');
    } else if (necesario > esq.maximo) {
      recs.add('Prioriza $asig: ya no es posible aprobar solo con las notas pendientes; habla con el profesor.');
    } else {
      recs.add('Prioriza $asig: necesitas ${pyFixed(math.max(necesario, esq.minimo), 2)} en cada nota pendiente '
          'para aprobar la asignatura (nota final prevista: ${pyFixed(finalPrevista, 2)}).');
    }
  }
  // Orden descendente estable (sorted(..., reverse=True) de Python conserva el orden de empate).
  final orden = puntajes.keys.toList();
  final pos = {for (var i = 0; i < orden.length; i++) orden[i]: i};
  orden.sort((a, b) {
    final c = puntajes[b]!.compareTo(puntajes[a]!);
    return c != 0 ? c : pos[a]!.compareTo(pos[b]!);
  });
  for (final c in orden.take(math.max(0, maxN - recs.length))) {
    final v = registro[c] as num, med = p.refMediana[c]!;
    var t = _textos[c]!
        .replaceAll('{v0}', pyFixed(v, 0))
        .replaceAll('{m0}', pyFixed(med, 0))
        .replaceAll('{v1}', pyFixed(v, 1))
        .replaceAll('{m1}', pyFixed(med, 1));
    if (c == 'comprension_tema' && perfil.startsWith('esfuerzo alto')) {
      t += ' Ya dedicas muchas horas: cambia el método (ejercicios guiados, explicar en voz alta) más que estudiar más.';
    }
    recs.add(t);
  }
  if (recs.isEmpty) {
    final sinHabitos = p.accionables.every((c) => _falta(registro[c]));
    recs.add(sinHabitos
        ? 'Ingresa tus hábitos de estudio para recibir recomendaciones personalizadas.'
        : 'Mantén tus hábitos: estás en o por encima de lo típico en las variables que más pesan.');
  }
  return recs;
}
