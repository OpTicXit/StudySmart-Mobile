import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:studysmart/domain/actualizaciones/novedades.dart';
import 'package:studysmart/domain/actualizaciones/release_github.dart';
import 'package:studysmart/domain/entidades/ajustes.dart';
import 'package:studysmart/presentation/soporte/soporte_page.dart';

void main() {
  group('novedades', () {
    const todas = [
      Novedad(version: '1.2.0', fecha: '', cambios: ['c']),
      Novedad(version: '1.1.0', fecha: '', cambios: ['b']),
      Novedad(version: '1.0.0', fecha: '', cambios: ['a']),
    ];
    test('compara versiones', () {
      expect(compararVersiones('1.10.0', '1.9.3'), greaterThan(0));
      expect(compararVersiones('1.0.0+5', '1.0.0'), 0);
    });
    test('primera instalación y misma versión no muestran nada', () {
      expect(novedadesParaMostrar(todas, ultimaVista: null, actual: '1.2.0+9'), isEmpty);
      expect(novedadesParaMostrar(todas, ultimaVista: '1.2.0+9', actual: '1.2.0+9'), isEmpty);
    });
    test('saltar versiones muestra todas las intermedias, la más nueva primero', () {
      expect(novedadesParaMostrar(todas, ultimaVista: '1.0.0+1', actual: '1.2.0+3').map((n) => n.version),
          ['1.2.0', '1.1.0']);
    });
    test('otra compilación de la misma versión muestra la versión actual', () {
      expect(novedadesParaMostrar(todas, ultimaVista: '1.1.0+4', actual: '1.1.0+7').single.version, '1.1.0');
    });
    test('assets/novedades.json es válido y empieza por la versión del pubspec', () {
      final lista = [
        for (final j in jsonDecode(File('assets/novedades.json').readAsStringSync()) as List)
          Novedad.fromJson(Map<String, Object?>.from(j as Map)),
      ];
      final version = RegExp(r'^version: (\d+\.\d+\.\d+)', multiLine: true)
          .firstMatch(File('pubspec.yaml').readAsStringSync())!
          .group(1);
      expect(lista.first.version, version);
      expect(lista.every((n) => n.cambios.isNotEmpty), isTrue);
    });
  });

  group('release de GitHub', () {
    Map<String, Object?> release(
            {String tag = 'v1.2.0',
            bool pre = false,
            List<String> archivos = const ['studysmart-1.2.0-github.apk', 'studysmart-1.2.0-play.aab']}) =>
        {
          'tag_name': tag,
          'prerelease': pre,
          'draft': false,
          'body': 'Novedades',
          'assets': [
            for (final n in archivos) {'name': n, 'browser_download_url': 'https://github.com/x/$n', 'size': 1000},
          ],
        };
    test('encuentra el APK de la variante github', () {
      final r = leerRelease(release())!;
      expect(r.version, '1.2.0');
      expect(r.urlApk, endsWith('studysmart-1.2.0-github.apk'));
      expect(r.notas, 'Novedades');
      expect(hayVersionNueva(r, '1.1.0'), isTrue);
      expect(hayVersionNueva(r, '1.2.0'), isFalse);
    });
    test('ignora pre-releases, tags raros y versiones sin APK de github', () {
      expect(leerRelease(release(pre: true)), isNull);
      expect(leerRelease(release(tag: 'prueba-4')), isNull);
      expect(leerRelease(release(archivos: ['studysmart-1.2.0-play.apk'])), isNull);
    });
  });

  group('soporte', () {
    test('el enlace abre WhatsApp con el número y el mensaje listo', () {
      final u = enlaceWhatsApp(motivo: MotivoSoporte.escala, version: '1.1.0 (2)', escala: '0-5');
      expect(u.host, 'wa.me');
      expect(u.path, '/573024432590');
      final texto = u.queryParameters['text']!;
      expect(texto, contains('Mi escala no aparece'));
      expect(texto, contains('Versión de StudySmart: 1.1.0 (2)'));
      expect(texto, contains('Escala: 0-5'));
    });
  });

  group('ajustes', () {
    test('modo guiado y última versión vista se guardan', () {
      const a = Ajustes(modoGuiado: true, ultimaVersionVista: '1.1.0+2');
      final b = Ajustes.fromJson(a.toJson());
      expect(b.modoGuiado, isTrue);
      expect(b.ultimaVersionVista, '1.1.0+2');
      expect(Ajustes.fromJson(const {}).modoGuiado, isFalse);
    });
  });
}
