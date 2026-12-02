import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/actualizaciones/release_github.dart';
import '../domain/actualizaciones/servicio_actualizaciones.dart';

const _canal = MethodChannel('studysmart/acciones');
const _api = 'https://api.github.com/repos/OpTicXit/StudySmart-Mobile/releases/latest';
const urlVersiones = 'https://github.com/OpTicXit/StudySmart-Mobile/releases';

/// La variante con la que se compiló la app ("play" o "github").
bool get esVarianteGithub => appFlavor == 'github';

Future<(String, String)> _version() async {
  final i = await PackageInfo.fromPlatform();
  return (i.version, i.buildNumber);
}

/// Variante "play": actualización dentro de la app de Google Play (StudySmart sigue sin internet).
class ActualizacionesPlay implements ServicioActualizaciones {
  @override
  Future<(String, String)> versionActual() => _version();

  @override
  Future<EstadoActualizacion> buscar() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      return EstadoActualizacion(
        disponible: info.updateAvailability == UpdateAvailability.updateAvailable,
        origen: OrigenActualizacion.play,
      );
    } on PlatformException {
      return const EstadoActualizacion(disponible: false, origen: OrigenActualizacion.ninguno);
    }
  }

  @override
  Future<bool> actualizarConPlay() async {
    try {
      return await InAppUpdate.performImmediateUpdate() == AppUpdateResult.success;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<ResultadoInstalacion> descargarEInstalar(EstadoActualizacion e, {void Function(double)? progreso}) async =>
      ResultadoInstalacion.error;

  @override
  Future<void> abrirPaginaVersiones() => launchUrl(Uri.parse(urlVersiones), mode: LaunchMode.externalApplication);
}

/// Variante "github": busca la última versión en GitHub Releases, descarga el APK y abre el
/// instalador de Android. Solo se conecta a github.com; no envía datos del teléfono.
class ActualizacionesGithub implements ServicioActualizaciones {
  final _http = HttpClient()..userAgent = 'StudySmart-actualizador';

  @override
  Future<(String, String)> versionActual() => _version();

  @override
  Future<EstadoActualizacion> buscar() async {
    try {
      final req = await _http.getUrl(Uri.parse(_api));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return const EstadoActualizacion(disponible: false, origen: OrigenActualizacion.github);
      }
      final r = leerRelease(jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, Object?>);
      final (actual, _) = await versionActual();
      return EstadoActualizacion(
        disponible: r != null && hayVersionNueva(r, actual),
        origen: OrigenActualizacion.github,
        version: r?.version,
        notas: r?.notas,
        tamano: r?.tamano,
        urlApk: r?.urlApk,
      );
    } on Object {
      return const EstadoActualizacion(disponible: false, origen: OrigenActualizacion.github);
    }
  }

  @override
  Future<bool> actualizarConPlay() async => false;

  @override
  Future<ResultadoInstalacion> descargarEInstalar(EstadoActualizacion e, {void Function(double)? progreso}) async {
    final url = e.urlApk;
    if (url == null) return ResultadoInstalacion.error;
    try {
      final carpeta = Directory('${(await getTemporaryDirectory()).path}/actualizacion');
      if (await carpeta.exists()) await carpeta.delete(recursive: true);
      await carpeta.create(recursive: true);
      final archivo = File('${carpeta.path}/studysmart-${e.version}.apk');
      final res = await (await _http.getUrl(Uri.parse(url))).close();
      if (res.statusCode != 200) return ResultadoInstalacion.error;
      final total = res.contentLength > 0 ? res.contentLength : (e.tamano ?? 0);
      final salida = archivo.openWrite();
      var recibido = 0;
      await for (final trozo in res) {
        salida.add(trozo);
        recibido += trozo.length;
        if (total > 0) progreso?.call((recibido / total).clamp(0, 1));
      }
      await salida.close();
      final r = await _canal.invokeMethod<String>('instalarActualizacion', {'ruta': archivo.path});
      return switch (r) {
        'ok' => ResultadoInstalacion.iniciada,
        'permiso' => ResultadoInstalacion.faltaPermiso,
        'firma' => ResultadoInstalacion.firmaDistinta,
        _ => ResultadoInstalacion.error,
      };
    } on Object {
      return ResultadoInstalacion.error;
    }
  }

  @override
  Future<void> abrirPaginaVersiones() => launchUrl(Uri.parse(urlVersiones), mode: LaunchMode.externalApplication);
}
