// Port de la autocomprobación de calificacion.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:studysmart/core/formato.dart';
import 'package:studysmart/domain/calificacion/esquema.dart';
import 'package:studysmart/domain/calificacion/esquemas_predefinidos.dart';

const _lp = 'Lectura previa', _ce = 'Competencias específicas', _aa = 'Actividades académicas';

void main() {
  final uci = esquemasPredefinidos['0-20 (3 periodos, UCI)']!;
  final inst = esquemasPredefinidos[esquemaPorDefecto]!;
  final c = esquemasPredefinidos['0-5 (3 cortes 30/30/40)']!;
  final l = esquemasPredefinidos['Letras A-F (40/60)']!;
  Matcher near(double v) => closeTo(v, 1e-9);

  test('conversión por tramos conserva el aprobado', () {
    expect(uci.aRef(10), 3.0);
    expect(uci.aRef(0), 0);
    expect(uci.aRef(20), 5);
    expect(uci.desdeRef(uci.aRef(13.7)), near(13.7));
    expect(esquemasPredefinidos['0-100 (25/25/50)']!.aRef(60), 3.0);
  });

  test('componentes con varias notas', () {
    final s1 = {_lp: 4.0, _ce: 3.0, _aa: [2.0, 2.0]};
    expect(inst.conocidos({'Seguimiento 1': s1})['Seguimiento 1'], near(1.2 + 1.05 + 0.7));
  });

  test('corte con menos del 50 % no alimenta el modelo pero dice cuánto falta', () {
    final parcial = {_lp: 2.0};
    expect(inst.conocidos({'Seguimiento 1': parcial}), isEmpty);
    final r = inst.resumen({'Seguimiento 1': parcial}, corte: 'Seguimiento 1');
    expect(r.necesario, near(2.4 / 0.7));
    expect(r.promedioActual, 2.0);
    expect(r.pendientes, 2);
  });

  test('2 de 3 actividades calificadas', () {
    final r = inst.resumen({
      'Seguimiento 1': {_lp: 3.0, _ce: 3.0, _aa: [4.0, 2.0, null]}
    }, corte: 'Seguimiento 1');
    expect(r.promedioActual, near(3.0));
    expect(r.necesario, near(3.0));
    expect(r.pendientes, 1);
  });

  test('asignatura vacía y seguimientos como un solo número', () {
    expect(inst.resumen({}).necesario, near(3.0));
    expect(inst.resumen({}).promedioActual, isNull);
    expect(inst.resumen({'Seguimiento 1': 2.0, 'Seguimiento 2': 3.0}).necesario,
        near((3 - 0.6 - 0.9) / 0.4));
  });

  test('promedio necesario y letras', () {
    expect(c.promedioNecesario({'Corte 1': 2.0, 'Corte 2': 3.0}, 3.0), near(3.75));
    expect(c.promedioNecesario({'Corte 1': 3, 'Corte 2': 3, 'Corte 3': 3}, 3.0), isNull);
    expect(l.aRef('C'), 3.0);
    expect(l.aLetra(3.4), 'B');
    expect(l.aLetra(-1), 'F');
  });

  test('errores de validación', () {
    final malos = <void Function()>[
      () => c.aNumero(6),
      () => l.aNumero('Z'),
      () => c.conocidos({'Corte 9': 3}),
      () => Esquema(nombre: 'x', minimo: 0, maximo: 5, aprobatoria: 3, cortes: {'a': 0.5}),
      () => Esquema(nombre: 'x', minimo: 0, maximo: 5, aprobatoria: 3, cortes: {'a': 1}, componentes: {
            'a': {'p': 0.9}
          }),
      () => inst.conocidos({
            'Seguimiento 1': {'Inventado': 4}
          }),
      () => inst.resumen({
            'Seguimiento 1': {_aa: [2.0, 9.0]}
          }),
    ];
    for (final f in malos) {
      expect(f, throwsA(isA<ErrorCalificacion>()));
    }
  });

  test('serialización JSON de un esquema', () {
    for (final e in esquemasPredefinidos.values) {
      final copia = Esquema.fromJson(e.toJson());
      expect(copia.toJson(), e.toJson());
    }
  });

  group('formato como Python', () {
    test('empates exactos al par', () {
      expect(pyFixed(2.5, 0), '2');
      expect(pyFixed(3.5, 0), '4');
      expect(pyFixed(0.125, 2), '0.12');
      expect(pyFixed(0.375, 2), '0.38');
      expect(pyFixed(2.675, 2), '2.67'); // 2.675 no es exacto en binario
      expect(pyFixed(1.005, 2), '1.00');
    });
    test('suma compensada', () {
      expect(pyRound(pySum([0.25 * 5.61, 0.25 * 89.27, 0.5 * 57.85]), 2), 52.65);
      expect(pySum([0.1, 0.2, 0.3]), 0.6);
    });
    test('g y porcentaje', () {
      expect(pyG(3.0), '3');
      expect(pyG(2.5), '2.5');
      expect(pyPct(0.3), '30%');
    });
  });
}
