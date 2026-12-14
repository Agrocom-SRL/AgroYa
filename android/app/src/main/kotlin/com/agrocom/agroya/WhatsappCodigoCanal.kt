package com.agrocom.agroya

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

// Autocompletado del código de WhatsApp en Android (ADR 0045), con el
// mecanismo de Meta para plantillas de autenticación zero-tap y one-tap
// (sin SDK): un apretón de manos (`com.whatsapp.otp.OTP_REQUESTED`) con un
// `request_id` (UUID) antes de pedir el código, y la recepción del código en
// un receptor y una actividad declarados en el manifiesto con la acción
// `com.whatsapp.otp.OTP_RETRIEVED`. Dart invoca `iniciar` y `detener`; este
// lado invoca `codigoRecibido` con el código de 6 dígitos.
//
// El código nunca se registra en logs, preferencias ni disco: viaja del
// intent de WhatsApp al canal y no se guarda. El `request_id` vive solo en
// memoria y solo entre `iniciar` y `detener`; fuera de ese lapso se ignora
// todo intent entrante.
object WhatsappCodigoCanal {
    const val NOMBRE = "com.agrocom.agroya/whatsapp_codigo"
    private const val ACCION_PEDIDO = "com.whatsapp.otp.OTP_REQUESTED"
    private val PAQUETES_WHATSAPP = listOf("com.whatsapp", "com.whatsapp.w4b")
    private val SEIS_DIGITOS = Regex("^[0-9]{6}$")

    private var canal: MethodChannel? = null
    private var idDelApreton: String? = null

    fun registrar(mensajero: BinaryMessenger, contexto: Context) {
        val nuevo = MethodChannel(mensajero, NOMBRE)
        canal = nuevo
        nuevo.setMethodCallHandler { llamada, resultado ->
            when (llamada.method) {
                "iniciar" -> {
                    iniciar(contexto.applicationContext)
                    resultado.success(null)
                }
                "detener" -> {
                    idDelApreton = null
                    resultado.success(null)
                }
                else -> resultado.notImplemented()
            }
        }
    }

    private fun iniciar(contexto: Context) {
        val id = UUID.randomUUID().toString()
        idDelApreton = id
        val banderas = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
        // WhatsApp identifica a la app que llama por el creador de este
        // PendingIntent y lo compara con el paquete de la plantilla.
        val identidad = PendingIntent.getActivity(contexto, 0, Intent(), banderas)
        for (paquete in PAQUETES_WHATSAPP) {
            val intent = Intent(ACCION_PEDIDO)
                .setPackage(paquete)
                .putExtra("_ci_", identidad)
                .putExtra("request_id", id)
            contexto.sendBroadcast(intent)
        }
    }

    // Lo llaman el receptor y la actividad del manifiesto. Acepta el código
    // solo si el apretón de manos sigue vigente, el `request_id` coincide y
    // son exactamente 6 dígitos.
    fun entregar(intent: Intent) {
        val esperado = idDelApreton ?: return
        if (intent.getStringExtra("request_id") != esperado) return
        val codigo = intent.getStringExtra("code") ?: return
        if (!SEIS_DIGITOS.matches(codigo)) return
        canal?.invokeMethod("codigoRecibido", codigo)
    }
}

// Zero-tap: WhatsApp lo inicia al recibir la plantilla si pasa sus
// comprobaciones. Declarado `exported` porque lo exige Meta.
class WhatsappCodigoReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        WhatsappCodigoCanal.entregar(intent)
    }
}

// One-tap: WhatsApp la abre cuando la persona toca el botón del mensaje.
// Sin interfaz: entrega el código y se cierra.
class WhatsappCodigoActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WhatsappCodigoCanal.entregar(intent)
        finish()
    }
}
