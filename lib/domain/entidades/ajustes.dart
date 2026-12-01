import '../calificacion/esquema.dart';
import '../calificacion/esquemas_predefinidos.dart';

enum ModoTema { sistema, claro, oscuro }

/// Datos del estudiante que comparten todas sus materias.
class PerfilEstudiante {
  const PerfilEstudiante({this.trabaja = false, this.jornada = 'diurna', this.reprobadasPrevias = 0});
  final bool trabaja;
  final String jornada; // diurna | nocturna
  final int reprobadasPrevias;

  PerfilEstudiante copyWith({bool? trabaja, String? jornada, int? reprobadasPrevias}) => PerfilEstudiante(
        trabaja: trabaja ?? this.trabaja,
        jornada: jornada ?? this.jornada,
        reprobadasPrevias: reprobadasPrevias ?? this.reprobadasPrevias,
      );

  Map<String, dynamic> toJson() =>
      {'trabaja': trabaja, 'jornada': jornada, 'reprobadas': reprobadasPrevias};

  factory PerfilEstudiante.fromJson(Map<String, dynamic> j) => PerfilEstudiante(
        trabaja: j['trabaja'] as bool? ?? false,
        jornada: j['jornada'] as String? ?? 'diurna',
        reprobadasPrevias: j['reprobadas'] as int? ?? 0,
      );
}

class Ajustes {
  const Ajustes({
    this.esquema = esquemaPorDefecto,
    this.personalizados = const [],
    this.umbral = 0.5,
    this.tema = ModoTema.sistema,
    this.onboardingVisto = false,
    this.perfil = const PerfilEstudiante(),
  });

  /// Nombre del esquema activo (predefinido o personalizado).
  final String esquema;
  final List<Esquema> personalizados;

  /// Probabilidad a partir de la cual una materia se marca en riesgo alto.
  final double umbral;
  final ModoTema tema;
  final bool onboardingVisto;
  final PerfilEstudiante perfil;

  Map<String, Esquema> get todosLosEsquemas => {
        ...esquemasPredefinidos,
        for (final e in personalizados) e.nombre: e,
      };

  Esquema get esquemaActivo => todosLosEsquemas[esquema] ?? esquemasPredefinidos[esquemaPorDefecto]!;

  Ajustes copyWith({
    String? esquema,
    List<Esquema>? personalizados,
    double? umbral,
    ModoTema? tema,
    bool? onboardingVisto,
    PerfilEstudiante? perfil,
  }) =>
      Ajustes(
        esquema: esquema ?? this.esquema,
        personalizados: personalizados ?? this.personalizados,
        umbral: umbral ?? this.umbral,
        tema: tema ?? this.tema,
        onboardingVisto: onboardingVisto ?? this.onboardingVisto,
        perfil: perfil ?? this.perfil,
      );

  Map<String, dynamic> toJson() => {
        'esquema': esquema,
        'personalizados': [for (final e in personalizados) e.toJson()],
        'umbral': umbral,
        'tema': tema.name,
        'onboarding': onboardingVisto,
        'perfil': perfil.toJson(),
      };

  factory Ajustes.fromJson(Map<String, dynamic> j) {
    final pers = <Esquema>[];
    for (final e in (j['personalizados'] as List?) ?? const []) {
      try {
        pers.add(Esquema.fromJson(Map<String, dynamic>.from(e as Map)));
      } on Object {
        // un esquema dañado no debe impedir abrir la app
      }
    }
    return Ajustes(
      esquema: j['esquema'] as String? ?? esquemaPorDefecto,
      personalizados: pers,
      umbral: (j['umbral'] as num?)?.toDouble() ?? 0.5,
      tema: ModoTema.values.asNameMap()[j['tema']] ?? ModoTema.sistema,
      onboardingVisto: j['onboarding'] as bool? ?? false,
      perfil: PerfilEstudiante.fromJson(Map<String, dynamic>.from((j['perfil'] as Map?) ?? const {})),
    );
  }
}
