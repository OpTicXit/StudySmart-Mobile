enum OrigenActualizacion { play, github, ninguno }

class EstadoActualizacion {
  const EstadoActualizacion({
    required this.disponible,
    required this.origen,
    this.version,
    this.notas,
    this.tamano,
    this.urlApk,
  });
  final bool disponible;
  final OrigenActualizacion origen;
  final String? version;
  final String? notas;
  final int? tamano;
  final String? urlApk;
}

/// Resultado de instalar una actualización descargada (variante GitHub).
enum ResultadoInstalacion { iniciada, faltaPermiso, firmaDistinta, error }

abstract class ServicioActualizaciones {
  /// (nombre, compilación), p. ej. ("1.1.0", "10100").
  Future<(String, String)> versionActual();
  Future<EstadoActualizacion> buscar();

  /// Google Play: actualización dentro de la app.
  Future<bool> actualizarConPlay();

  /// GitHub: descarga el APK (progreso 0-1) y abre el instalador de Android.
  Future<ResultadoInstalacion> descargarEInstalar(EstadoActualizacion e, {void Function(double)? progreso});

  Future<void> abrirPaginaVersiones();
}
