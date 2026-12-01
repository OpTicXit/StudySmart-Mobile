import 'package:flutter_test/flutter_test.dart';
import 'package:studysmart/domain/calificacion/edicion_notas.dart';
import 'package:studysmart/domain/calificacion/esquemas_predefinidos.dart';

void main() {
  final inst = esquemasPredefinidos[esquemaPorDefecto]!;
  final simple = esquemasPredefinidos['0-5 (3 cortes 30/30/40)']!;
  const s1 = 'Seguimiento 1', aa = 'Actividades académicas', lp = 'Lectura previa';

  test('por defecto los cortes con componentes van en modo detallado', () {
    expect(modoTotal(inst, {}, s1), isFalse);
    expect(modoTotal(simple, {}, 'Corte 1'), isTrue);
    expect(valoresComponente({}, s1, aa), [null, null]);
    expect(valoresComponente({}, s1, lp), [null]);
  });

  test('editar componentes respeta el cálculo de Python', () {
    var n = fijarNotaComponente({}, s1, lp, 0, 4.0);
    n = fijarNotaComponente(n, s1, 'Competencias específicas', 0, 3.0);
    n = fijarNotaComponente(n, s1, aa, 0, 2.0);
    n = fijarNotaComponente(n, s1, aa, 1, 2.0);
    expect(inst.conocidos(n)[s1], closeTo(1.2 + 1.05 + 0.7, 1e-9));
    n = fijarCantidad(n, s1, aa, 3);
    expect(valoresComponente(n, s1, aa), [2.0, 2.0, null]);
    expect(inst.resumen(n, corte: s1).pendientes, 1);
    n = fijarCantidad(n, s1, aa, 1);
    expect(valoresComponente(n, s1, aa), [2.0]);
  });

  test('modo total con y sin nota', () {
    var n = fijarModoTotal(inst, {}, s1, true);
    expect(modoTotal(inst, n, s1), isTrue);
    expect(inst.resumen(n).necesario, closeTo(3.0, 1e-9)); // todo pendiente
    n = fijarTotal(n, s1, 2.0);
    expect(inst.resumen(n, corte: s1).promedioActual, 2.0);
    n = fijarModoTotal(inst, n, s1, false);
    expect(modoTotal(inst, n, s1), isFalse);
    expect(n.containsKey(s1), isFalse);
  });
}
