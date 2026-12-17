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
6. **Alcance.** Operador (`/api/proveedores/documentos`) y cliente (`PUT /api/verificacion/selfie|documento`, `DELETE /api/verificacion/documentos/{id}` y `requisitos` de `GET /api/verificacion`). Lo común vive en `lib/nucleo/documentos/` (dominio de versiones, mapeo de `VersionDeDocumento`, selector de archivos y la fila de versión), porque lo usan las dos apps.
7. **Selector de archivos: `file_picker` 13.6.1.** Elige imágenes y PDF (`FileType.custom` con las extensiones del contrato) con el selector del sistema, sin permisos propios: no se agregó nada a `AndroidManifest.xml` ni a `Info.plist`. Los bytes se leen en memoria y no se copian a disco. Reemplaza a `image_picker` en la pantalla de versiones del operador; `image_picker` sigue para la cámara y la galería de las fotos de perfil.
8. **Cliente.** Mismo esquema, con las diferencias del contrato:
   - La **selfie** sigue siendo solo cámara frontal y sin PDF (`capturada_en` a no más de 10 minutos). El **documento** admite además una imagen o un PDF del dispositivo («Elegir una imagen o un PDF», uno por vez, porque el `PUT` reemplaza al anterior sin revisar).
   - La selfie y el documento son dos peticiones independientes: el fallo de una queda a la vista en su tarjeta y no frena ni borra a la otra. No hay subida múltiple por tipo: el `PUT` guarda una sola foto por requisito.
   - `requisitos` manda: con `puede_subir` verdadero la tarjeta ofrece subir también después de la aprobación, y la nueva queda «Pendiente de verificación» mientras la vigente sigue valiendo y se ve junto a ella. «Anular» solo donde `acciones.puede_anular` es verdadero; el cubit relee lo que devuelve el servidor y un `422` muestra su mensaje.
   - `siguiente_paso: inicio` se conserva: sigue cerrando la pantalla hacia el Inicio.
   - Validación local de 50 MB y formatos del contrato, solo para dar un mensaje claro; el cliente usa los valores del contrato sin leer `/api/medios/limites`.
9. **Sin progreso por bytes.** Cada archivo muestra «Subiendo…» hasta terminar; el avance en porcentaje requiere exponer `onSendProgress` en `MarketplaceHttp`.
10. **Textos** solo en `app_es.arb`. Los archivos nunca se guardan en disco ni en logs: viven en memoria hasta subirse.

## Consecuencias

- `lib/nucleo/documentos/`: `versiones_archivo.dart` (dominio, límites y `SelectorArchivos`), `mapeo_versiones.dart`, `selector_archivos_file_picker.dart` y `ui/fila_version.dart`.
- `lib/operador/cuenta/`: requisitos del proveedor, datos (red y demo), y «Mis documentos», la única pantalla de documentos (ADR 0055 retiró «Versiones de tus documentos»).
- `lib/cliente/verificacion/`: `requisitos` en el dominio, `anular` en el repositorio, `elegirArchivoDocumento` y `anular` en el cubit, y las versiones bajo cada tarjeta.
- `DependenciasProveedor` y `DependenciasCliente` suman `selectorArchivos`.
- Dependencia nueva: `file_picker` (^13.6.1). Se revisa su efecto en las tiendas al publicar: el selector del sistema no declara permisos.
- Pendientes: progreso en porcentaje, vista previa con `url_miniatura` firmada y límites del cliente leídos de `/api/medios/limites`.
