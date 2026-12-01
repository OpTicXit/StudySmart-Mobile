import 'dart:typed_data';

/// Formato numérico idéntico al de Python (`f"{x:.2f}"`, `round(x, 3)`, `f"{x:g}"`).
///
/// Dart redondea los empates exactos hacia arriba (2.5 -> "3") y Python al par
/// (2.5 -> "2"). Los textos de las recomendaciones deben coincidir con la
/// versión de escritorio, así que aquí se corrige ese caso.
String pyFixed(num valor, int decimales) {
  final x = valor.toDouble();
  if (x.isNaN || x.isInfinite) return x.toString();
  final normal = x.toStringAsFixed(decimales);
  final empate = _empateExacto(x.abs(), decimales);
  if (empate == null) return _sinMenosCero(normal);
  // q = parte entera de |x| * 10^decimales; en un empate exacto Python elige el par.
  final q = empate.isEven ? empate : empate + BigInt.one;
  var s = q.toString();
  if (decimales > 0) {
    s = s.padLeft(decimales + 1, '0');
    s = '${s.substring(0, s.length - decimales)}.${s.substring(s.length - decimales)}';
  }
  return _sinMenosCero(x < 0 ? '-$s' : s);
}

String _sinMenosCero(String s) {
  // Python conserva "-0.00"; Dart también. Se deja igual por fidelidad.
  return s;
}

/// Si |x| * 10^n tiene parte fraccionaria exactamente 0.5, devuelve su parte entera.
BigInt? _empateExacto(double x, int n) {
  // Sin getUint64 ni desplazamientos de más de 32 bits, para que funcione también en web.
  final bd = ByteData(8)..setFloat64(0, x);
  final hi = bd.getUint32(0), lo = bd.getUint32(4);
  final expBits = (hi >> 20) & 0x7FF;
  var mant = (hi & 0xFFFFF) * 4294967296 + lo;
  int exp;
  if (expBits == 0) {
    exp = -1074;
  } else {
    mant += 4503599627370496; // 2^52, bit implícito
    exp = expBits - 1075;
  }
  if (exp >= 0) return null; // entero: no hay fracción
  final num = BigInt.from(mant) * BigInt.from(10).pow(n);
  final den = BigInt.one << (-exp);
  final resto = num % den;
  if (resto * BigInt.two == den) return num ~/ den;
  return null;
}

/// `round(x, n)` de Python.
double pyRound(num x, int n) => double.parse(pyFixed(x, n));

/// `f"{x:.0%}"` de Python.
String pyPct(num x, [int decimales = 0]) => '${pyFixed(x * 100, decimales)}%';

/// `f"{x:g}"` de Python para los valores típicos de una escala (3.0 -> "3", 2.5 -> "2.5").
String pyG(num x) {
  final d = x.toDouble();
  if (d == d.roundToDouble() && d.abs() < 1e16) return d.toInt().toString();
  var s = d.toStringAsPrecision(6);
  if (s.contains('e')) return s;
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

/// `sum()` de Python (3.12+) para floats: suma compensada de Neumaier.
/// Con la suma simple, 0.25*5.61 + 0.25*89.27 + 0.5*57.85 da 52.644999… y se
/// redondea a 52.64; Python da 52.645 -> 52.65.
double pySum(Iterable<double> valores) {
  var s = 0.0, c = 0.0;
  for (final x in valores) {
    final t = s + x;
    if (s.abs() >= x.abs()) {
      c += (s - t) + x;
    } else {
      c += (x - t) + s;
    }
    s = t;
  }
  if (c != 0 && c.isFinite) s += c;
  return s;
}
