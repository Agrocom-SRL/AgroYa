package com.agrocom.agroya

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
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
        // Ajustes de los avisos que ningún plugin cubre: los ajustes de un
        // canal, si el usuario lo silenció y el permiso de pantalla completa
        // (Android 14+). Lo usan `lib/nucleo/notificaciones` y el aviso de
        // permisos del Inicio del operador.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.agrocom.agroya/avisos")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "abrirCanal" -> {
                        abrirCanal(llamada.arguments as String)
                        resultado.success(null)
                    }
                    "canalSilenciado" ->
                        resultado.success(canalSilenciado(llamada.arguments as String))
                    "pantallaCompletaPermitida" ->
                        resultado.success(pantallaCompletaPermitida())
                    "abrirPantallaCompleta" -> {
                        abrirPantallaCompleta()
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }
        // Autocompletado del código de WhatsApp (ADR 0045).
        WhatsappCodigoCanal.registrar(flutterEngine.dartExecutor.binaryMessenger, this)
    }

    private fun abrirCanal(canal: String) {
        val intent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            .putExtra(Settings.EXTRA_CHANNEL_ID, canal)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    // Silenciado: el canal existe y su importancia es «ninguna». Sin canal o
    // en Android sin canales, no está silenciado.
    private fun canalSilenciado(canal: String): Boolean {
        val gestor = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val c = gestor.getNotificationChannel(canal) ?: return false
        return c.importance == NotificationManager.IMPORTANCE_NONE
    }

    // Hasta Android 13 el permiso se concede al instalar; desde Android 14 el
    // usuario puede retirarlo.
    private fun pantallaCompletaPermitida(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val gestor = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return gestor.canUseFullScreenIntent()
    }

    private fun abrirPantallaCompleta() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                .setData(Uri.parse("package:$packageName"))
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.parse("package:$packageName"))
        }
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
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
