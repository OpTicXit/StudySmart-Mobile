// Punto de entrada SOLO para generar capturas de pantalla (no se incluye en el AAB):
//   flutter build web -t tools/main_capturas.dart -o build/capturas
// Parámetros de URL: ?tab=0..3&tema=claro|oscuro&onboarding=1
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studysmart/app.dart';
import 'package:studysmart/domain/entidades/ajustes.dart';
import 'package:studysmart/domain/entidades/materia.dart';
import 'package:studysmart/domain/repositorios.dart';
import 'package:studysmart/presentation/providers.dart';

const _e = 'Institucional 0-5 (3 seguimientos)';

final _demo = [
  Materia(
    id: '1',
    nombre: 'Cálculo diferencial',
    semestre: 2,
    dificultad: 5,
    asignaturaModelo: 'Calculo Diferencial',
    habitos: {
      'horas_estudio_semana': 9, 'asistencia_pct': 80, 'actividades_completadas_pct': 65,
      'ejercicios_correctos_pct': 34, 'comprension_tema': 2, 'horas_sueno': 6,
    },
    notasPorEsquema: {
      _e: {
        'Seguimiento 1': {
          'Lectura previa': [2.5], 'Competencias específicas': [2.4], 'Actividades académicas': [2.8, 3.0],
        },
        'Seguimiento 2': {
          'Proyecto de aula': [2.6], 'Competencias específicas': [null], 'Actividades académicas': [3.1, null],
        },
      },
    },
    creada: DateTime(2026, 2, 1),
  ),
  Materia(
    id: '2',
    nombre: 'Base de datos I',
    semestre: 4,
    dificultad: 3,
    asignaturaModelo: 'Bases de Datos',
    habitos: {
      'horas_estudio_semana': 7, 'asistencia_pct': 96, 'actividades_completadas_pct': 95,
      'ejercicios_correctos_pct': 82, 'comprension_tema': 4,
    },
    notasPorEsquema: {_e: {'Seguimiento 1': 4.3, 'Seguimiento 2': 4.1}},
    creada: DateTime(2026, 2, 2),
  ),
  Materia(
    id: '3',
    nombre: 'Física mecánica y laboratorio',
    semestre: 2,
    dificultad: 5,
    asignaturaModelo: 'Fisica Mecanica',
    habitos: {'asistencia_pct': 88, 'ejercicios_correctos_pct': 52, 'comprension_tema': 3},
    notasPorEsquema: {_e: {'Seguimiento 1': 3.2}},
    creada: DateTime(2026, 2, 3),
  ),
  Materia(
    id: '4',
    nombre: 'Inglés II',
    semestre: 4,
    dificultad: 2,
    asignaturaModelo: 'Ingles',
    habitos: {'asistencia_pct': 92, 'actividades_completadas_pct': 90, 'comprension_tema': 4},
    notasPorEsquema: {_e: {'Seguimiento 1': 3.9, 'Seguimiento 2': 3.6}},
    creada: DateTime(2026, 2, 4),
  ),
];

void main() {
  final q = Uri.base.queryParameters;
  final ajustes = Ajustes(
    onboardingVisto: q['onboarding'] != '1',
    tema: q['tema'] == 'oscuro' ? ModoTema.oscuro : ModoTema.claro,
    perfil: const PerfilEstudiante(reprobadasPrevias: 1),
  );
  runApp(ProviderScope(
    overrides: [
      repoMateriasProvider.overrideWithValue(MateriasEnMemoria(_demo)),
      repoAjustesProvider.overrideWithValue(AjustesEnMemoria(ajustes)),
      pestanaProvider.overrideWith(() => PestanaInicial(int.tryParse(q['tab'] ?? '0') ?? 0)),
    ],
    child: const StudySmartApp(),
  ));
}
