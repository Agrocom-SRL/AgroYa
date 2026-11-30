# Handoff: DronAgro · Identidad Industrial AgTech

## Overview
DronAgro (titular: Agrocom) es un marketplace de fumigación con drones por negociación. El cliente publica lotes en un mapa con hectáreas y precio por ha. Los pilotos aceptan o contraofertan (máximo 5 rondas) y el cliente elige. Después vienen las fotos de avance, el precio final (ha ejecutadas × precio acordado; el pago es directo y no pasa por la app) y la calificación. Hay dos roles de uso, uno por flavor: cliente y piloto. El auxiliar no es usuario de la app (ADR 0021).

Este paquete define la identidad **Industrial AgTech**: verde agrícola #347A36, grafito #29343A y ámbar #F5A623. Tiene variantes clara, oscura y modo campo AAA, e incluye 21 pantallas. Es el handoff tal como se entregó: hoy la app solo elige entre dos modos, claro y un oscuro que fusiona el antiguo oscuro y el antiguo campo AAA de estas páginas (DESIGN.md §7, `sistema-visual.md` §2).

## About the Design Files

Para verlos: abre `prototipo/Agrocom Direcciones.dc.html` en un navegador (necesita `support.js` y `assets/` en la misma carpeta). El selector de arriba cambia el tema de todas las pantallas.

## Fidelity
**Alta fidelidad** para colores, tipografía, radios, jerarquía y copy. Los marcos miden 360×780 con un bisel de 10 px, así que el área útil es de 340×760 dp. Los iconos son glifos provisionales (◉ ◇ ▢ ○ ←): reemplázalos por la familia de iconos del proyecto (sugerencia: Material Symbols Rounded). Las portadas (01) están aprobadas en concepto, pero todavía se pueden enriquecer.

## Design Tokens
La fuente de verdad es `tokens/tokens.json` (en `docs/diseno/`). También hay `tokens/tokens.css` y `tokens/agrocom_tokens.dart`.

| Token | Claro | Oscuro | Campo AAA |
|---|---|---|---|
| bg | #F3F5F1 | #17251C | #000000 |
| surface | #FFFFFF | #293832 | #0F1A13 |
| surface2 | #E9EEE7 | #34443B | #1B2A20 |
| primary / hover | #347A36 / #28632C | #62B66A / #79CA80 | #8EE08F / #A8EBA8 |
| onPrimary | #FFFFFF | #0F1F12 | #000000 |
| primaryContainer / on | #E1EEDD / #22562A | #2E4A35 / #A8DCAC | #1B3A22 / #CBF5CB |
| graphite / on | #29343A / #FFFFFF | #34443B / #EDF3EC | #1B2A20 / #FFFFFF |
| amber / on | #F5A623 / #29343A | #FFB52E / #17251C | #FFC547 / #000000 |
| amberContainer / on | #FDF0D3 / #7A4B00 | #4A3A17 / #FFD488 | #3A2C00 / #FFE3A3 |
| paper / paper2 / fold (post-it) | #FFE680 / #FFDA55 / #E8C13E | #F2D56E / #E6C552 / #C9A83A | = claro |
| text / text2 | #202A2E / #68756D | #EDF3EC / #AAB8AC | #FFFFFF / #D7E2D9 |
| border | #DDE4DC | #405247 | #6B8272 |
| info / container / on | #2785C7 / #E2F0FA / #14577F | #50A5D8 / #1E3A4C / #A6D4F0 | #8CCBF2 / #0E2A3B / #C6E6FA |
| error / container / on | #DC4545 / #FCE6E6 / #A12727 | #FF6868 / #4A2326 / #FFB4B4 | #FF8A8A / #3D1214 / #FFC9C9 |

Correcto = primary, Advertencia = amber.

- **Tipografía:** Manrope (400–800) para la UI y JetBrains Mono (500/700) para todas las cifras.
  - h1 28/800, −0.02em
  - h2 24/800
  - título de barra 17/800
  - cuerpo 15/500, interlineado 1.5
  - etiqueta 12/700
  - overline mono 11/700, +0.08em
  - número display mono 56/700, −0.04em
  - número de tarjeta mono 22–26/700
- **Radios:** botón píldora 28 (alto 56), tarjeta 24, tarjeta compacta 18–20, input 16, chip/filtro 12, hoja inferior 32, avatar 22–24 (cuadrado redondeado) o círculo.
- **Sombra:** claro `0 1px 2px rgba(32,42,46,.06), 0 4px 14px rgba(32,42,46,.07)`; oscuro con alpha .30/.25; campo sin sombra.
- **Espaciado:** márgenes laterales de 16 (contenedores) y 20 (texto); separación entre tarjetas de 8–12.
- **Áreas táctiles:** mínimo 48, y 72 en modo campo.
- **Overlay sobre mapa:** claro rgba(23,37,28,.12), oscuro .38, campo .5.

## Componentes
- **Botón primario:** fondo primary, texto onPrimary 15/800, alto 56, radio 28, hover primaryHover.
- **Botón secundario:** surface, borde 1 px border, texto text.
- **Destructivo:** texto en error, sin fondo.
- **Acción especial "Publicar lote":** fondo grafito, "+" en ámbar, radio 18.
- **Chip de estado:** 12/700, padding 4×10, píldora. Variantes ok (primaryContainer), warn (amberContainer), info, err y neutro (surface2).
- **Filtro activo:** grafito con texto blanco. Inactivo: surface.
- **Barra inferior:** 4 ítems. El activo lleva un indicador tonal de 56×30 (radio 15, primaryContainer) y la etiqueta en 12/800.
- **Burbuja de negociación:** etiqueta mono 11 "R3 · CLIENTE" encima de la burbuja.
  - Cliente: surface con borde, radio 22 22 22 6, a la izquierda.
  - Piloto: primary, radio 22 22 6 22, a la derecha.
  - Contenido: Bs/ha en mono 22/700 y total en mono 12.
  - Barra de progreso de 5 segmentos: hechos en primary, turno actual en amber, pendientes en surface2.
- **Ticket de pedido:** cabecera grafito con "PEDIDO #AG-0412" en mono 12 y estado en ámbar. Filas clave/valor. Separador punteado de 2 px.
- **Post-it:** gradiente de 172° de paper a paper2, texto onPaper. Esquina inferior derecha recortada 22 px con un triángulo fold. Sombra `drop-shadow(0 6px 7px rgba(0,0,0,.2))`. Rotación de entre −1.2° y 0.8°. La oferta elegida lleva un badge "ELEGIDO" en primary.
- **Mosaico de fotos (collage):** grid de 2fr / 1fr con 2 filas y gap 4, radio 18. Una foto grande ocupa las dos filas. A la derecha va una foto y un bloque ámbar con un número mono y una etiqueta. Las fotos llevan la hora en una etiqueta mono sobre grafito al 78 %.
- **Banner sin señal:** fondo ámbar, punto, texto 14/800 y "AUTO" en mono.

## Screens / Views
Las capturas están en `referencia/claro/` (y una selección en `oscuro/` y `campo/`).

