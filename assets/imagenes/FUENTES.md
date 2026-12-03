# Procedencia de las imágenes de `assets/imagenes/`

Registro de origen/licencia — para poder mostrarlo si alguna vez se cuestiona el uso de una imagen en el APK. Las cinco fotos de fondo las aportó el dueño el 14/9/2026 (reemplazan a las tres de Pexels de la ronda 1, que se retiraron del repo ese mismo día).

**Pendiente del dueño**: completar la columna "Fuente / licencia" de cada foto. Dos de los archivos originales (`0S3B9601`, `BI5A3485`, con sufijo `-scaled`) tienen nombre de cámara pasado por un sitio web, y los otros tres tienen nombre de descarga (`DJ4`, `Drone-DJI-Agras-T50`, `NuWay_Ag-Merch...`); mientras no se registre de dónde salieron y bajo qué licencia, no conviene publicar un APK con ellas fuera del equipo.

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso |
|---|---|---|---|
| `fondo_dron_pulverizando.jpg` | `BI5A3485-scaled.webp` | _a completar_ | Fondo pleno del login |
| `fondo_dron_pulverizando_vertical.jpg` | `DJ4.jpg` | _a completar_ | Fondo pleno del onboarding (formato vertical) |
| `fondo_dron_agras_t50.jpg` | `Drone-DJI-Agras-T50.jpg` | _a completar_ | Franja superior de inicio |
| `fondo_dron_sobre_agua.jpg` | `0S3B9601-scaled.webp` | _a completar_ | Franja superior de vinculación de dispositivo (vitrina) |
| `fondo_equipo_dron.jpg` | `NuWay_Ag-Merch_Update-55389_-_Square.webp` | _a completar_ | Reservada: pantallas de equipos/baterías (HU-80) |
| `perfil_operador_dron.jpg` | `T-20-2.jpg` (aportada por el dueño el 27/11/2026) | _a completar_ | Fondo de la cabecera del perfil del operador |
| `perfil_cliente_campo.jpg` | `como-conquistar-a-un-nuevo-cliente-en-el-agro.jpg` (aportada por el dueño el 27/11/2026) | _a completar_ | Fondo de la cabecera del perfil del cliente |
| `agrocom_logo.png` | — | Marca propia de Agrocom SRL | Logo en pantalla y origen del ícono del launcher |

Uso: fondos decorativos de pantallas del modo campo (ADR 0008) — nunca como evidencia de un trabajo real ("sin captura no cierra", invariante 8 de `CLAUDE.md`: la evidencia siempre la captura el operador/auxiliar en el momento).

Todas convertidas a JPEG y redimensionadas a ancho máx. 1000-1200 px (Pillow, `LANCZOS`, calidad 72-78) desde el original — quedaron entre 73 y 244 KB cada una, apto para el RC de gama media/baja (mismo criterio de peso que ADR 0003). Los `.webp` no se conservan en el repo: el APK empaqueta toda la carpeta (`pubspec.yaml`, `assets/imagenes/`) y un original de 2560 px duplicaría el peso sin ganancia en pantalla.

Las rutas se leen de `ImagenesCampo` (`lib/nucleo/ui/imagenes_campo.dart`) y se pintan siempre a través de `FondoFotoCampo`, nunca con un `Image.asset` suelto por pantalla. Hoy las usa la vista previa del modo campo (`lib/nucleo/ui/vitrina_campo/`, solo `kDebugMode`); la primera pantalla real que las adopta es el login (segunda mitad de TE-15).


## Fotos del cliente (handoff «AgroYa Cliente», 29/11/2026)

