package com.agrocom.agroya

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// `local_auth` (desbloqueo con huella o rostro, ADR 0026) muestra el aviso del
// sistema como un fragmento: exige una actividad de fragmentos.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Dice si el build trae clave de Google Maps (sin ella, los mapas usan
        // el respaldo `flutter_map`). La clave no sale del lado nativo.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.agrocom.agroya/mapas")
            .setMethodCallHandler { llamada, resultado ->
                if (llamada.method == "tieneClaveGoogle") {
                    resultado.success(tieneClaveGoogle())
                } else {
                    resultado.notImplemented()
                }
            }
    }

    private fun tieneClaveGoogle(): Boolean {
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getApplicationInfo(
                packageName,
                PackageManager.ApplicationInfoFlags.of(PackageManager.GET_META_DATA.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
        }
        val clave = info.metaData?.getString("com.google.android.geo.API_KEY")
        return !clave.isNullOrBlank()
    }
}