**Acceso y registro**
- **01 Portadas:** carrusel de 3 slides que avanza solo cada 3,5 s (transform 600 ms cubic-bezier(.2,.8,.2,1)). La mitad superior es un collage de 400 px con radio inferior de 36.
  1. Mapa con lote y pin "Bs 62/ha", foto del dron y bloque ámbar "120 hectáreas publicadas".
  2. Foto a sangre con burbujas de negociación y la barra "RONDA 3/5".
  3. Foto, post-it "PRECIO FINAL 118 ha × 64 = Bs 7.552" y foto del dron en tierra.
  - Título 28/800 y texto 15. Los puntos marcan la posición (activo de 28 px) y se pueden tocar. Botones "Comenzar" y "Ya tengo cuenta". "Saltar" arriba a la derecha.
- **02 Login:** "Ingresa con tu celular". Campo +591 con chip "Enviado". Código de 6 casillas de 56 de alto (la activa con borde primary de 2 px) y "Reenviar en 0:42". Botones Ingresar, "o", Continuar con Google y "¿Nuevo en DronAgro? Crear cuenta".
- **03 Elige tu rol:** collage de 270 px con foto grande, foto y bloque ámbar "Agrocom · Fumigación con dron". Título "Fumigación con dron, al precio que acuerdes". Selección de rol Cliente / Piloto: la opción elegida tiene fondo primaryContainer y borde primary de 2 px. Botones "Continuar como cliente" y "Ya tengo cuenta".
- **04 Registro · datos personales:** pasos 1 de 3. Foto de perfil (cuadro punteado). Campos: Nombre, Cédula (mono), Celular (sin chip de verificado mientras no haya código por SMS o WhatsApp), Correo de respaldo y Licencia DGAC (chip Subida). Botón Continuar.
- **05 Registro · tu equipo:** pasos 2 de 3.
  - DRONES: tarjeta con foto de 72, "DJI Agras T50", "Tanque 40 L · serie" y chip "En revisión"; debajo "+ Agregar otro dron" (borde punteado).

