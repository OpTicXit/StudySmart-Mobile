import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Un Random Forest exportado desde scikit-learn con `tools/exportar_modelo.py`.
///
/// Cada árbol se guarda en preorden: el hijo izquierdo del nodo i es i + 1.
/// La predicción es el promedio de las hojas (proporción de "riesgo" en los
/// clasificadores, nota en los regresores), igual que en scikit-learn.
class Bosque {
  Bosque(this.nombre, this.clasificador, this._raices, this._feature, this._valor, this._derecho);

  final String nombre;
  final bool clasificador;
  final Int32List _raices;
  final Int16List _feature;
  final Float64List _valor; // umbral en nodos internos, valor en hojas
  final Int32List _derecho;

  int get arboles => _raices.length;

  /// `x` debe venir ya en float32, como lo convierte scikit-learn antes de recorrer los árboles.
  double predecir(Float32List x) {
    var suma = 0.0;
    for (var t = 0; t < _raices.length; t++) {
      final r = _raices[t];
      var i = r;
      var f = _feature[i];
      while (f >= 0) {
        i = x[f] <= _valor[i] ? i + 1 : r + _derecho[i];
        f = _feature[i];
      }
      suma += _valor[i];
    }
    return suma / _raices.length;
  }

  /// Lee todos los bosques del archivo binario (ya descomprimido).
  static Map<String, Bosque> leerTodos(Uint8List bytes) {
    final bd = ByteData.sublistView(bytes);
    var o = 0;
    if (utf8.decode(bytes.sublist(0, 4)) != 'SSRF') {
      throw const FormatException('bosques.bin no es un archivo de StudySmart');
    }
    o = 4;
    final version = bd.getUint32(o, Endian.little);
    if (version != 1) throw FormatException('Versión de bosques no soportada: $version');
    final nBosques = bd.getUint32(o + 4, Endian.little);
    o += 8;
    final out = <String, Bosque>{};
    for (var b = 0; b < nBosques; b++) {
      final ln = bd.getUint8(o);
      final nombre = utf8.decode(bytes.sublist(o + 1, o + 1 + ln));
      o += 1 + ln;
      final clasif = bd.getUint8(o) == 0;
      final nArboles = bd.getUint32(o + 1, Endian.little);
      o += 5;
      // primera pasada: contar nodos para reservar memoria
      var p = o, total = 0;
      final tamanos = Int32List(nArboles);
      for (var t = 0; t < nArboles; t++) {
        final n = bd.getUint32(p, Endian.little);
        p += 4;
        tamanos[t] = n;
        total += n;
        for (var i = 0; i < n; i++) {
          final f = bd.getInt16(p, Endian.little);
          p += f >= 0 ? 14 : 10;
        }
      }
      final raices = Int32List(nArboles);
      final feature = Int16List(total);
      final valor = Float64List(total);
      final derecho = Int32List(total);
      var k = 0;
      for (var t = 0; t < nArboles; t++) {
        o += 4;
        raices[t] = k;
        for (var i = 0; i < tamanos[t]; i++, k++) {
          final f = bd.getInt16(o, Endian.little);
          feature[k] = f;
          valor[k] = bd.getFloat64(o + 2, Endian.little);
          if (f >= 0) {
            derecho[k] = bd.getUint32(o + 10, Endian.little); // relativo a la raíz del árbol
            o += 14;
          } else {
            o += 10;
          }
        }
      }
      out[nombre] = Bosque(nombre, clasif, raices, feature, valor, derecho);
    }
    return out;
  }
}

/// K-Means con imputación por mediana y estandarización (pipeline de scikit-learn).
class KMeansHabitos {
  KMeansHabitos(this.medianas, this.media, this.escala, this.centroides);

  factory KMeansHabitos.fromJson(Map<String, dynamic> j) => KMeansHabitos(
        _dbl(j['medianas']),
        _dbl(j['media']),
        _dbl(j['escala']),
        [for (final c in j['centroides'] as List) _dbl(c)],
      );

  final List<double> medianas, media, escala;
  final List<List<double>> centroides;

  /// `valores` en el orden de HABITOS; null = sin dato (se imputa con la mediana).
  int cluster(List<double?> valores) {
    var mejor = 0;
    var dMejor = double.infinity;
    final z = [
      for (var i = 0; i < valores.length; i++) ((valores[i] ?? medianas[i]) - media[i]) / escala[i],
    ];
    for (var c = 0; c < centroides.length; c++) {
      var d = 0.0;
      for (var i = 0; i < z.length; i++) {
        final t = z[i] - centroides[c][i];
        d += t * t;
      }
      if (d < dMejor) {
        dMejor = d;
        mejor = c;
      }
    }
    return mejor;
  }
}