Aportadas por el dueño, descargadas de internet. **Licencia de uso comercial por verificar** antes de publicar un APK o IPA fuera del equipo. Convertidas a JPEG (Pillow, `LANCZOS`, calidad 78), ancho máximo 1200 px la apaisada y 600 px las miniaturas; todas por debajo de 300 KB.

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso |
|---|---|---|---|
| `dron_montana.jpg` | `dron-montana.jpg` (`141115bc1fd2597a4aa6151837f0b100@origin.jpg`) | Licencia de uso comercial por verificar | Tarjeta destacada del inicio del cliente |
| `cultivo_soya.jpg` | `cultivo-brotes.webp` (`20240605_153127324_iOS-cropped-long-scaled.webp`) | Licencia de uso comercial por verificar | «Mis campos»: soya |
| `cultivo_trigo.jpg` | `campo-tractor.jpg` (`f.elconfidencial.com_original_…jpg`) | Licencia de uso comercial por verificar | «Mis campos»: trigo (provisional, no muestra trigo) |
| `cultivo_maiz.jpg` | `dron-maiz-atardecer.jpg` (`Agras-T50-pulverizando-milho-1024x575.jpg`) | Licencia de uso comercial por verificar | «Mis campos»: maíz |
| `cultivo_generico.jpg` | `dron-campo-verde.png` (`6a3e83d4c263c9765d3bb43a2dff4ff6.png`) | Licencia de uso comercial por verificar | «Mis campos»: cultivo sin foto propia |

## Fotos del acceso del operador (fase 4, 30/11/2026)

Aportadas por el dueño en `~/Desktop/drones`, descargadas de internet. **Licencia por verificar** antes de publicar un APK fuera del equipo. Salen del mismo original que `cultivo_generico.jpg` (Agras pulverizando un cultivo verde, 1993×1267), a tamaño completo: es la única del lote con el dron en primer plano y el rocío visible, y su parte alta (cerros oscuros) deja leer la marca. Convertidas a JPEG con Pillow (`LANCZOS`, calidad 76, progresivo).

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso | Peso |
|---|---|---|---|---|
| `portada_operador_dron_fumigando.jpg` | `6a3e83d4c263c9765d3bb43a2dff4ff6.png` (recorte vertical 0,6 centrado en el dron, 720×1200) | Licencia por verificar | Portada del operador en teléfono y panel de marca del ingreso en iPad horizontal | 85 KB |
| `portada_operador_dron_fumigando_ancha.jpg` | `6a3e83d4c263c9765d3bb43a2dff4ff6.png` (completa, 1200×763) | Licencia por verificar | Portada del operador en pantalla ancha | 94 KB |

## Fotos del trabajo del operador (FASE 2 del rediseño del operador, 30/11/2026)

Aportadas por el dueño (carpeta `drones`), descargadas de internet. **Licencia de uso comercial por verificar** antes de publicar un APK o IPA fuera del equipo. Convertidas a JPEG con `sips` (calidad 75, ancho máximo 1000 px); las dos por debajo de 300 KB.

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso |
|---|---|---|---|
| `dron_preparacion.jpg` | `Fumigacion-con-dron-fortalece-el-manejo-de-cultivos1-1200x800.jpeg` | Licencia de uso comercial por verificar | Preparación del equipo y vacío de la pestaña Servicio del operador |
| `mando_rc.jpg` | `Fumigacion-con-dron-fortalece-el-manejo-de-cultivos2.jpeg` | Licencia de uso comercial por verificar | Vacío de «Mis ofertas» del operador |

## Fotos de «Mis drones» (operador, 30/11/2026)

Aportadas por el dueño, descargadas de internet. **Licencia de uso comercial por verificar** antes de publicar un APK o IPA fuera del equipo. Convertida a JPEG (`sips`, calidad 78), ancho máximo 800 px, por debajo de 300 KB. Se lee de `ImagenesCampo.dronEnTierra` / `ImagenesCampo.deDron`.

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso |
|---|---|---|---|
| `dron_en_tierra.jpg` | `Fumigacion-con-dron-fortalece-el-manejo-de-cultivos1-1200x800.jpeg` | Licencia de uso comercial por verificar | «Mis drones»: foto de referencia de un dron sin foto propia del modelo (el T50 usa `fondo_dron_agras_t50.jpg`) |

## Fotos del mercado del operador (fase 1 del rediseño del operador, 30/11/2026)

Aportadas por el dueño, descargadas de internet. **Licencia por verificar** antes de publicar un APK o IPA fuera del equipo. Convertida a JPEG con `sips` (calidad 70), ancho 800 px; por debajo de 300 KB.

| Archivo | Archivo original (nombre con el que llegó) | Fuente / licencia | Uso |
|---|---|---|---|
| `operador_cargando_dron.jpg` | `Fumigacion-con-dron-fortalece-el-manejo-de-cultivos1-1200x800.jpeg` | Licencia por verificar | Vacío del mercado del operador («No hay solicitudes abiertas») |
