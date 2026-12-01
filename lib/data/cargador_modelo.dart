import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/riesgo/modelo_riesgo.dart';

const rutaMeta = 'assets/modelo/meta.json';
const rutaBosques = 'assets/modelo/bosques.bin.gz';

/// Construye el modelo a partir del JSON de metadatos y del binario comprimido.
ModeloRiesgo modeloDesdeBytes(String metaJson, Uint8List bosquesGz) {
  final meta = jsonDecode(metaJson) as Map<String, dynamic>;
  final crudo = Uint8List.fromList(const GZipDecoder().decodeBytes(bosquesGz));
  return ModeloRiesgo.desde(meta, Bosque.leerTodos(crudo));
}

/// Carga el modelo empaquetado en la app (100 % offline).
Future<ModeloRiesgo> cargarModelo([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  final meta = await b.loadString(rutaMeta);
  final gz = await b.load(rutaBosques);
  final bytes = gz.buffer.asUint8List(gz.offsetInBytes, gz.lengthInBytes);
  // Se procesa fuera del hilo de la interfaz (en web corre en el mismo hilo).
  return compute(_procesar, (meta, bytes));
}

ModeloRiesgo _procesar((String, Uint8List) datos) => modeloDesdeBytes(datos.$1, datos.$2);
