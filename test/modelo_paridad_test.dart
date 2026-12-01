// Compara las predicciones de Dart con las de Python (scikit-learn) en los casos
// de test/fixtures/casos_python.json, generados por tools/exportar_modelo.py.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:studysmart/core/formato.dart';
import 'package:studysmart/data/cargador_modelo.dart';
import 'package:studysmart/domain/calificacion/esquemas_predefinidos.dart';
import 'package:studysmart/domain/riesgo/modelo_riesgo.dart';
import 'package:studysmart/domain/riesgo/recomendador.dart';

void main() {
  late ModeloRiesgo modelo;
  final casos = jsonDecode(File('test/fixtures/casos_python.json').readAsStringSync()) as List;

  setUpAll(() {
    modelo = modeloDesdeBytes(
      File(rutaMeta).readAsStringSync(),
      File(rutaBosques).readAsBytesSync(),
    );
  });

  test('hay al menos 20 casos de referencia y cubren las 3 etapas', () {
    expect(casos.length, greaterThanOrEqualTo(20));
    final etapas = {for (final c in casos) c['salida']['etapa_modelo']};
    expect(etapas, containsAll([0, 1, 2]));
  });

  test('el modelo cargado tiene 8 bosques de 300 árboles', () {
    expect(modelo.etapas.length, 3);
    for (final e in modelo.etapas) {
      expect(e.clf.arboles, 300);
      expect(e.regFinal.arboles, 300);
    }
  });

  for (var i = 0; i < casos.length; i++) {
    final c = casos[i] as Map<String, dynamic>;
    test('caso $i (${c['esquema']}, etapa ${c['salida']['etapa_modelo']})', () {
      final esq = esquemasPredefinidos[c['esquema']]!;
      final s = c['salida'] as Map<String, dynamic>;
      final crudo = c['crudo'] as Map<String, dynamic>;
      final r = recomendar(
        modelo,
        Map<String, Object?>.from(c['registro'] as Map),
        Map<String, dynamic>.from(c['notas'] as Map),
        esq,
        umbralAlerta: (c['umbral'] as num?)?.toDouble(),
      );
      expect(r.etapaModelo, s['etapa_modelo']);
      expect(r.cortesConocidos, s['cortes_conocidos']);
      expect(r.cluster, s['cluster']);
      expect(r.perfil, s['perfil']);
      expect(r.alerta, s['alerta']);
      expect(r.nivel.name, s['nivel_riesgo']);
      if (r.evaluado < 1 - 1e-9 && s['promedio_necesario_para_aprobar'] != null) {
        expect(r.probRiesgo, closeTo((crudo['prob'] as num).toDouble(), 1e-9));
      }
      expect(pyRound(r.probRiesgo, 3), closeTo((s['prob_riesgo'] as num).toDouble(), 1e-12));
      expect(pyRound(r.notaFinalPrevista, 2), closeTo((s['nota_final_prevista'] as num).toDouble(), 1e-12));
      expect(r.letraPrevista, s['letra_prevista']);
      final prev = (s['cortes_previstos'] as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
      expect(r.cortesPrevistos.keys.toList(), prev.keys.toList());
      for (final e in prev.entries) {
        expect(pyRound(r.cortesPrevistos[e.key]!, 2), closeTo(e.value, 1e-12), reason: e.key);
      }
      expect(r.recomendaciones, List<String>.from(s['recomendaciones'] as List));
    });
  }
}
