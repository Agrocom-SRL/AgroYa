# ADR 0025 — Eliminar mi cuenta, reportar y bloquear, y textos de permisos en las apps

**Estado:** Aceptada, revisable (pendiente de revisión legal) · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-11-27 · **Decide:** el dueño: «si son restricción de las tiendas, nos tenemos que ajustar a ellas» · Se apoya en el ADR 0047 de `agroya-web` (decisión y motivos), en `docs/politicas/tiendas-y-privacidad.md` de ese repo (requisitos de Google Play y App Store, fuente de verdad) y en `docs/politicas/eliminacion_de_cuenta.md`. **Complementa** los ADR 0018 (operador), 0024 (cuenta por app y verificación), y se ajusta al ADR 0030 (alcance sin ejecución).

**Cambiado en parte** por el ADR 0045 (2026-12-14): las cuentas creadas sin contraseña confirman la eliminación con el código; la confirmación con contraseña vale solo mientras existan contraseñas (hasta la etapa 3 del ADR 0045). La eliminación descarta además los datos previos del registro guardados en las preferencias.

## Contexto

Las dos tiendas exigen a toda app con cuentas: eliminar la cuenta desde la app, un chat con reporte y bloqueo, textos de permisos claros y una política de privacidad coherente con lo que la app recoge. El servidor ya decidió cómo (ADR 0047); este ADR dice qué hace cada app.

## Decisión

### 1. Eliminar mi cuenta

1. **Dónde.** Perfil, «Mis datos», «Eliminar cuenta» al pie (ADR 0056), en los dos flavors. Es una feature compartida de `nucleo/marketplace` (`eliminacion/` con `domain/`, `data/` y `presentation/`, cubit propio); `cliente/` y `operador/` no se importan entre sí. Es un trámite de alta y de seguridad: **requiere red** (como el registro, la verificación y la recuperación, ADR 0024 punto 6; la excepción se amplía en `CLAUDE.md`).
2. **Flujo, una acción principal por pantalla.** (a) Resumen: qué se elimina y qué se conserva (selfie y documento 90 días, o 12 meses con antecedentes; servicios y calificaciones sin su nombre; plazo de 7 días para arrepentirse) y los impedimentos; (b) hoja de confirmación con la contraseña o, para quien la olvidó, con un código de 6 dígitos que elige recibir por WhatsApp, SMS o correo (ADR 0027); (c) botón destructivo «Eliminar mi cuenta»; (d) confirmación: «Recibimos tu pedido. Tu cuenta se eliminará el DD/MM. Si cambias de opinión, entra a la app antes de esa fecha». La app **no replica reglas**: `GET /api/cuenta/eliminacion` le dice si puede y por qué no (`servicio_en_curso`, `reclamo_abierto`, `operadores_vinculados`), y le entrega los plazos y lo conservado para mostrarlos; cada motivo se explica con su salida («Termina o cancela tu servicio primero»). Ante `409 eliminacion_bloqueada` muestra esos motivos, no un error genérico.
3. **Antes de pedirla no hay nada que sincronizar.** La app no guarda registros del lote, así que la eliminación no espera subidas; el servidor dice si hay impedimentos (punto 2).
4. **Al pedirla** el servidor revoca las sesiones: la app cierra la sesión y **borra todo lo local** (almacenamiento seguro y preferencias, con el mismo mecanismo del cierre de sesión), y vuelve al inicio. Si la persona vuelve a entrar durante la gracia, el login funciona pero la respuesta del login no lo dice, así que la app lo detecta con `GET /api/cuenta/eliminacion` (una de las rutas que esa sesión puede usar; estado `solicitada` o `pospuesta` y fecha de ejecución) y muestra solo una pantalla: «Tu cuenta está en proceso de eliminación. Se eliminará el DD/MM», con «Conservar mi cuenta» (`POST /api/cuenta/eliminacion/cancelar`) y «Cerrar sesión»; todo lo demás responde `403 cuenta_en_eliminacion` y la app no lo intenta. Cancelar no restaura las solicitudes abiertas ni las ofertas retiradas, y la pantalla lo dice.
5. **Estados** (los cinco, con textos en español y una salida): carga, bloqueada (motivos), sin red («Para eliminar tu cuenta necesitas conexión»), error con reintento (y `429` «Espera unos minutos antes de pedir otro código») y éxito. El código vencido o equivocado lo decide el servidor; la app no cuenta intentos. **El código no se guarda** (ADR 0024 punto 7).
6. **La web `/eliminar-cuenta`** es de `agroya-web`; la app la enlaza desde la misma pantalla («¿No puedes entrar? Pídelo en la web») y desde la ficha de la tienda.

### 2. Reportar y bloquear

