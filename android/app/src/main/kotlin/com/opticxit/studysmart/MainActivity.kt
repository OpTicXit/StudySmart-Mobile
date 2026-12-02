package com.opticxit.studysmart

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "studysmart/acciones").setMethodCallHandler { call, result ->
            when (call.method) {
                // Variante "github": instala la actualización descargada (la variante "play" responde "no_disponible").
                "instalarActualizacion" -> result.success(Instalador.instalar(this, call.argument<String>("ruta")!!))
                else -> result.notImplemented()
            }
        }
    }
}
