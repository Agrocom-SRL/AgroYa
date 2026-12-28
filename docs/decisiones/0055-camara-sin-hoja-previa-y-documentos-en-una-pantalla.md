# ADR 0055 — Cámara sin hoja previa, estado de cuenta sin botones de más y una sola pantalla de documentos

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Enmienda:** ADR 0026 (explicación previa de los permisos, solo en la cámara) y ADR 0043 (documentos con versiones en la app: deja de haber una pantalla propia de versiones).

> **Nota:** El punto 2 lo enmienda el ADR 0063 (2026-12-28): el Estado de cuenta lista cada dron con sus fotos, y el aviso de cuenta lleva a él con «Verificar identidad».

## Contexto

El dueño probó la app `operador` con un registro nuevo. Tres cosas sobraban:

- Al tocar «Tomar selfie», «Agregar foto» o una foto del dron salía una hoja propia («Usar la cámara… Continuar / Ahora no») antes del aviso del sistema. Es un paso de más: el toque ya dice para qué es la cámara, y el aviso del sistema muestra el motivo declarado (`NSCameraUsageDescription`).
- «Estado de tu cuenta» tenía los botones «Actualizar» y «Subir documentos», y lo que faltaba no se podía tocar.
- Había dos pantallas que subían lo mismo: «Mis documentos» y «Versiones de tus documentos».

La regla del dueño: si a la persona le falta algo, lo toca y lo completa, sin botones de más. El servidor decide.

## Decisión

1. **La cámara va directo al aviso del sistema.** `FlujoPermiso` y `asegurarPermiso` ya no muestran la hoja de explicación para la cámara (ni para las fotos), en las dos apps y en todos los puntos de uso: documentos, verificación del cliente, fotos del dron, del terreno, del chat y de perfil. Si el sistema la niega una vez, no se interpone otra hoja: se vuelve a pedir al siguiente toque. Solo si quedó bloqueada para siempre se muestra la hoja «Permiso desactivado» con «Abrir ajustes». La ubicación y las notificaciones conservan su explicación previa (la divulgación de la ubicación sigue igual).
2. **«Estado de tu cuenta» sin «Actualizar» ni «Subir documentos».** Cada cosa que falta es una fila tocable que lleva a completarla: cada documento abre «Mis documentos» con ese documento a la vista; «Tu dron» (`siguiente_paso` `registrar_dron`) abre el formulario del dron; «Fotos de tu dron» (`subir_fotos_dron`) abre «Mis drones». La pantalla se relee sola al volver de completar algo, al volver la app a primer plano, al tirar hacia abajo y cuando el servidor avisa `cuenta.actualizada` por el canal en vivo (`BusDeCambios.cuentaActualizada`). Tras un rechazo queda la acción «Volver a enviar a revisión».
3. **Una sola pantalla «Mis documentos».** Se eliminan «Versiones de tus documentos», su cubit, su ruta y sus textos. Cada documento (selfie, cédula anverso y reverso) muestra su estado, la miniatura de lo enviado (`url_miniatura` del resumen `GET /api/proveedores/documentos/resumen`, firmada y en memoria) que se ve en grande al tocarla (`url_media`), y la acción para tomar otra foto cuando el servidor lo permite (`puede_subir`): antes de la revisión la nueva reemplaza a la anterior; con una aprobada, la nueva espera la verificación y la aprobada sigue valiendo, y la tarjeta lo dice. La API ya ofrecía todo esto (ADR 0073 de `agroya-web`); no hubo cambio de contrato.

## Consecuencias

- `lib/nucleo/documentos/ui/fila_version.dart` pasa a `lib/cliente/verificacion/presentation/`, porque ya solo la usa el cliente.
- La hoja «Usar la cámara» y sus textos siguen en el código para la ubicación y las notificaciones, que comparten el componente.
- El `CLAUDE.md` y `docs/seguridad/permisos.md` dicen que la cámara se pide con el aviso del sistema, sin hoja previa.
