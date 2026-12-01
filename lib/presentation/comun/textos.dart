import '../../core/formato.dart';
import '../../domain/calificacion/esquema.dart';

/// Nota formateada en la escala (letra si el esquema usa letras).
String fmtNota(Esquema esq, double? v) {
  if (v == null) return '—';
  return esq.usaLetras ? (esq.aLetra(v) ?? '—') : pyFixed(v, 2);
}

/// Igual que `texto_necesario` de la app de escritorio.
String textoNecesario(Esquema esq, double? nec) {
  if (nec == null) return 'Completo';
  if (nec <= esq.minimo) return 'Ya está asegurado';
  if (nec > esq.maximo) return 'Ya no alcanza';
  return 'Necesitas ${fmtNota(esq, nec)}';
}

enum Tono { ok, info, aviso, mal }

class EstadoMeta {
  const EstadoMeta(this.tono, this.etiqueta, this.valor, this.texto);
  final Tono tono;
  final String etiqueta;
  final String valor;
  final String texto;
}

/// Port de `bloque_resultado`: qué decirle al estudiante según lo que necesita.
EstadoMeta estadoMeta(Esquema esq, Resumen r, String alcance) {
  final nec = r.necesario, prom = r.promedioActual;
  final ap = pyG(esq.aprobatoria);
  if (nec == null) {
    final ok = (prom ?? 0) >= esq.aprobatoria;
    return EstadoMeta(ok ? Tono.ok : Tono.mal, 'Estado', fmtNota(esq, prom),
        '$alcance terminado: ${ok ? 'aprobado' : 'no aprobado'} (se aprueba con $ap).');
  }
  if (nec <= esq.minimo) {
    return EstadoMeta(Tono.ok, 'Estado', 'Asegurado', 'Con lo que llevas ya tienes $ap en ${alcance.toLowerCase()}.');
  }
  if (nec > esq.maximo) {
    return EstadoMeta(Tono.mal, 'Estado', 'No alcanza',
        'Aunque saques ${pyG(esq.maximo)} en todo lo pendiente no llegas a $ap en ${alcance.toLowerCase()}.');
  }
  return EstadoMeta(nec > esq.aprobatoria ? Tono.aviso : Tono.info, 'Necesitas', fmtNota(esq, nec),
      'en cada nota pendiente para llegar a $ap en ${alcance.toLowerCase()}.');
}
