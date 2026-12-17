# ADR 0039 — Verificación del celular por WhatsApp «a la inversa» al registrarse

**Estado:** Reemplazada por el ADR 0045 y, en lo que toca a WhatsApp, por el ADR 0048 (el servidor envía el código a la persona por WhatsApp con una plantilla de autenticación; ya no hay verificación «a la inversa», sondeo ni «Enviar por WhatsApp»); lo que sigue describe la decisión original · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0071 de `agroya-web` (contrato en `docs/api/openapi.yaml`, sección `Seguridad`) · **Completa:** ADR 0024 (registro y acceso) y el punto de «código por SMS o WhatsApp» del ADR 0046 de `agroya-web`.

## Contexto

Un teléfono único no prueba que quien se registra sea su dueño. Enviar un código por SMS o por la API de WhatsApp Business cuesta por mensaje. El ADR 0071 de `agroya-web` lo resuelve al revés: la persona envía el código por WhatsApp al número de la empresa y WhatsApp autentica al remitente. Recibir ese mensaje no tiene costo para la empresa; la respuesta de confirmación que puede enviar el servidor es un mensaje de servicio que Meta cobra por encima de 1.000 al mes desde el 1/10/2026, y es opcional (ADR 0071 de `agroya-web`, «Enmienda 2026-12-10: costos»). La app no depende de esa respuesta: solo muestra el código, abre WhatsApp y sondea; el servidor decide. Para la persona, enviar el mensaje es un WhatsApp normal.

## Decisión

1. **El registro empieza por el celular y se verifica antes de crear la cuenta.** En las dos apps el primer paso es «¿Cuál es tu celular?» (8 dígitos; se antepone `+591`, o se respeta un número con `+`; la regla final es del servidor) y después «Verifica tu número». Sin verificación no se pasa al resto del registro.
2. **Pantalla «Verifica tu número»** (`lib/nucleo/auth/cuenta/presentation/verificacion_whatsapp_vista.dart`, compartida): el código de 6 dígitos en grande, el botón principal «Enviar por WhatsApp» (abre `enlace_whatsapp` con `url_launcher` en aplicación externa), el contador de vencimiento (10 minutos) y el estado. Si WhatsApp no se puede abrir, avisa y ofrece copiar el código y el `numero_empresa`. Si el código vence, ofrece «Generar otro código»; también se puede cambiar el número.
3. **Sondeo cada 3 s** (`VerificacionWhatsappCubit`) con `GET /api/registro/telefono/{id}` mientras la pantalla está visible. Se pausa con la app en segundo plano y se consulta de inmediato al volver (`WidgetsBindingObserver`), que es cuando la persona regresa de WhatsApp. Un `429` en el sondeo espera lo que diga `Retry-After`; un `429` o `503 canal_no_disponible` al iniciar se muestran con una salida clara. Un `404` se trata como vencida.
4. **El token vive solo en memoria.** Al quedar `verificada`, el sondeo entrega `token_de_verificacion` una sola vez; la app lo guarda en el estado de la pantalla de registro (nunca en disco, logs ni reportes) y lo envía en `POST /api/clientes/registro` o `/api/proveedores/registro`. El teléfono sale del token: el resto del registro no lo vuelve a pedir y lo muestra como «Celular verificado». Ante `422 token_de_verificacion_invalido` o `verificacion_de_telefono_requerida` el registro vuelve al paso de verificación con un aviso.
5. **Login con celular.** El campo de usuario acepta también el celular («Usuario o celular»); el servidor solo lo admite si está verificado.
6. **Cuentas existentes.** Con `telefono_verificado == false`, Mi cuenta muestra la fila del teléfono pendiente y abre el mismo flujo con sesión (`POST` y `GET /api/cuenta/telefono/verificacion/whatsapp`), sin token. Tras iniciar sesión, un aviso breve («Verificar») aparece una vez por sesión. Nada se bloquea. El código por SMS o WhatsApp Business del ADR 0046 queda como alternativa si el canal de WhatsApp no está disponible.
7. **Demo y pruebas.** `CuentaSeguridadDemo` simula la verificación (pendiente y luego verificada) sin red.

## Alternativas descartadas

- **Verificar después de crear la cuenta.** Deja cuentas con teléfonos ajenos; el dueño decidió verificar antes.
- **Código por SMS o por API de WhatsApp.** Cuesta por mensaje y exige plantillas aprobadas.
- **Guardar el token en el dispositivo.** Dura 30 minutos y se gasta en el registro; si se pierde, se verifica de nuevo.

## Consecuencias

- La API enciende `VERIFICACION_TELEFONO_OBLIGATORIA` al publicar esta versión de la app; hasta entonces el registro sin token sigue funcionando para la app publicada.
- La app ya no llama «verificado» a un teléfono que el servidor no marcó como tal; muestra lo que dice `telefono_verificado`.
