# ADR 0040 — Cuenta «en espera» en la app: entrar siempre, bloquear solo lo que el servidor dice

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0066 de `agroya-web` (cuenta «en espera», recordatorio de documentos y estado de cuenta en vivo; contrato en `docs/api/openapi.yaml`, `GET /api/cuenta/mis-datos` y el esquema `CuentaEnEspera`), con los avisos de cuenta del ADR 0072 · **Se apoya en:** ADR 0046 de la API (aprobar sin documentos), ADR 0039 (registro) y el invariante «el servidor decide»

## Contexto

La oficina puede aprobar una cuenta sin todos sus documentos y un administrador puede ponerla «en espera». La app debe dejar entrar a la persona, explicarle qué no puede hacer y llevarla a completar lo que falta, sin replicar la regla.

## Decisión

1. **Entrar no exige documentos completos.** Cliente y operador llegan al Inicio aunque falten documentos.
2. **La app no decide.** Lee `en_espera`, `permisos.puede_publicar`, `permisos.recibe_solicitudes` y `documentos_faltantes` de `GET /api/cuenta/mis-datos` (`lib/cliente/cuenta/estado/`) y solo habilita o deshabilita. Sin dato, no bloquea: si la cuenta no puede, el servidor responde `403 cuenta_en_espera`.
3. **Estado en vivo.** El evento `cuenta.actualizada` (canal `private-usuario.{id}`) llega por el `PuenteSocket` al `BusDeCambios`; `EstadoCuentaCubit` relee `mis-datos` con él y al volver a primer plano. El evento no trae el motivo.
4. **Inicio.** Un aviso («Tu cuenta está en espera», el motivo del administrador y lo que falta subir) con el acceso directo «Subir documentos»; el botón «Publicar solicitud» queda inactivo y explica por qué.
5. **Textos** solo en `app_es.arb`.

## Consecuencias

- Cliente: aviso y bloqueo del botón en el Inicio. Operador: queda pendiente en este PR (ver su descripción).
- El modo demo usa `EstadoCuentaDemo`.
