import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/actualizaciones.dart';
import 'data/repositorios_hive.dart';
import 'domain/actualizaciones/novedades.dart';
import 'presentation/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final almacen = await AlmacenLocal.abrir();
  runApp(ProviderScope(
    overrides: [
      repoMateriasProvider.overrideWithValue(almacen.materias),
      repoAjustesProvider.overrideWithValue(almacen.ajustes),
      servicioActualizacionesProvider.overrideWithValue(esVarianteGithub ? ActualizacionesGithub() : ActualizacionesPlay()),
      novedadesProvider.overrideWith((ref) async => [
            for (final j in jsonDecode(await rootBundle.loadString('assets/novedades.json')) as List<Object?>)
              Novedad.fromJson(j! as Map<String, Object?>),
          ]),
    ],
    child: const StudySmartApp(),
  ));
}
