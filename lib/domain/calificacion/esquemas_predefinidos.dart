import 'esquema.dart';

const _lp = 'Lectura previa',
    _pa = 'Proyecto de aula',
    _ce = 'Competencias específicas',
    _aa = 'Actividades académicas',
    _cg = 'Competencias genéricas';

/// Los mismos esquemas que la versión de escritorio (mismos nombres y pesos).
final Map<String, Esquema> esquemasPredefinidos = {
  for (final e in [
    Esquema(
      nombre: 'Institucional 0-5 (3 seguimientos)',
      minimo: 0,
      maximo: 5,
      aprobatoria: 3.0,
      cortes: {'Seguimiento 1': 0.3, 'Seguimiento 2': 0.3, 'Seguimiento 3': 0.4},
      componentes: {
        'Seguimiento 1': {_lp: 0.30, _ce: 0.35, _aa: 0.35},
        'Seguimiento 2': {_pa: 0.30, _ce: 0.35, _aa: 0.35},
        'Seguimiento 3': {_pa: 0.30, _ce: 0.35, _aa: 0.20, _cg: 0.15},
      },
    ),
    Esquema(
      nombre: '0-5 (3 cortes 30/30/40)',
      minimo: 0,
      maximo: 5,
      aprobatoria: 3.0,
      cortes: {'Corte 1': 0.3, 'Corte 2': 0.3, 'Corte 3': 0.4},
    ),
    Esquema(
      nombre: '0-10 (3 parciales iguales)',
      minimo: 0,
      maximo: 10,
      aprobatoria: 6.0,
      cortes: {'Parcial 1': 1 / 3, 'Parcial 2': 1 / 3, 'Parcial 3': 1 / 3},
    ),
    Esquema(
      nombre: '0-20 (3 periodos, UCI)',
      minimo: 0,
      maximo: 20,
      aprobatoria: 10.0,
      cortes: {'G1': 1 / 3, 'G2': 1 / 3, 'G3': 1 / 3},
    ),
    Esquema(
      nombre: '0-100 (25/25/50)',
      minimo: 0,
      maximo: 100,
      aprobatoria: 60.0,
      cortes: {'Parcial 1': 0.25, 'Parcial 2': 0.25, 'Final': 0.5},
    ),
    Esquema(
      nombre: 'Letras A-F (40/60)',
      minimo: 0,
      maximo: 4,
      aprobatoria: 2.0,
      cortes: {'Midterm': 0.4, 'Final': 0.6},
      letras: {'A': 4, 'B': 3, 'C': 2, 'D': 1, 'F': 0},
    ),
  ])
    e.nombre: e,
};

const String esquemaPorDefecto = 'Institucional 0-5 (3 seguimientos)';