List<double> _dbl(Object? l) => [for (final x in l as List) (x as num).toDouble()];

/// Modelo de una etapa del semestre (0, 1 o 2 cortes conocidos).
class EtapaModelo {
  EtapaModelo({
    required this.etapa,
    required this.features,
    required this.columnasNum,
    required this.imputerNum,
    required this.categorias,
    required this.km,
    required this.kmCategorias,
    required this.importancia,
    required this.siguiente,
    required this.clf,
    required this.regFinal,
    required this.regSiguiente,
  });

  final int etapa;
  final List<String> features;
  final List<String> columnasNum;
  final List<double> imputerNum;
  final Map<String, List<String>> categorias; // asignatura, jornada
  final KMeansHabitos km;
  final List<int> kmCategorias;
  final Map<String, double> importancia;
  final String? siguiente;
  final Bosque clf;
  final Bosque regFinal;
  final Bosque? regSiguiente;

  /// Construye el vector de entrada del bosque a partir de una fila de features.
  /// `fila`: nombre -> número (num), texto (categorías) o null (sin dato).
  Float32List vector(Map<String, Object?> fila, List<String> habitos) {
    final largo = columnasNum.length +
        categorias.values.fold<int>(0, (a, l) => a + l.length) +
        kmCategorias.length;
    final x = Float32List(largo);
    var k = 0;
    for (var i = 0; i < columnasNum.length; i++) {
      final v = fila[columnasNum[i]];
      x[k++] = v is num ? v.toDouble() : imputerNum[i];
    }
    for (final e in categorias.entries) {
      final v = fila[e.key];
      for (final cat in e.value) {
        x[k++] = (v is String && v == cat) ? 1.0 : 0.0;
      }
    }
    final cl = km.cluster([
      for (final h in habitos) fila[h] is num ? (fila[h] as num).toDouble() : null,
    ]);
    for (final c in kmCategorias) {
      x[k++] = c == cl ? 1.0 : 0.0;
    }
    return x;
  }
}

/// Paquete completo: lo que en Python es `models/modelo_riesgo.joblib`.
class ModeloRiesgo {
  ModeloRiesgo({
    required this.umbralProb,
    required this.accionables,
    required this.refMediana,
    required this.refStd,
    required this.nombresClusters,
    required this.habitos,
    required this.kmeans,
    required this.etapas,
  });

  final double umbralProb;
  final List<String> accionables;
  final Map<String, double> refMediana, refStd;
  final Map<int, String> nombresClusters;
  final List<String> habitos;
  final KMeansHabitos kmeans;
  final List<EtapaModelo> etapas;

  factory ModeloRiesgo.desde(Map<String, dynamic> meta, Map<String, Bosque> bosques) {
    Map<String, double> m(Object? o) =>
        {for (final e in (o as Map).entries) e.key as String: (e.value as num).toDouble()};
    final etapas = <EtapaModelo>[];
    for (final e in meta['etapas'] as List) {
      final b = e['bosques'] as Map;
      etapas.add(EtapaModelo(
        etapa: e['etapa'] as int,
        features: List<String>.from(e['features'] as List),
        columnasNum: List<String>.from(e['num'] as List),
        imputerNum: _dbl(e['imputer_num']),
        categorias: {
          for (final c in (e['cat'] as Map).entries)
            c.key as String: List<String>.from(c.value as List),
        },
        km: KMeansHabitos.fromJson(e['km'] as Map<String, dynamic>),
        kmCategorias: List<int>.from(e['km_categorias'] as List),
        importancia: m(e['importancia']),
        siguiente: e['siguiente'] as String?,
        clf: bosques[b['clf']]!,
        regFinal: bosques[b['reg_final']]!,
        regSiguiente: b['reg_siguiente'] == null ? null : bosques[b['reg_siguiente']]!,
      ));
    }
    etapas.sort((a, b) => a.etapa.compareTo(b.etapa));
    final ref = meta['ref_train'] as Map;
    return ModeloRiesgo(
      umbralProb: (meta['umbral_prob'] as num).toDouble(),
      accionables: List<String>.from(meta['accionables'] as List),
      refMediana: m(ref['median']),
      refStd: m(ref['std']),
      nombresClusters: {
        for (final e in (meta['nombres_clusters'] as Map).entries)
          int.parse(e.key as String): e.value as String,
      },
      habitos: List<String>.from(meta['habitos'] as List),
      kmeans: KMeansHabitos.fromJson(meta['kmeans'] as Map<String, dynamic>),
      etapas: etapas,
    );
  }

  /// Número de etapas disponibles (la última se usa con 2 o más cortes).
  int get maxEtapa => etapas.length - 1;

  int etapaPara(int cortesConocidos) => math.min(cortesConocidos, maxEtapa);
}
