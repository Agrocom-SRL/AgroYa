# ADR 0054 — Dron sin número de serie, año ni ancho de pasada, y fotos libres

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Contraparte:** ADR 0090 de `agroya-web` (PR Agrocom-SRL/AgroYa-web#604, dron sin número de serie, año ni ancho de pasada) y ADR 0091 de `agroya-web` (PR Agrocom-SRL/AgroYa-web#606, fotos del dron libres) · **Enmienda:** ADR 0018 (alta del operador independiente: fotos frontal, lateral y placa de serie).

> **Nota:** El punto 3 lo enmienda el ADR 0063 (2026-12-28): el dron se registra sin fotos y su falta es solo un aviso.

## Contexto

El número de serie y el ID del control del dron son datos privados de cada piloto: identifican la propiedad del equipo. Pedirlos, o pedir una foto de la placa de serie, expone a las apps a observaciones de privacidad de Google Play y App Store sin aportar a la aprobación, que se apoya en la identidad de la persona (selfie y cédula de identidad, anverso y reverso). El año y el ancho de pasada tampoco deciden nada en el marketplace.

## Decisión

1. **El dron se registra solo con marca, modelo y capacidad del tanque.** Desaparecen el número de serie, el año y el ancho de pasada en el registro del operador, en «Agregar dron» y en la corrección: no son requeridos ni opcionales. `DatosDron` ya no los lleva, `Dron` pierde `matricula`, `anio` y `anchoPasadaM`, y el cliente deja de leer `anio` en la oferta y el perfil del proveedor. El dron se nombra siempre «marca modelo».
2. **Las fotos del dron son libres.** El operador sube las fotos que quiera de su dron, sin tipo ni etiqueta: se retira `TipoFotoDron` (frontal, lateral, placa de serie, otra). El `POST /api/proveedores/drones/{id}/fotos` va solo con `archivo`; la app no envía `tipo` ni lo lee de `FotoDeDron` (no falla si un servidor viejo lo manda). Las fotos se numeran en pantalla («Foto 1», «Foto 2»).
3. **Basta una foto.** Para enviar el dron a revisión se pide al menos una foto, nueva o ya subida; una rechazada no cuenta. El servidor decide lo demás (`siguiente_paso`).
4. **Ningún texto** menciona placa de serie, número de serie, ID del control ni datos de registro o propiedad del dron.
5. **Los documentos del operador no cambian:** selfie y cédula de identidad, anverso y reverso.

## Consecuencias

- La app es compatible con la API de los ADR 0090 y 0091: no manda campos que la API ya no pide y tolera `tipo` en las fotos de un servidor anterior.
- Un `422` del alta del dron se muestra en el campo que corresponda (`marca`, `modelo`, `capacidad_tanque_l`).
