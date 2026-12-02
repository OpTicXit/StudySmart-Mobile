// Punto de entrada SOLO para generar capturas de pantalla (no se incluye en el AAB):
//   flutter build web -t tools/main_capturas.dart -o build/capturas
// Parámetros de URL: ?tab=0..4&tema=claro|oscuro&onboarding=1&guiado=1&pagina=soporte|asistente|novedades&version=1
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studysmart/app.dart';
import 'package:studysmart/core/tema.dart';
import 'package:studysmart/domain/actualizaciones/novedades.dart';
import 'package:studysmart/domain/actualizaciones/servicio_actualizaciones.dart';
import 'package:studysmart/domain/entidades/ajustes.dart';
import 'package:studysmart/domain/entidades/materia.dart';
import 'package:studysmart/domain/repositorios.dart';
import 'package:studysmart/presentation/guiado/asistente_page.dart';
import 'package:studysmart/presentation/novedades/novedades_page.dart';
import 'package:studysmart/presentation/providers.dart';
import 'package:studysmart/presentation/soporte/soporte_page.dart';

class _Actualizaciones implements ServicioActualizaciones {
  _Actualizaciones(this.hayVersion);
  final bool hayVersion;
  @override
  Future<(String, String)> versionActual() async => ('1.1.0', '2');
  @override
  Future<EstadoActualizacion> buscar() async =>
      EstadoActualizacion(disponible: hayVersion, origen: OrigenActualizacion.github, version: '1.2.0');
  @override
  Future<bool> actualizarConPlay() async => false;
  @override
  Future<ResultadoInstalacion> descargarEInstalar(EstadoActualizacion e, {void Function(double)? progreso}) async =>
      ResultadoInstalacion.error;
  @override
  Future<void> abrirPaginaVersiones() async {}
}

const _novedades = [
  Novedad(version: '1.1.0', fecha: '2026-12-02', cambios: [
    'Nueva pestaña Inicio: tu resumen del semestre, la materia más en riesgo y accesos directos.',
    'Modo guiado: un asistente paso a paso y consejos en cada pantalla.',
    'Soporte por WhatsApp con el mensaje listo.',
    'Buscar actualizaciones desde Ajustes y esta pantalla de novedades después de cada actualización.',
    'El logo de StudySmart ahora también está dentro de la app.',
  ]),
];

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
    modoGuiado: q['guiado'] == '1',
  );
  final pagina = switch (q['pagina']) {
    'soporte' => const SoportePage(),
    'asistente' => const AsistentePage(),
    'novedades' => const NovedadesPage(),
    _ => null,
  };
  runApp(ProviderScope(
    overrides: [
      repoMateriasProvider.overrideWithValue(MateriasEnMemoria(_demo)),
      repoAjustesProvider.overrideWithValue(AjustesEnMemoria(ajustes)),
      pestanaProvider.overrideWith(() => PestanaInicial(int.tryParse(q['tab'] ?? '0') ?? 0)),
      servicioActualizacionesProvider.overrideWithValue(_Actualizaciones(q['version'] == '1')),
      novedadesProvider.overrideWith((ref) async => _novedades),
    ],
    child: pagina == null
        ? const StudySmartApp()
        : MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: temaStudySmart(Brightness.light),
            darkTheme: temaStudySmart(Brightness.dark),
            themeMode: q['tema'] == 'oscuro' ? ThemeMode.dark : ThemeMode.light,
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: pagina,
          ),
  ));
}
