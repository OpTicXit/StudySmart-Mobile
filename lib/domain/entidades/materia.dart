import '../../core/formato.dart';
import '../calificacion/esquema.dart';
import 'ajustes.dart';

/// Hábitos que el estudiante puede registrar por materia (claves de features.py).
const habitosMateria = [
  'horas_estudio_semana',
  'asistencia_pct',
  'actividades_completadas_pct',
  'ejercicios_correctos_pct',
  'comprension_tema',
  'horas_sueno',
  'dias_a_proxima_evaluacion',
];

/// Una asignatura que el estudiante sigue en la app.
class Materia {
  const Materia({
    required this.id,
    required this.nombre,
    required this.semestre,
    required this.dificultad,
    this.asignaturaModelo,
    this.habitos = const {},
    this.notasPorEsquema = const {},
    required this.creada,
  });

  final String id;
  final String nombre;
  final int semestre;
  final int dificultad;
  final String? asignaturaModelo;

  /// Hábitos registrados (los que falten se imputan con la mediana).
  final Map<String, num> habitos;

  /// Notas por nombre de esquema: cambiar de escala no borra las notas de la otra.
  final Map<String, Notas> notasPorEsquema;
  final DateTime creada;

  Notas notas(String esquema) => notasPorEsquema[esquema] ?? const {};

  Materia copyWith({
    String? nombre,
    int? semestre,
    int? dificultad,
    String? asignaturaModelo,
    bool borrarAsignaturaModelo = false,
    Map<String, num>? habitos,
    Map<String, Notas>? notasPorEsquema,
  }) =>
      Materia(
        id: id,
        nombre: nombre ?? this.nombre,
        semestre: semestre ?? this.semestre,
        dificultad: dificultad ?? this.dificultad,
        asignaturaModelo: borrarAsignaturaModelo ? null : (asignaturaModelo ?? this.asignaturaModelo),
        habitos: habitos ?? this.habitos,
        notasPorEsquema: notasPorEsquema ?? this.notasPorEsquema,
        creada: creada,
      );

  Materia conNotas(String esquema, Notas notas) =>
      copyWith(notasPorEsquema: {...notasPorEsquema, esquema: notas});

  /// Registro para el modelo, igual que `registro_base` + `habitos` de la app de escritorio.
  Map<String, Object?> registro(PerfilEstudiante perfil) {
    final r = <String, Object?>{
      'asignatura': nombre,
      'asignatura_modelo': asignaturaModelo,
      'semestre': semestre,
      'dificultad_asignatura': dificultad,
      ...habitos,
      'trabaja': perfil.trabaja ? 1 : 0,
      'jornada': perfil.jornada,
      'asignaturas_reprobadas_previas': perfil.reprobadasPrevias,
    };
    final a = habitos['asistencia_pct'];
    if (a != null) r['inasistencias'] = pyRound((100 - a) / 100 * 32, 0).toInt();
    return r;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'semestre': semestre,
        'dificultad': dificultad,
        'asignatura_modelo': asignaturaModelo,
        'habitos': habitos,
        'notas': notasPorEsquema,
        'creada': creada.toIso8601String(),
      };

  factory Materia.fromJson(Map<String, dynamic> j) => Materia(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        semestre: j['semestre'] as int,
        dificultad: j['dificultad'] as int,
        asignaturaModelo: j['asignatura_modelo'] as String?,
        habitos: {
          for (final e in ((j['habitos'] as Map?) ?? const {}).entries) e.key as String: e.value as num,
        },
        notasPorEsquema: {
          for (final e in ((j['notas'] as Map?) ?? const {}).entries)
            e.key as String: Map<String, dynamic>.from(e.value as Map),
        },
        creada: DateTime.parse(j['creada'] as String),
      );
}
