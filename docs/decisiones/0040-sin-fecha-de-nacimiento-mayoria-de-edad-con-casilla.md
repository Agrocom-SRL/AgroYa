# ADR 0040 — Sin fecha de nacimiento: mayoría de edad con casilla

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0075 de `agroya-web` (contrato en `docs/api/openapi.yaml`) · **Actualiza:** ADR 0024 (registro y acceso).

## Contexto

El registro del proveedor pedía la fecha de nacimiento solo para comprobar que la persona es mayor de edad. La empresa no necesita ese dato y recogerlo suma riesgo. Ya existe la casilla «Soy mayor de 18 años» (`mayor_de_edad`), que el servidor guarda con la fecha y hora de la declaración.

## Decisión

1. **La app no pide ni envía la fecha de nacimiento.** Se quitan el selector, su validación y el campo `fecha_nacimiento` del modelo y del envío.
2. **La mayoría de edad se acredita solo con la casilla.** Todo registro (cliente, proveedor y operador) muestra la casilla, la exige para continuar y envía `mayor_de_edad: true`.
3. **Compatible con la API anterior y la nueva.** Dejar de enviar la fecha no rompe a la API vieja (el campo era opcional en la práctica de la app) y la nueva ya no lo acepta.
4. **El servidor decide.** La app no replica reglas de edad; muestra el error que devuelva el servidor.

## Consecuencias

- Se eliminan las claves de texto del selector de fecha.
- Menos datos personales en la app y en las pruebas.