**Cliente**
- **06 Inicio (1b, fotográfico):** fondo `bg`, sin cabecera verde, margen lateral 20. La zona de la barra de estado lleva una franja fija con el fondo `bg` y los íconos del sistema oscuros (claros en el tema oscuro): al desplazar, el contenido pasa por debajo sin mezclarse con la hora.
  - Saludo: «Buenos días» (o «Buenas tardes», «Buenas noches», por la hora local) 14 muted y «Hola, Hugo» 24/800 con el nombre en green-700; a la derecha la campana (círculo de 48 en superficie con el contador ámbar de no leídas, `no_leidas`) y el avatar de 48 (foto o iniciales green-100/green-900), que lleva al perfil.
  - Tarjeta con foto (`TarjetaFotoProgresoCampo`, 290 de alto mínimo, radio 26, `dron_montana.jpg`): destaca la solicitud en ejecución con la pastilla blanca «En ejecución», «Cultivo · Propiedad» 17/800, el porcentaje del servidor en mono 17/700, la barra de 8 (pista green-100, relleno green-700), «52 de 85,5 ha» en mono 13 y el enlace «Ver seguimiento». Sin ejecución muestra la activa más relevante con su estado, «ha · Bs/ha» y «Ver solicitud»; sin solicitudes, «No tienes solicitudes en curso» con la ayuda para publicar.
  - «Mis campos» 17/800 con «N propiedades · ha» en mono 13 y un carrusel horizontal con hasta 5 propiedades (`TarjetaMiniaturaFotoCampo` de 136 de ancho: foto del cultivo de 72 radio 12, nombre de la propiedad 14/700, hectáreas mono 12). A 360 y a 412 caben dos tarjetas y asoma la tercera; el carrusel lleva el margen de 20 por dentro, así la primera tarjeta alinea con el contenido y al desplazar llegan al borde de la pantalla. Se detiene tarjeta por tarjeta con la física de la plataforma, sin animaciones decorativas. Orden: primero la propiedad de la solicitud más nueva (el orden en que el servidor entrega las solicitudes; la API no trae una fecha de última actividad), luego las que no tienen solicitudes. Al final, la casilla «Ver todas» del mismo alto. Cada tarjeta y la casilla abren la pestaña Propiedades, como el acceso «Mis propiedades»: el inicio no duplica la lista. El lector de pantalla anuncia «Mis campos, N propiedades» y cada tarjeta como botón. Con el texto al 200 % las tarjetas crecen en alto y el nombre no se corta. No aparece sin propiedades.
  - Accesos en rejilla 2×2 con separación 10 (`AccesoRapidoCampo`): Mis propiedades (pestaña Propiedades), Mis solicitudes (pestaña Solicitudes, contador de activas), Mis calificaciones (página de calificaciones, contador de por calificar) y Mis cultivos (página de cultivos). En teléfono la etiqueta va bajo el ícono.
  - «Recientes» 17/800 con el enlace «Ver todas» (pestaña Solicitudes): hasta 3 filas de las últimas solicitudes finalizadas o calificadas, en el orden del servidor. Fila en superficie radio 18: nombre de la propiedad 14/700, «9 nov · 210 ha» en mono 13 muted (la fecha de finalización si el historial la trae, si no el inicio de la ventana; las hectáreas ejecutadas o, sin ellas, las solicitadas), la estrella con la calificación si la hay y el chevron. Cada fila abre el detalle de la solicitud. Sin solicitudes terminadas la sección no aparece.
  - Toque: las tarjetas, la casilla, las filas y los accesos se encogen a 0,97 en 120 ms con ease-out mientras se presionan (`PresionableCampo`); con «reducir movimiento» no escalan y queda el ripple.
  - Pie anclado sobre la barra inferior: botón principal «+ Publicar solicitud» (ámbar, 56, radio 18). Con la cuenta sin aprobar (`Cliente.estado` distinto de `aprobado`) el botón queda bloqueado y encima va un aviso ámbar: «Tu cuenta está en revisión…», «…no fue aprobada…» o «…está suspendida…». El servidor decide con `403 cuenta_no_aprobada`.
  - Cargando: esqueletos con la forma del inicio (#E6EAE4) y «Cargando tus solicitudes…» 13 muted; el botón principal y la barra inferior siguen visibles; sin brillo con «reducir movimiento».
  - Error y sin red: ícono, título, qué hacer y «Reintentar» (secundario); el botón principal sigue al pie.
  - Barra inferior: Inicio, Propiedades, Solicitudes, Perfil; la activa en píldora green-900 con el ícono relleno blanco.
- **06b Propiedades (1d, lista y mapa):** pestaña Propiedades. Cada propiedad es un punto (la entrada del campo), nunca un contorno.
  - Cabecera green-900 con radio inferior 32 que pinta bajo la barra de estado (`CabeceraVerdeCampo`): «Mis propiedades» 24/800 y, a la derecha, «5 · 528 ha» en mono 13 (cuántas son y la suma de hectáreas con `Decimal`). Debajo, el segmentado Lista | Mapa sobre green-700 (`SegmentadoSobreCabeceraCampo`): la activa en superficie con texto green-900; las dos con ícono.
  - Lista: mapa de vista previa de 150 (radio 24) con un pin por propiedad (`MapaPuntosCampo`) y «mapa · N ubicaciones» en mono 12; un toque pasa a la vista de mapa y el botón de 48 de arriba a la derecha («Ver el mapa en pantalla completa») abre el mapa con la hoja a pantalla completa, con «Cerrar el mapa» arriba a la izquierda. Debajo, una tarjeta por propiedad (`TarjetaFotoFilaCampo`, separación 12): foto por cultivo de 84 (radio 14), nombre 17/800, «120 ha · Soya» en mono 13 y el terreno con ícono y texto: «Terreno limpio» (green-900, check) o «Algunos obstáculos» / «Muchos obstáculos» (amber-text, advertencia); sin ese dato (el contrato no lo trae) la línea no aparece. El chevron lleva la propiedad al mapa, resaltada. Deslizar hacia abajo vuelve a leer.
  - Mapa: el mapa ocupa el cuerpo de la pestaña, de borde a borde, con un pin por propiedad (botones de 48), y la lista va en una hoja de dos alturas (`MapaConHojaCampo`): abre a media pantalla con el mapa visible y usable arriba, sube a página completa y baja hasta el asa con el título «7 propiedades». La hoja lleva las mismas tarjetas con foto que la lista; sin elegir, encima va «Toca un pin para ver la propiedad.». Tocar un pin resalta la propiedad en el mapa (más grande, en el acento, centrada), lleva la hoja a media altura y desplaza la lista hasta su tarjeta, que queda seleccionada (green-100, borde de 1,5 en el acento y check). Tocar una tarjeta la resalta en el mapa y deja la hoja a media altura. El botón «Ver el mapa en pantalla completa» abre lo mismo sin cabecera ni barra inferior; lo elegido allí sigue elegido al cerrar.
  - Pie anclado sobre la barra inferior: botón principal «Agregar propiedad» (ámbar, con ícono), visible en todos los estados. Al volver de guardar, la propiedad entra a la lista y un aviso dice «Guardamos «Nombre» en tus propiedades.».
  - Cargando: esqueleto del mapa y de tres tarjetas con «Cargando tus propiedades…»; sin brillo con «reducir movimiento». Vacío: «Todavía no tienes propiedades» con qué hacer, sin segmentado; la acción es la del pie. Sin red y error: ícono, título, qué hacer y «Reintentar ahora» en secundario.
- **06c Agregar propiedad (1e):** página propia, sin barra inferior, con «volver» y «Agregar propiedad» 20/800.
  - Buscador de lugares arriba del mapa (`BuscadorLugaresMapaCampo`, campo de 48 con lupa y «Municipio o localidad»): «San Matías» propone hasta 8 coincidencias (nombre 14/700 y «Localidad · Ángel Sandoval · Santa Cruz» 13 secundario, con ícono por tipo) en una lista que flota sobre el mapa y el formulario y se acorta sobre el teclado; elegir una centra el mapa ahí (provincia a zoom 9, municipio 11, localidad 13) y la persona termina de moverlo hasta su propiedad. Sin coincidencias: «Sin resultados para «xyz»» y «Prueba con el nombre del municipio o de la provincia.». Busca en el índice empaquetado de GeoNames (`assets/datos/lugares_bolivia.json`), sin red y sin la ubicación del dispositivo.
  - Mapa de 170 (radio 24) con el pin fijo en el centro (`MapaPuntoCentralCampo`): la persona mueve el mapa hasta dejarlo sobre la entrada del campo; las coordenadas van en mono 12 abajo a la izquierda (hasta 1,2× de texto), «Alejar el mapa» y «Acercar el mapa» (48, − y +) abajo a la derecha, apagados en el zoom mínimo o máximo. Ayuda: «Mueve el mapa hasta dejar el punto sobre la entrada del campo.». No hay «Usar mi ubicación»: la app del cliente no pide la ubicación del dispositivo.
  - Pantalla completa: el botón de 48 de arriba a la derecha del mapa («Ver el mapa en pantalla completa») abre el mapa a pantalla completa para ubicar el punto con precisión (`MapaConHojaCampo`), con «Cerrar el mapa» arriba a la izquierda, el buscador de lugares a su derecha y, debajo a la derecha, «Acercar el mapa» y «Alejar el mapa». El pin central queda en la parte del mapa que la hoja deja a la vista. La hoja, titulada «Ubica la entrada del campo», abre a media pantalla y sube a página completa: «Punto elegido» con las coordenadas en mono 17 (cambian mientras se mueve el mapa), la ayuda y el mismo formulario, con lo ya escrito. Al pie, «Confirmar ubicación» (ámbar, 56) vuelve a la página; el mapa de 170 abre entonces centrado en el punto elegido. Cerrar también conserva el punto.
  - Campos (etiqueta 14/700 arriba, caja de 56 como el resto de campos, radio 14): Nombre; Hectáreas (mono, sufijo «ha») y Cultivo (`CampoSelectorCampo`, con la miniatura de 32 del cultivo elegido junto al nombre; abre «¿Qué cultivo tiene?» en hoja inferior con una `FilaSeleccionableCampo` por cultivo y su `MiniaturaCultivoCampo` de 56: la foto propia de soya, maíz y trigo, y el ícono `cultivo` sobre green-100 para los demás) en dos columnas, que se apilan con el texto ampliado; Obstáculos en el terreno, segmentado Ninguno | Algunos | Muchos con ícono y una línea de ayuda (el catálogo `limpieza` de HU-73: `limpio`, `algunos_obstaculos`, `muchos_obstaculos`); Distancia desde la hacienda (opcional, mono, «km»); Cómo se llega (opcional, «Tranca, camino, referencias…»).
  - Pie: «Guardar propiedad» (ámbar, 56). Bloqueado hasta tener nombre, hectáreas (un número mayor que 0) y cultivo, con la línea «Completa el nombre, las hectáreas y el cultivo para guardar.». Mientras guarda muestra el indicador; sin red, un aviso ámbar dice que no se guardó y que lo escrito se conserva; un `422` pone el motivo del servidor en su campo, y otro rechazo, su mensaje sobre el botón.
  - Desde la pestaña Propiedades guarda en el servidor (`POST /api/terrenos`) antes de cerrar; desde el flujo de publicar devuelve la propiedad sin guardarla y la registra la publicación.
- **07 Publicar solicitud (1f a 1h):** página propia sin barra inferior, fondo `bg`, margen lateral 20. Online-first: publicar es en línea con confirmación del servidor y sin outbox; la clave de idempotencia nace al abrir el flujo y un doble toque o un reintento no crean dos solicitudes.
  - Cabecera en una sola fila: a la izquierda la flecha de 48 que vuelve al paso anterior sin perder lo escrito (desde el paso 2; en el 1 no hay flecha y el título alinea con el margen), «Publicar solicitud» 20/800, «N de 4» en mono 13 muted y, a la derecha, la ✕ de 48 («Cerrar») que cierra el flujo. Con el texto al 200 % el título baja a su propia línea y en la fila quedan la flecha, «2 de 4 · Aplicación» y la ✕, sin solaparse. Debajo, `IndicadorPasosCampo` Propiedad → Aplicación → Cuándo → Precio (barras de 6, «✓» en los hechos). Un solo botón principal por paso, anclado al pie: «Continuar →» y, en el último, «Publicar solicitud».
  - **Paso 1 Propiedad:** mapa de 120 a 320 de alto (un tercio de la pantalla) con radio 24 y un pin por propiedad; debajo «¿Dónde fumigamos?» 14/700 y una `FilaSeleccionableCampo` por propiedad con la miniatura de 56 (radio 12) de la foto de su cultivo (`ImagenesCampo.deCultivo`, como en el inicio), «El Palmar» y «420 ha · Soya» en mono 13; la elegida lleva fondo green-100, borde de 1,5 green-700 y check. La propiedad recién agregada va primero, marcada «Propiedad nueva». Al final, el secundario «+ Agregar propiedad» en contorno de 1,5 y texto green-700 (la acción principal del paso es «Continuar», ámbar), que abre su página. Sin propiedades, el estado vacío orienta a agregar una. Con una elegida aparecen sus fotos del terreno.
  - **Paso 1 a pantalla completa:** con propiedades, el mapa lleva arriba a la derecha el botón de 48 «Ver el mapa en pantalla completa» (`ControlMapaCampo`), que abre el patrón de Propiedades (`MapaConHojaCampo`) con «Cerrar el mapa» arriba a la izquierda: un pin por propiedad y, en la hoja de dos alturas (media y completa) titulada «¿Dónde fumigamos?», «Toca una propiedad para elegirla.» y una `TarjetaFotoFilaCampo` por propiedad (foto de su cultivo, nombre y «420 ha · Soya»). Tocar un pin la resalta en el mapa, lleva la hoja a media altura y desplaza la lista hasta su fila, que queda seleccionada (green-100, borde de 1,5 y check); el resaltado no elige. Tocar una fila la elige en el paso y vuelve; cerrar no cambia la elección. Si ya había una elegida, la hoja abre mostrándola.
  - **Paso 2 Aplicación:** resumen de la propiedad elegida (fila de radio 18 con la miniatura de su cultivo y «420 ha · Soya» a la derecha). Hectáreas a fumigar: campo de 56 en mono 20/700 con «de 420 ha» a la derecha; no admite más que las de la propiedad. Cultivo en chips solo si la propiedad no lo trae. Número de aplicaciones, justo debajo: fila de radio 18 con «De 1 a 3» y −/+ de 48 (`SelectorCantidadCampo`). Tipo de producto primero: segmentado Líquido / Sólido con ícono; según el tipo aparecen los productos (puedes marcar varios) en chips de 48 con ícono y sin foto: líquido = Insecticida, Herbicida, Fungicida, Fertilizante, Coadyuvante y Antiespumante; sólido = Fertilizante y Semilla de pasto (`CatalogoProductos`). Cambiar de tipo desmarca lo que no existe en el otro (Fertilizante se conserva). En una propiedad guardada, además, obstáculos en el terreno (Ninguno / Algunos / Muchos) y distancia desde la hacienda (opcional); una propiedad nueva ya los declaró al agregarse.
  - **Paso 3 Cuándo:** el mismo resumen de la propiedad arriba. Fecha deseada en tres cuadros «Año | Mes | Día» (`SelectorFechaTresCuadrosCampo`) en una sola fila del alto de un campo: cada cuadro es una superficie blanca de radio 14 con borde de 1 y sombra de tarjeta, 56 de alto, con un ícono de 14 y la etiqueta 12/700 en green-700 y un chevron arriba, y el valor grande en grafito (año y día en mono 20/700, el mes con su nombre, abreviado si no cabe); sin fecha, «—» tenue; el cuadro con su hoja abierta lleva borde de 2 green-700. Tocar un cuadro abre una hoja modal con asa de 50 % de la pantalla como mucho, con «Fecha deseada» y «Elige el año / el mes / el día» fijos arriba y el calendario de `date_picker_plus` debajo, con scroll si no cabe y desplazado al día elegido: los años del rango en una fila, los meses del año en 3×4 con flechas para cambiar de año, o los días del mes en 7 columnas bajo L M X J V S D (la semana empieza el lunes) con «noviembre de 2026» y flechas para cambiar de mes. Se elige de mañana a 365 días (la anticipación máxima del contrato), así se pide con meses de anticipación (hoy para las lluvias de febrero); fuera del rango, tenue y sin reacción. Lo elegido va relleno green-700 con la cifra en blanco; hoy lleva un anillo green-700. Cada cuadro se anuncia «Año, 2027. Cambiar» y cada día con su fecha completa. Elegir cierra la hoja; sin año ni mes elegidos, la hoja de días abre en el primer mes elegible y elegir un día completa los tres cuadros. Al cambiar el año o el mes se conserva el día si existe (si no, el último del mes) y, si cae fuera del rango, se acerca al primer o último día elegible. Lo elegido, incluso a medias, vive en `SolicitarCubit`. Con el texto al 200 % los cuadros se apilan y el calendario escala su texto hasta 1,6×. Con una fecha a menos de 2 días aparece la sugerencia «¿Es urgente? Márcalo para avisar más seguido a los pilotos.» con el secundario «Marcar como urgente»; la app nunca la marca sola. Interruptor «Es urgente» (fila de radio 18) con «Avisaremos a los pilotos más seguido y verán que es urgente. No cambia el precio: lo acuerdas con el piloto.». Encendido pide la fecha límite en los mismos tres cuadros (obligatoria, de hoy al tope de 14 días y no antes de la fecha deseada; sin ella no se continúa; si la fecha deseada queda más allá del tope, en lugar de los cuadros una línea pide acercar la fecha o quitar la urgencia) y el motivo opcional en chips: Plaga, Siembra, Cosecha, Clima, Otro. Un cliente empresa elige el contacto de referencia (filas seleccionables, el principal por defecto). Observaciones (opcional), hasta 500 caracteres.
  - **Paso 4 Precio:** «¿Cuánto propones por hectárea?» 14/700; tarjeta de radio 24 con −/+ de 52 y «Bs 80» en mono 36/700, editable con el teclado para el precio exacto, y «por hectárea» debajo. Ayuda: «Los pilotos pueden aceptar o contraofertar. Tú eliges.» (o el error del precio). Justificación (opcional), hasta 500 caracteres. `TarjetaTotalCampo` green-900 de radio 24: «Total estimado», la cifra en mono 36/700 (hectáreas × precio, recalculado en vivo con decimal exacto), «85,5 ha × Bs 120» en mono 13 y la nota «El pago se hace fuera de la app. El precio final será hectáreas ejecutadas × precio acordado.» `TarjetaResumenCampo` con la propiedad en su encabezado (miniatura de 56 del cultivo, «La Curva» 14/700 y «85,5 ha · Maíz» en mono 13), Aplicación («Insecticida · 2 veces») y Cuándo («26 nov», o «24 nov · urgente hasta 26 nov»).
  - **Cuenta sin aprobar:** sobre «Publicar solicitud» va el aviso ámbar con el estado («Tu cuenta está en revisión…», «…no fue aprobada…», «…está suspendida…») y el botón queda bloqueado. Si la app no lo sabía y el servidor responde `403 cuenta_no_aprobada`, el formulario queda igual, con el aviso «Tu cuenta todavía no está aprobada…», sin pantalla de error.
  - **Enviando, error y sin red:** mientras viaja, el botón muestra el indicador y no acepta toques. Si falla, la pantalla de error de envío (patrón del estado 21) dice que lo escrito sigue ahí y ofrece «Reintentar ahora» (misma clave) y «Volver al formulario»; sin red lleva el banner ámbar. Cargando, esqueletos con la forma del paso 1; si la carga falla, «No pudimos cargar tus lotes» con «Reintentar».
  - **Confirmación (1h):** pantalla completa green-900 con `dron_montana.jpg` a sangre en los 480 superiores, bajo la barra de estado, fundida en el verde (green-900 al 45 % arriba → transparente al 22 %; transparente hasta el 55 % → green-900 opaco). Contenido abajo: círculo blanco de 72 con el check, «Tu solicitud está publicada» 30/800, «Te avisaremos cuando lleguen ofertas de pilotos. Puedes negociar con hasta 3 a la vez.», tarjeta green-700 de radio 18 con la miniatura de 56 del cultivo junto a «Soya · El Palmar», «210 ha · 12 dic · Bs 80/ha» en mono 13 y «Bs 16.800 estimado» en mono 20/700 (lo que devuelve el servidor). Botón principal «Ver mi solicitud» (abre el detalle) y enlace de 48 «Volver al inicio».
  - iPad horizontal: el mapa fijo a la izquierda y el formulario en un panel de 420 a la derecha.
- **08 Detalle de la solicitud:** mapa a sangre de 280 px, no interactivo, con «Volver» arriba a la izquierda y, a la derecha, el botón de 48 «Ver el mapa en pantalla completa» (`ControlMapaCampo`); tocar el mapa también lo abre. A pantalla completa (`MapaExpandibleCampo.abrir`) el lote con zoom, recentrado y «Cerrar el mapa». Hoja inferior con:
  - chip info "Abierta · recibiendo ofertas" (o la etapa: «Buscando piloto», «Con aceptaciones», «En acuerdo», «Esperando piloto») y la fecha deseada; la solicitud no vence sola; si es urgente, la insignia «Urgente · faltan N días» con el motivo, las acciones «Cambiar fecha límite» y «Quitar urgencia», las sugerencias de ajuste (subir el precio, ampliar la fecha, quitar el requisito de dron) y, pasada la fecha límite, «Pasó tu fecha límite» con sus tres salidas;
  - una cuadrícula de 2×2 con superficie, precio, cultivo y fecha;
  - un aviso ámbar sobre las ofertas;
  - los botones Editar / Ver 3 aceptaciones; con una conversación abierta, la acción secundaria "Marcar En acuerdo" (y, ya en acuerdo, "Volver a buscar"); en "Esperando piloto", cuánto lleva sin respuesta y las salidas ajustar, volver a lanzar y cancelar.
- **09 Comparar ofertas (1i):** fondo `bg`, margen lateral 20 (`OfertasPantalla`).
  - Cabecera green-900 de radio inferior 32 (`CabeceraVerdeCampo` con `alVolver`): volver de 48, «Ofertas» 20/800, «Soya · El Palmar · 210 ha» en mono 13 (green-text-on-dark) y, a la derecha, «Tu precio / Bs 80/ha» (mono 16/700). Con el texto grande el precio baja bajo el subtítulo.
  - Fila «3 ofertas» (14/700) con el control de orden (ícono `swap_vert` y el orden vigente, 48 de alto, en green-700) y «Filtros». El orden abre una hoja con Recomendado (propios de Agrocom primero y luego calificación; el predeterminado), Mejor calificación y Menor precio; lo aplica el servidor. El orden vive solo aquí: la hoja de filtros (precio, total, calificación, tipo de proveedor, tanque) no lo repite.
  - Una tarjeta por piloto (`TarjetaOfertaCampo`, superficie, radio 24, padding 16): círculo de 44 green-100 con la letra en mono, «Piloto A» 16/800, estrella + calificación en mono + «(32)» + dron en 13 muted; pastillas de tipo («Propio de Agrocom» rellena en green-900 con ícono verificado, «Independiente» o «Dueño de drones» neutras) y de estado de la negociación según los campos de la oferta («Aceptó tu precio», «Te contraofertó · ronda N», «Tu contraoferta · ronda N», más «Última ronda» si es definitiva); «Bs 85 /ha» en mono 26/700 y «Total / Bs 17.850» en mono 17/700 (el `monto_estimado` del servidor).
  - La primera tarjeta va desplegada y las demás muestran «Ver oferta» (secundario) y se despliegan al tocarlas; una sola desplegada a la vez, y sigue desplegada tras contraofertar (es el mismo piloto). Desplegada: cuánto se aparta de tu precio, tanque, distancia, cancelaciones, vencimiento, «Por qué ese precio», la nota, las fotos del dron, las rondas («Ronda 2 · Tú: Bs 100/ha») y las acciones: «Aceptar y adjudicar» (principal, ámbar), «Contraofertar» (secundario) y «Rechazar» (texto). En la última ronda no hay contraofertar y una línea lo explica. Si la respuesta le toca al piloto, «Esperando la respuesta de Piloto A».
  - Nota con candado: «Verás el nombre y teléfono del piloto cuando adjudiques.» Antes de adjudicar no se muestra nombre, teléfono ni foto del piloto, aunque el contrato los traiga: cada piloto es una letra estable mientras la pantalla está abierta (no cambia al reordenar, filtrar ni contraofertar). El perfil público del piloto no se abre desde aquí.
  - Aceptar pide confirmación: «¿Adjudicar a Piloto A?», el precio por hectárea, el total por las hectáreas y «Las demás ofertas se cierran y verás el nombre y teléfono del piloto.»; «Volver» o «Sí, adjudicar». Adjudicada, la app pasa al seguimiento.
  - Estados: cargando (esqueletos bajo la cabecera); vacío («Todavía no hay ofertas», o sin resultados con «Quitar filtros»); error y sin red al abrir (ícono, qué pasó y «Reintentar»); sin red con ofertas a la vista (aviso ámbar «Para aceptar, contraofertar o rechazar necesitas señal» y las acciones bloqueadas hasta volver a cargar); enviando (barra fina en la tarjeta y acciones bloqueadas, un segundo toque no hace nada); éxito (aviso de contraoferta enviada o de oferta rechazada; las rechazadas pasan a «Ofertas cerradas» con su letra); conflicto («La oferta cambió mientras decidías.» con el motivo del servidor, y la lista se vuelve a leer); cuenta sin aprobar (aviso ámbar; «Aceptar y adjudicar» y «Contraofertar» bloqueados, «Rechazar» disponible; el servidor decide con `403 cuenta_no_aprobada`).
- **09b Contraofertar (1j):** hoja inferior (`mostrarHojaInferiorCampo`, radio 32 arriba, manija). «Contraofertar a Piloto A» 22/800 y «Ronda N · tu respuesta reemplaza la oferta vigente» (N es la oferta vigente más uno, como numera el servidor). Dos casillas: «Su oferta / Bs 85/ha» y «Tu precio inicial / Bs 80/ha». Selector −/+ de a Bs 1 (`SelectorCantidadCampo`, botones de 52, «Bs 82» en mono 36/700, borde 1,5 green-700, «tu contraoferta por ha»); parte del punto medio entre las dos referencias, redondeado hacia abajo. «Total · 210 ha × Bs 82» con «Bs 17.220» en vivo (decimal exacto, solo para mostrar: el total lo calcula el servidor). «Mensaje (opcional)», que viaja como la justificación del precio (hasta 500 caracteres). Principal «Enviar contraoferta».
- **10 Seguimiento:** "48 / 120 ha" en mono 56, barra de 14 px y mosaico de fotos (+5 en ámbar). Timeline de 4 pasos: hecho en primary con ✓, actual con anillo ámbar, pendiente con borde. Tarjeta del piloto con botón Chat; ya adjudicado, el piloto lleva su nombre y su foto (en la demo, un avatar de relleno).
- **11 Chat:** burbujas de texto, burbuja con foto de 200 px de ancho, evento de sistema en píldora primaryContainer y campo de mensaje de 52 con botón de enviar circular.
- **12 Precio final:** ticket "POR CONFIRMAR" con 118 ha × 64 Bs/ha y "Bs 7.552" en mono 44. Avisos: ámbar (diferencia de ha) e info (pago directo). Botones "Confirmar precio final" y "Abrir un reclamo" (en error).
- **13 Calificar:** avatar de 80, 5 estrellas de 48 (ámbar), chips de atributos, comentario y "Enviar calificación".

**Piloto**
- **Acceso del piloto (fase 4, ADR 0029):** el mismo lenguaje del acceso del cliente, en el claro AAA del piloto y el oscuro de campo, objetivos de 56 dp.
  - **Portada** (`PortadaPilotoPantalla`): una sola foto a sangre (`portada_piloto_dron_fumigando.jpg`, apaisada en pantalla ancha), sin carrusel. Arriba, sobre `veloMarcaAaa`, la marca «DronAgro» con el distintivo «Piloto» (`EncabezadoDeMarca` sobre foto); al pie, sobre `veloTextoAaa`, el lema «Tu trabajo como piloto, también en el lote sin señal» 24/800 en blanco, el enlace «Qué puedes hacer como piloto» (abre `ListaDeCapacidades` en una hoja), el CTA ámbar «Ingresar» y «Soy piloto y quiero registrarme» en contorno blanco de la misma forma. Entre la foto y cada velo, un fundido de 32 sin texto. Igual en claro y oscuro (la foto manda); con el texto al 200 % el pie se desplaza y la marca queda fija.
  - **Ingreso** (`IngresoProveedorPantalla` en `LienzoAccesoPiloto`): marca, «Ingresa a tu cuenta» 24/800 y «Con tu usuario y tu contraseña.»; aviso animado (240 ms, sin movimiento con reducir movimiento): error en rojo, sin señal en alerta con el ícono de wifi tachado y lo escrito conservado, sesión vencida en alerta; usuario y contraseña con error por campo al intentar; CTA ámbar «Ingresar» (56); enlaces green-700 de 56 «Olvidé mi contraseña» y «¿Primera vez en DronAgro? Regístrate»; la nota de entorno como aviso al pie. En iPad horizontal, el panel de marca con la foto a la izquierda.
  - **Registro** (`RegistroProveedorPantalla`): la cabecera de «Publicar solicitud» — flecha del paso anterior (desde el paso 2), «Registro de piloto» 20/800 y «N de 4» en mono 13, ✕ «Cerrar el registro» a la derecha, botones de 56 — y debajo `IndicadorPasosCampo` (Tus datos, Licencia, Dron, Fotos); con el texto muy grande el título baja de línea y el indicador queda en barras. Cuerpo: marca compacta, título del paso (anunciado al cambiar) y su apoyo, aviso de error animado y los campos del catálogo con el error del servidor junto a su campo (un error devuelve al paso del campo). Pie anclado (`BarraAccionesCampo`) con un solo CTA ámbar: «Continuar», «Crear cuenta» o «Reintentar»; en Fotos, sin las tres obligatorias, la línea que dice cuáles faltan. Fotos del dron con `BotonSecundarioCampo` «Cámara»/«Galería». El gesto de volver retrocede un paso; la ✕ cierra. Abierto desde la portada, al cerrarse o con «Ya tienes una cuenta» → «Iniciar sesión» se llega al ingreso, no a la portada.
  - **En revisión** (fin del registro): círculo green-100 de 96 con el reloj de arena, «Tu registro está en revisión» y el detalle centrados; al pie «Verificar mi teléfono» (enlace green-700, opcional; el teléfono no se llama verificado hasta confirmar el código) y el CTA ámbar «Ingresar a la app».
  - Pendiente por contrato: correo de respaldo, «Soy mayor de 18 años» y la aceptación de términos con su versión en el registro del piloto (la API del alta del proveedor todavía no los recibe).
- **14 Mapa de solicitudes:** mapa a sangre con lotes (verde = abierto, ámbar = urgente) y pines de precio (el seleccionado en primary). Una solicitud que el cliente amplió y que es de otro departamento lleva la etiqueta «En otro departamento: Beni» (texto e ícono) en el pin, la lista y el detalle. Búsqueda en píldora de 56, filtros (con «Solo urgentes»; las urgentes van primero y llevan la insignia «Urgente · faltan N días») y hoja inferior con lote, cifras y los botones Contraofertar / Aceptar Bs 62.
- **15 Negociación:** cabecera "Ronda 4 de 5" con barra de segmentos, burbujas R1–R3 y aviso ámbar "Tu turno". Panel inferior con stepper (68 Bs/ha, total) y los botones Aceptar 65 / Enviar 68.
- **16 Mis ofertas:** pestañas segmentadas Activas / Ganadas / Cerradas. Tarjetas con chip de estado y cifras de cliente y tuyas; si es tu turno, la tarjeta lleva borde ámbar. El chip de estado de una oferta activa dice "Tu oferta está en cola" (con reloj), "El cliente la está viendo" o "En conversación", con texto además de ícono; nunca muestra posición ni cuántos esperan. Una oferta en cola se puede retirar.

**Perfiles**
- **Regla de un solo sitio (perfil y configuración).** Cada opción aparece una vez. La página del perfil lleva solo lo propio de la persona y de su cuenta; la configuración de la app en este teléfono va en el menú ⋮ de la cabecera del perfil (`MenuConfiguracionCampo`). No hay página «Ajustes», ni «Seguridad y cuenta», ni lápiz de editar junto al nombre, ni fila «Configuración». La bandeja de notificaciones es la campana (inicio del cliente, mapa del piloto) y no se repite en el perfil. La prueba `test/nucleo/ui/perfil_un_solo_sitio_test.dart` recorre perfil y menú en los dos flavors y falla si un destino se repite.

  | Destino | Cliente | Piloto |
  |---|---|---|
  | Apariencia (tema Claro / Oscuro, con vista previa) | Menú ⋮ → página Apariencia | Igual |
  | Notificaciones (canales: silenciar y horario) | Menú ⋮ → «Canales de notificación» | Igual |
  | Huella o rostro (ADR 0026) | Menú ⋮ → hoja inferior con el interruptor, solo si la app ofrece el desbloqueo | Igual |
  | Permisos del teléfono | Menú ⋮ → abre los ajustes de la app en el sistema | Igual |
  | Acerca de la app (nombre y versión, licencias) | Menú ⋮ → diálogo | Igual |
  | Datos personales | Perfil · Mi cuenta (si el servidor ofrece la función) | Igual |
  | Teléfono (confirmarlo con un código) | Perfil · Mi cuenta | Igual |
  | Cambiar contraseña | Perfil · Mi cuenta | Igual |
  | Verificación y documentos | — | Perfil · Mi cuenta |
  | Calificaciones recibidas | Perfil · Actividad (y el acceso rápido «Mis calificaciones» del inicio) | Perfil · Mi trabajo |
  | Contactos de referencia | Perfil · Actividad, solo si es empresa | — |
  | Mis drones · Hectáreas y zonas · Disponibilidad · Avisos de solicitudes | — | Perfil · Mi trabajo (disponibilidad con cuenta real; avisos con negociación) |
  | Eliminar mi cuenta (ADR 0025) | Perfil · Privacidad y datos | Igual |
  | Cerrar sesión (con confirmación) | Perfil, fila al pie | Igual |
  | Bandeja de notificaciones | Campana del inicio | Campana del mapa |

- **Plantilla de las páginas del perfil (`PaginaPerfilCampo`).** Toda página que se abre desde el Perfil o desde su menú ⋮ tiene la misma forma, la de Calificaciones: cabecera verde (`CabeceraVerdeCampo`) con la flecha de volver y el título 20/800, cuerpo sobre el fondo `bg` con margen de 16 y tarjetas o grupos de filas blancos sin borde de radio 18, y la acción principal (si la hay) anclada al pie como botón verde de marca en píldora (`BotonPrimarioCampo` con `tono: marca`). Las opciones que se eligen (canal del código, tema) se ven como las filas del perfil: casilla green-100 con el ícono y, elegida, fondo green-100 con borde de 1,5 en el acento y un check. Los estados finales (contraseña cambiada, solicitud enviada, cuenta conservada) llevan el círculo green-100 de 96 con el ícono, el título 20/800 y el detalle centrados. La tipografía es la misma en todas (`EscalaPaginaCampo`): título de sección 17/800, rótulo de grupo 12/700, texto de fila 14/700, secundario 14/500 y cuerpo 15/500 en el tono suave. Color 60/30/10: verde para la cabecera, las casillas, la selección y el botón principal; el ámbar solo como acento puntual (las estrellas doradas, un aviso de alerta con ícono), nunca en un botón de estas páginas; lo irreversible en el tono de error. El piloto usa la misma plantilla con la barra de su tema y su ámbar de modo campo.

  | Página | Desde | Acción principal al pie |
  |---|---|---|
  | Datos personales (formulario o solo lectura) | Perfil · Mi cuenta | «Guardar cambios» o «Solicitar un cambio» |
  | Solicitar un cambio | Datos personales | «Enviar solicitud»; luego «Listo» |
  | Cambiar contraseña (con código) | Perfil · Mi cuenta | «Enviar código», «Cambiar contraseña», «Volver a Ajustes» |
  | Cambiar contraseña (seguridad de la cuenta) | Perfil · Mi cuenta, si la app no compuso el flujo anterior | Tocar un canal envía el código; «Cambiar contraseña» |
  | Teléfono | Perfil · Mi cuenta | Hoja inferior con el mismo selector de canal |
  | Calificaciones | Perfil · Actividad | Ninguna |
  | Contactos de referencia | Perfil · Actividad (empresa) | «Agregar contacto» (hoja con «Guardar») |
  | Eliminar mi cuenta | Perfil · Privacidad y datos | «Continuar» en el tono de error |
  | Cuenta en eliminación | Puerta de la app (sin volver) | «Conservar mi cuenta» |
  | Apariencia | Menú ⋮ | Ninguna (elegir cambia el tema) |
  | Canales de notificación | Menú ⋮ | Ninguna (cada interruptor guarda) |

- **17 Perfil del cliente (pestaña Perfil):** cabecera verde con la foto del campo a sangre, insignia del estado de la cuenta arriba a la izquierda (ícono y texto: Aprobado, En revisión, Rechazado o Suspendido, como lo informa el servidor), menú ⋮ arriba a la derecha (íconos de 28 sobre la cabecera), avatar de 88 (un toque cambia la foto), nombre, «Cliente · empresa» y las cinco estrellas con el promedio, de solo lectura. Debajo, las cifras (lotes, servicios, hectáreas) en una superficie blanca sin borde y los grupos de filas: «Mi cuenta» (datos personales, teléfono, contraseña), «Actividad» (calificaciones y, si es empresa, contactos de referencia), «Privacidad y datos» (eliminar mi cuenta, en rojo) y, al pie, «Cerrar sesión». Cada grupo es un rótulo 12/700 en el tono secundario y una sola superficie de radio 18 sin borde con las filas separadas por un divisor que arranca tras el ícono; cada fila lleva la casilla de 36 en green-100 con el ícono de línea en green-900, título 14/700, detalle 14/500 y chevron, 48 de alto mínimo, y se encoge al presionarla. Sin acción principal ámbar: aquí no hay un CTA. Carga con esqueleto, error con «Reintentar»; la fila del teléfono muestra su propio error o sin red con «Toca para reintentar».
- **18 Perfil del proveedor (pestaña Perfil):** la misma estructura en modo campo: insignia de aprobación, menú ⋮, cifras (servicios, hectáreas, cancelación), el cuadro del estado de aprobación cuando no está aprobado, «Mi cuenta» (datos personales, teléfono, contraseña, «Verificación y documentos»: con cuenta real abre la página que sube lo que falta; en la demo, la de solo lectura), «Mi trabajo» (mis drones, calificaciones, hectáreas y zonas, disponibilidad y avisos de solicitudes con sus filtros), «Privacidad y datos» y «Cerrar sesión». Filas de 56 o más, grupos con el borde tenue de la tarjeta compacta. Los departamentos donde trabaja todavía no tienen pantalla propia en la app.
- **Calificaciones (cliente y piloto):** la misma `CalificacionesPantalla` en las dos apps: cuadro de resumen al estilo de las tiendas (`ResumenCalificacionesCampo`: estrella y promedio grande, «N calificaciones» y las barras 5→1 con su conteo) y una tarjeta por reseña (autor, estrellas, «hace N días», comentario). Usa la plantilla de las páginas del perfil; en el cliente: `CabeceraVerdeCampo` con la flecha de volver, tarjetas blancas sin borde, barras green-700 sobre green-100, estrellas llenas y vacías (en contorno) en el dorado vivo `estrella` (#F2B01E; complemento de la cifra, que es la que comunica la calificación), cifras en JetBrains Mono, el autor 14/700 en grafito y el comentario 15/500 en el tono suave (#5E6A64, 5,6:1 sobre blanco). El cliente ve las que le dieron los proveedores; el piloto, las que le dieron los clientes.
- **19 Perfil público del proveedor:** lo que ve el cliente. Chip "Licencia verificada", estadísticas, EQUIPO (dron y piloto), RESEÑAS y barra inferior con la oferta y el botón "Elegir".

**Estados**
- **20 Vacío:** icono en contenedor de 88, título, texto con un dato útil y CTA "Ver lotes en el mapa".
- **21 Error de envío:** banner ámbar sin señal, icono "!" en errorContainer y el mensaje "No se envió tu contraoferta" (queda guardada y se reenvía sola). Tabla de qué funciona sin red. Botones "Reintentar ahora" y "Volver a la negociación".

## Interactions & Behavior
- **Portadas:** avanzan solas cada 3,5 s; al tocar un punto se salta a esa slide y se reinicia el temporizador. Recomendado: pausar mientras el usuario arrastra, permitir el gesto de deslizar y respetar "reducir movimiento".
- **Negociación:** máximo 5 rondas y la quinta es definitiva. El stepper cambia de a ±1 Bs/ha y el total = ha × precio se recalcula en vivo.
- **Sin conexión:** las fotos y el avance funcionan sin red y quedan en cola. Las ofertas y el chat requieren red, con reintento automático. El banner de estado de red está siempre visible en ejecución.
- **Tema:** Claro u Oscuro, se elige en Apariencia (menú ⋮ del perfil) y se guarda en el teléfono; las dos apps arrancan en Claro.
- **Hojas inferiores:** arrastrables (manija de 36×4).

## State Management (sugerido)
Las variables mínimas son:
- tema;
- índice del carrusel;
- borrador de publicación (polígono, ha, cultivo, precio);
- negociación (rondas[], turno, precioPropuesto);
- ofertas[] y orden;
- servicio (haEjecutadas, fotos[], pasos);
- cola offline;
- estado de red;
- calificación.

## Páginas que convendría agregar
Estas pantallas aún no están diseñadas:
- En «Publicar solicitud», el interruptor apagado «Buscar también en otros departamentos» y su explicación («Tu solicitud también se ofrecerá a pilotos de otros departamentos. Podrás volver a tu departamento cuando quieras»).
- Alcance en el detalle de la solicitud (cliente): el botón «Buscar también en otros departamentos»; ya ampliada, el estado «Buscamos también en otros departamentos» con «Volver a mi departamento» y su confirmación; y la tarjeta de sugerencia de «Esperando piloto», junto con subir el precio y ampliar la fecha. Estados: cargando, sin red (no cambia), error, «Marca primero Volver a buscar» (solicitud «En acuerdo») y éxito.
- Departamentos donde trabaja (piloto): selección múltiple de los 9 departamentos, con el mínimo de uno, en el registro y en el perfil; estados de carga, error, sin red y éxito; solo lectura con «Los define tu empresa» para el piloto de una empresa.
- «En otro departamento» (piloto): etiqueta con texto e ícono en el pin, la lista, el detalle y la campana, con el texto de ayuda «El viaje y el costo los acuerdas con el cliente»; el aviso «Nueva solicitud en otro departamento», el estado vacío del mapa («Ves las solicitudes de los departamentos donde trabajas. Puedes cambiarlos en tu perfil») y el mensaje «Esta solicitud ya no está disponible» cuando el cliente vuelve a su departamento.
- Marcar la ubicación de una propiedad con un punto sobre el mapa (paso 1).
- Detalle de la oferta del lado del piloto antes de aceptar.
- Ejecución en modo campo del piloto: marcar avance y finalizar.
- Reclamo: motivo, evidencia y estado.
- Notificaciones.
- Historial de servicios.
- Verificación de identidad (ADR 0024), una por cuenta y en los dos flavors: selfie con cámara frontal sin galería, documento (tipo, número y foto), envío, y los estados sin enviar, en revisión, aprobada, rechazada con motivo y «verificada por la oficina»;; siempre se piden de nuevo, aunque la persona ya esté verificada con su otra cuenta.
- Registro con documento (tipo y número), teléfono, correo de respaldo y la casilla «Acepto los Términos y la Política de Privacidad» con los dos textos como enlaces (sin marcar de antemano), y la pantalla «Ya tienes una cuenta de cliente (o de proveedor)» con «Iniciar sesión» y «Recuperar mi acceso»; mensaje «Esta cuenta es de proveedor: ingresa en la app DronAgro Piloto» cuando se entra en la app equivocada; y estado de la cuenta en el perfil.
- Recuperar acceso (usuario, teléfono o correo; elegir WhatsApp, SMS o correo; código de 6 dígitos con cuenta regresiva de reenvío; contraseña nueva de 4 caracteres o más y usuario recuperado), cambiar contraseña con la sesión abierta, verificar el teléfono (hoja inferior, WhatsApp o SMS, opcional tras el registro) y en el perfil las filas de teléfono y contraseña («Mi cuenta»), «Eliminar mi cuenta» («Privacidad y datos», con su hoja de confirmación, el plazo de 7 días y la pantalla de cuenta en eliminación) y «Cerrar sesión»; huella o rostro va en el menú ⋮, con los estados de canal no disponible, código vencido o equivocado y demasiados intentos.
- Proveedor no aprobado: en lugar del mapa, el contador «Hay N solicitudes abiertas que no puedes ver hasta que te aprueben», con filtro por departamento y el camino a la verificación.
- Piloto de una empresa: invitaciones y código de empresa en el perfil del piloto, y «Mis pilotos» del encargado (invitar, aprobar, liberar).
- Equipo del servicio: integrantes opcionales dentro del formulario del equipo (piloto) y vista del equipo completo tras adjudicar (cliente).
- Privacidad y datos (Perfil): hoy solo «Eliminar mi cuenta» (ADR 0025). Faltan los enlaces a términos y privacidad, el contacto de soporte y «Cuentas bloqueadas»; cuando existan, los enlaces legales y la ayuda van en el menú ⋮ y «Cuentas bloqueadas» en este grupo.
- Eliminar mi cuenta, en cuatro pasos y una sola acción principal por pantalla: resumen de lo que se elimina y lo que se conserva con los impedimentos explicados (servicio en curso, reclamo abierto, incidencia grave, pilotos vinculados, registros sin sincronizar), contraseña y envío del código, código y botón destructivo, y confirmación con la fecha. Aparte, la pantalla de la cuenta en proceso de eliminación (única pantalla de esa sesión: «Conservar mi cuenta» y «Cerrar sesión»). Cinco estados cada una: carga, bloqueada, sin red, error y éxito.
- Chat con «Reportar» (hoja con motivo, detalle de hasta 280 caracteres y el aviso de que soporte podrá leer lo reportado; sirve para un mensaje, la conversación y una foto de avance) y «Bloquear» (confirmación con tres líneas de efecto; chat de solo lectura después); y «Cuentas bloqueadas» con su estado vacío «No bloqueaste a nadie».
- Botón de auxilio (SOS) y reporte de incidencia: número de emergencias primero, ubicación adjunta (la del dispositivo en el piloto; la del terreno del servicio y un texto opcional en el cliente) y estados sin red, que en el piloto quedan guardados y se sincronizan.
- Permisos con pantalla previa: cámara (selfie y documento, terreno y avance), fotos, ubicación (solo piloto: durante el servicio y para el SOS) y notificaciones, con los textos de ADR 0025, puntos 13 a 16.
- Registro: casilla «Soy mayor de 18 años» junto a la aceptación de términos y privacidad.

## Assets
- `prototipo/assets/mapa-santa-cruz.png`: captura satelital de Google Maps del centro de Santa Cruz que dio el cliente. **Solo para la demo**; en la app hay que usar un SDK de mapas.
- `prototipo/assets/fotos/`: fotos de Unsplash bajo la Licencia Unsplash, usadas como contenido de demo.
  - `dron1.jpg`: dron fumigando en surcos (DRONE EFT).
  - `dron2.jpg`: boquilla de pulverización (DRONE EFT).
  - `dron3.jpg`: dron esparciendo (DRONE EFT).
  - `piloto.jpg`: dron agrícola en tierra (DRONE EFT).
  - `tractor.jpg`: pulverizadora aérea (Marios Gkortsilas).
  - `campo.jpg`: vista aérea de una finca (Max Böttinger).
  - En producción, las fotos vienen del backend.
- Fuentes: Manrope y JetBrains Mono (Google Fonts, licencia OFL).

## Pendientes conocidos
- El texto secundario #68756D sobre bg #F3F5F1 queda en unos 4.3:1. Sobre surface blanco sí pasa AA. Hay que oscurecerlo un poco o limitarlo a superficies blancas.
- En algunas capturas el borde izquierdo del marco se corta en las pantallas con imagen a sangre. Es un defecto del método de captura, no del diseño.

## Files
- `prototipo/Agrocom Direcciones.dc.html` (+ `support.js`, `assets/`): prototipo de referencia con las 21 pantallas.
- `tokens/tokens.json`, `tokens/tokens.css`, `tokens/agrocom_tokens.dart`.
- `referencia/claro/` (23 imágenes, incluidas las 3 portadas), `referencia/oscuro/` (5) y `referencia/campo/` (3).
