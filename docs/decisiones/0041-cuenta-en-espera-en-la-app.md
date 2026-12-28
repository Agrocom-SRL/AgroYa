# ADR 0041 — Cuenta «en espera» en la app: entrar siempre, bloquear solo lo que el servidor dice

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0066 de `agroya-web` (cuenta «en espera», recordatorio de documentos y estado de cuenta en vivo; contrato en `docs/api/openapi.yaml`, `GET /api/cuenta/mis-datos` y el esquema `CuentaEnEspera`), con los avisos de cuenta del ADR 0072 · **Se apoya en:** ADR 0046 de la API (aprobar sin documentos), ADR 0039 (registro) y el invariante «el servidor decide»

## Contexto

La oficina puede aprobar una cuenta sin todos sus documentos y un administrador puede ponerla «en espera». La app debe dejar entrar a la persona, explicarle qué no puede hacer y llevarla a completar lo que falta, sin replicar la regla.

## Decisión

1. **Entrar no exige documentos completos.** Cliente y operador llegan al Inicio aunque falten documentos.
2. **La app no decide.** Lee `en_espera`, `permisos.puede_publicar`, `permisos.recibe_solicitudes` y `documentos_faltantes` de `GET /api/cuenta/mis-datos` (`lib/nucleo/cuenta/estado/` (compartido por las dos apps)) y solo habilita o deshabilita. Sin dato, no bloquea: si la cuenta no puede, el servidor responde `403 cuenta_en_espera`.
3. **Estado en vivo, con o sin socket** (enmienda del 2026-12-28). El socket es una mejora, nunca el único camino: `BusDeCambios.cuentaActualizada` se publica con el evento `cuenta.actualizada` (canal `private-usuario.{id}`), con un push de la cuenta (al llegar y al tocarlo) y con un aviso nuevo de la cuenta en la bandeja, aunque ya se haya presentado o leído. `EstadoCuentaCubit` relee `mis-datos` con esa señal, al volver a primer plano y cuando el socket reconecta o conecta tarde. Mientras la cuenta no está aprobada relee además con cada vuelta de la consulta periódica (`BusDeCambios.consultaPeriodica`), sin temporizador propio; la cuenta aprobada no paga esa lectura. Las señales cercanas (300 ms) son una sola lectura y una respuesta vieja no pisa a una más nueva. Ninguna señal trae el motivo.
   - Qué aviso es «de la cuenta» lo dice una sola regla, `avisoCambiaLaCuenta` (`lib/nucleo/notificaciones/domain/aviso_de_cuenta.dart`): por el recurso (todo lo que no es una solicitud, una oferta, un trabajo, un reclamo o un ticket) o por la categoría `cuenta`, no por una lista de tipos, para que un tipo nuevo del servidor también haga releer.
   - El Perfil, «Mis datos», «Mis drones», las ofertas recibidas y el mercado del operador releen en silencio con la misma señal.
4. **Inicio.** Un aviso («Tu cuenta está en espera», el motivo del administrador y lo que falta subir) con el acceso directo «Subir documentos»; el botón «Publicar solicitud» queda inactivo y explica por qué.
5. **`siguiente_paso: inicio`.** La subida de selfie y documento (`PUT /api/verificacion/selfie|documento`) y de documentos del proveedor (`POST /api/proveedores/documentos`) responde `inicio` cuando no queda nada por subir (ADR 0066, punto 8). La app lo mapea como paso terminal, sin caer a «en revisión»: la pantalla de verificación del cliente y la de documentos del operador (`DocumentosCubit.terminado`) vuelven al Inicio.
6. **`403 cuenta_en_espera` al publicar.** Si el servidor rechaza la publicación por la cuenta en espera, la app muestra su propio texto (`publicarCuentaEnEspera`) en lugar de un error genérico.
7. **Textos** solo en `app_es.arb`.

## Consecuencias

- Cliente: aviso y bloqueo del botón en el Inicio.
- Operador (enmienda): el dominio, el cubit y el aviso viven en `lib/nucleo/cuenta/estado/` y el operador los reutiliza. `ShellOperador` lee `GET /api/cuenta/mis-datos` y relee con `cuenta.actualizada` y al volver a primer plano. Su Inicio es el mapa de solicitudes: con `permisos.recibe_solicitudes` falso, o con `403 cuenta_en_espera` al listar, muestra en lugar de la lista el aviso con el motivo, lo que falta y «Subir documentos» (`MercadoEnEspera`). Una cuenta que recibe solicitudes pero tiene documentos por subir ve el aviso sobre el mapa. El `403 cuenta_en_espera` al ofertar muestra «Tu cuenta está en espera. Motivo: …» (`OfertarCubit`) y no el error genérico. Sin dato del servidor no se bloquea nada.
- El modo demo usa `EstadoCuentaDemo`: el usuario `demo.espera` entra con la cuenta en espera y el resto del demo no cambia. El demo del operador no tiene ingreso: se elige con `--dart-define=USUARIO_DEMO=demo.espera`.
