# ADR 0043 — Documentos con versiones en la app: subida por archivo, anular y reemplazo pendiente

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0073 de `agroya-web` (versiones de los documentos de identidad: reemplazo pendiente de verificación) y ADR 0074 (carga múltiple desde la oficina, una petición por archivo) · **Se apoya en:** ADR 0041 (cuenta en espera) y el invariante «el servidor decide»

## Contexto

La API guarda cada archivo subido como una versión de un requisito (tipo y página). Antes de la aprobación una subida reemplaza a la que nadie revisó; después, la nueva queda `pendiente_verificacion` y la vigente sigue valiendo hasta que la oficina verifique. Los formatos admitidos son las imágenes del contrato y PDF, hasta 50 MB (`GET /api/medios/limites`).

## Decisión

1. **El servidor decide.** La app lee `GET /api/proveedores/documentos/resumen` (vigente, reemplazo pendiente, último rechazado y `acciones.puede_anular` / `puede_reemplazar`) y solo muestra y habilita. No replica la regla de «antes o después de la aprobación».
2. **Subida múltiple independiente.** Se eligen varios archivos y cada uno es una petición `POST /api/proveedores/documentos` por separado y a la vez, con su propio estado (subiendo, error, validación local). El fallo de uno no frena ni descarta a los demás; el que falló se reintenta con «Vuelve a intentarlo» y los que subieron salen de la cola. Es la misma forma que la carga desde la oficina (ADR 0074 de la API).
3. **Validación local solo para dar un mensaje claro** (50 MB y formatos del contrato, leídos de `/api/medios/limites` con los valores del contrato como respaldo). El límite real lo pone el servidor; un `422` se muestra con su mensaje.
4. **Anular.** `DELETE /api/proveedores/documentos/{id}` solo donde `puede_anular` sea verdadero. La vigente nunca se anula: se reemplaza.
5. **Reemplazo pendiente.** Con una vigente, la pantalla muestra las dos versiones a la vez: «Vigente» y «Pendiente de verificación», con el aviso de que la vigente sigue siendo válida hasta que la oficina verifique la nueva. El estado de la cuenta no cambia.
6. **Alcance de esta entrega.** Operador (`/api/proveedores/documentos`). El cliente (`PUT /api/verificacion/selfie|documento`, `requisitos` en `GET /api/verificacion`) queda para un paso siguiente. La selfie y las cédulas de «Mis documentos» siguen saliendo de la cámara; la pantalla de versiones elige imágenes con `image_picker` (`pickMultiImage`, sin dependencia nueva). Elegir PDF exige un selector de archivos (`file_picker`) y se decide aparte, porque toca permisos y la publicación en tiendas.
7. **Sin progreso por bytes.** Cada archivo muestra «Subiendo…» hasta terminar; el avance en porcentaje requiere exponer `onSendProgress` en `MarketplaceHttp`.
8. **Textos** solo en `app_es.arb`. Los archivos nunca se guardan en disco ni en logs: viven en memoria hasta subirse.

## Consecuencias

- `lib/operador/cuenta/`: dominio (`versiones_documento.dart`), datos (red, demo y selector), `VersionesCubit` y `VersionesPantalla`, con acceso desde «Mis documentos».
- `DependenciasProveedor` suma `versiones` y `selectorArchivos`.
- Pendientes: cliente, PDF con `file_picker`, progreso en porcentaje, vista previa con `url_miniatura` firmada.