7. **Reportar.** En el chat de las dos apps: tocar un mensaje abre «Reportar mensaje» y el menú del chat ofrece «Reportar conversación»; en una foto del chat, «Reportar foto». Una hoja pide el motivo (lista del servidor), un detalle opcional de hasta 280 caracteres y dice con claridad que **soporte podrá leer lo reportado** («Agrocom revisará este mensaje y algunos de los mensajes cercanos»); el botón «Enviar reporte» es la aceptación. Es en línea: sin red la hoja lo dice y no encola nada. Éxito: «Gracias. Lo revisaremos en 24 horas hábiles. Puedes bloquear a esta cuenta mientras tanto». El reportado no se entera.
8. **Bloquear.** Desde el menú del chat, desde la conversación de una negociación (junto a rechazar o cerrar) y desde «Cuentas bloqueadas» en Privacidad y datos, donde también se deshace. Antes de ejecutar, una confirmación explica el efecto en tres líneas: se cierra el chat, se cierra la negociación en curso y ya no se verán las solicitudes del otro; **un servicio adjudicado sigue**. Tras bloquear, el chat queda de solo lectura; a la otra parte solo le aparece «Este chat está cerrado». La app **no calcula** el efecto en el cupo, el mapa ni los avisos: lee lo que entrega el servidor (la bandeja del cliente y el mapa del operador ya vienen filtrados; un `404` en una solicitud bloqueada se muestra como «Esta solicitud ya no está disponible»).
9. **Estados.** Cada hoja y la pantalla «Cuentas bloqueadas» definen carga, vacío («No bloqueaste a nadie»), error, sin red y éxito. El mensaje rechazado por el filtro del servidor (`mensaje_no_permitido`) se muestra como «Este mensaje no se puede enviar» con el motivo; en el operador, el registro sincronizado vuelve `rechazado` y el mensaje queda marcado sin reintento.
10. **Contacto de soporte** visible en Perfil (Ayuda), con el correo publicado en las fichas de las tiendas.

### 3. Textos de permisos por flavor

11. **Cámara** (los dos): «Agrocom usa la cámara para tomarte una selfie y fotografiar tu documento, y para tomar fotos del terreno. Solo las ve quien tiene que verificarlas o quien participa del servicio.» Se pide justo antes del paso de la selfie, con una pantalla que explica para qué sirve y que no se usa para nada más.
12. **Fotos** (los dos): «Agrocom accede solo a las fotos que eliges para tu perfil, el logo de tu empresa, tus documentos y el terreno. No lee el resto de tu galería.» Se prefiere el selector del sistema.
13. **Ubicación (los dos flavors):** «AgroYa usa tu ubicación solo mientras usas la app, cuando tocas «Usar mi ubicación», para centrar el mapa donde estás. Tu ubicación se usa solo en este teléfono: no se envía ni se guarda.» «Mientras se usa»; sin ubicación en segundo plano ni servicio en primer plano; la app funciona igual sin ella. El cliente la declara en `android/app/src/cliente/AndroidManifest.xml` para centrar sus mapas (Propiedades, «¿Dónde fumigamos?», agregar o editar propiedad); el operador, para el mapa de solicitudes (ver `docs/seguridad/permisos.md`).
14. **Notificaciones** (hoy solo `operador`; el cliente las suma cuando tenga avisos): se piden en contexto, con una pantalla previa («Te avisamos cuando haya ofertas, mensajes o una solicitud nueva») y la app no las exige para usarse.
15. **Enlaces y edad.** Términos y privacidad como enlaces en el registro y en Perfil, con las direcciones de `GET /api/legal/vigentes`; el registro agrega la declaración «Soy mayor de 18 años» junto a la casilla de aceptación (las apps son para adultos).
16. **Sign in with Apple no aplica:** las apps usan solo su propio sistema de cuentas (Apple 4.8). Si se agrega un inicio de sesión de terceros, hay que revisarlo.

### 4. Mapa

19. Todos los mapas de las dos apps usan Google Maps (`google_maps_flutter`), con una clave por plataforma que vive fuera de git (`docs/seguridad/claves-google-maps.md`); Google Maps se declara como tercero en las fichas de las tiendas. Sin clave en el build, el mapa es la tarjeta «Mapa no disponible» (ADR 0032): no hay respaldo con teselas de OpenStreetMap.

## Alternativas descartadas

- **Encolar la eliminación, el reporte o el bloqueo en una cola local:** son trámites de seguridad que el servidor confirma; un reporte o una eliminación que llegan días después no sirven.
- **Que la app calcule si se puede eliminar:** dos fuentes de verdad; el servidor ya decide y explica.
- **Bloquear que cancele el servicio adjudicado:** un clic rompería un acuerdo entre dos; el reclamo es la vía formal.

## Consecuencias

- Hay pantallas nuevas: Privacidad y datos, Eliminar mi cuenta (cuatro pasos y el aviso de cuenta en proceso), Reportar (mensaje, conversación y foto), confirmación de bloqueo, Cuentas bloqueadas, las pantallas previas de permisos; con los cinco estados y goldens en claro y oscuro, a ancho de teléfono pequeño y grande. El diseño va antes de implementarlas (`DESIGN.md`) y están listadas en `docs/diseno/especificacion-pantallas.md`.
- Cambian las reglas de `CLAUDE.md`: la excepción documentada de negociar con red incluye los trámites de cuenta (registro, verificación, recuperación, eliminación, reportar y bloquear); la regla de ubicación se limita al uso en el dispositivo; y la eliminación y los permisos entran a la lista de «qué no delegar».
- Dependen de endpoints que `agroya-web` publica en `docs/api/openapi.yaml`; los que no estén se anotan en `docs/gestion/brechas-api.md`.
- **Revisable:** los textos y la declaración de edad. **Pendiente de asesoría legal:** los plazos de retención y el texto de la pantalla de eliminación (`tiendas-y-privacidad.md`, sección 3).
