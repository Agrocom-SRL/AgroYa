# ADR 0019 — Sistema visual del marketplace y librerías de interfaz

**Estado:** Aceptada (decisión revisable); las filas «Mapas» y «Gráficos» y la tabla de uso se corrigen según los ADR 0032 (Google Maps) y 0033; los goldens se validan en la Mac local, no en GitHub (enmienda del 2026-12-10) · **Serie:** ADR propios de `AgroYa`.

## Contexto

La interfaz móvil es la fortaleza del producto: un marketplace de fumigación con drones en dos flavors (`cliente` y `operador`) sobre Android, iOS y iPad. El sistema visual (`docs/diseno/sistema-visual.md`) necesita un conjunto de tokens, un tema por modo y una decisión explícita sobre qué librerías de terceros se adoptan. Criterio: la mejor interfaz con la menor carga; cada dependencia paga su peso, sus riesgos de mantenimiento y su superficie de actualización, y el lote no tiene señal, así que nada depende de la red para renderizar.

## Decisión

### Tokens y tema (sin dependencias nuevas)

- `PaletaCampo` (`ThemeExtension`) con roles semánticos en tres modos: claro, oscuro y campo. Contraste WCAG verificado por test.
- `AgrocomThemeCampo.construir({modo})` genera `ColorScheme`, `TextTheme`, botones, navegación y extensiones (`TemaCampo`, `PaletaCampo`). Sin argumentos devuelve el modo campo.
- `EspaciadoCampo`, `ObjetivoTactilCampo`, `ElevacionCampo`, `MovimientoCampo` (duraciones, curvas, reducción de movimiento), `HapticaCampo` (sobre `HapticFeedback` del SDK) y `ClasePantallaCampo` (adaptativo).
- Componentes propios: esqueleto, calificación, oferta entrante, navegación adaptativa.

### Librerías evaluadas

Datos de pub.dev al 23/11/2026 (versión, publicación, puntos pub, licencia); compatibilidad con Flutter 3.47.

| Necesidad | Candidata | Datos | Decisión |
|---|---|---|---|
| Animación | `flutter_animate` 4.5.2 | Publicada 25/11/2024, 150/160, BSD-3, Flutter Favorite | **Descartada.** Sin publicación en casi dos años; las animaciones implícitas del SDK y `MovimientoCampo` cubren todos los casos del sistema. |
| Animación | `lottie` 3.8.2 | Publicada 02/11/2026, 160/160, MIT, exige Flutter >= 3.47 | **Se mantiene** (decisión del dueño). Es para animaciones de estado vacío o éxito; aún no hay un asset ni un import. |
| Animación | `rive` 0.14.11 | Publicada 03/08/2026, 140/160, MIT | **Descartada.** Runtime nativo más pesado y API aún en 0.x; Lottie cubre el caso con menos riesgo. |
| Gráficos | `fl_chart` 1.3.1 | Publicada 09/11/2026, 150/160, MIT | **Se mantiene** (decisión del dueño), para las estadísticas que vendrán. Hoy `BarrasMesCampo` es propio y alcanza para las barras por mes. |
| Mapas | `flutter_map` 8.3.2 | Publicada 27/08/2026, 150/160, BSD-3, solo Dart | **Sustituida por Google Maps** (ADR 0032) y **retirada** del proyecto con `latlong2` (ADR 0033). Se eligió en la beta por no pedir llave de API; las teselas públicas de OpenStreetMap no sirven para una app publicada. |
| Mapas | `google_maps_flutter` 2.19.0 | Publicada 14/10/2026, 140/160, BSD-3 | **Elegida** (ADR 0032): único motor de mapas de las dos apps. Exige una llave por plataforma y facturación por uso; sin llave no hay mapa. |
| Mapas | `mapbox_maps_flutter` 3.35.2 | Publicada 20/11/2026, 160/160 | **Descartada por ahora.** SDK nativo pesado, cuenta y token por uso, 386 likes (adopción baja). Es la alternativa si Google Maps no alcanza. |
| Hojas modales | `wolt_modal_sheet` 0.12.0 | Publicada 27/10/2026, 160/160, MIT, API 0.x | **Descartada.** `showModalBottomSheet` y `DraggableScrollableSheet` del SDK cubren la oferta entrante y el seguimiento; la API 0.x no justifica la dependencia. |
| Esqueletos | `skeletonizer` 3.0.0 | Publicada 11/09/2026, 160/160, MIT | **Elegida.** Se usa en `EsqueletoListaCampo` (`lib/nucleo/ui/componentes/`); `EsqueletoCampo` propio respeta movimiento reducido y la paleta. |
| Esqueletos | `shimmer` 4.0.0 | Publicada 21/08/2026, 160/160 | **Descartada** por la misma razón. |
| Adaptativo | `flutter_adaptive_scaffold` 0.3.3+1 | Última publicación 06/05/2025, 140/160 | **Descartada.** Sin publicación en más de un año; `NavigationBar`, `NavigationRail` y `ClasePantallaCampo` lo resuelven. |
| Tipografía | `google_fonts` 9.0.0 | Publicada 28/09/2026, 160/160 | **Descartada.** Descarga fuentes por red; en el lote no hay red. Manrope y JetBrains Mono se empaquetan. |
| Háptica | paquetes de háptica | — | **Descartados.** `HapticFeedback` del SDK cubre selección, impacto medio y pesado en iOS y Android. |

### Política

Una librería entra cuando existe la pantalla que la usa, con su versión fijada por `pubspec.lock`. Las de interfaz que están en `pubspec.yaml` y dónde se usan:

| Librería | Dónde se usa |
|---|---|
| `google_maps_flutter` | Todos los mapas de las dos apps (ADR 0032) |
| `skeletonizer` | Esqueletos de carga de listas (`EsqueletoListaCampo`) |

`flutter_animate` queda descartada.

## Consecuencias

- Peso: dos dependencias de interfaz (`google_maps_flutter`, `skeletonizer`); el resto del sistema es código propio. `flutter_map` con `latlong2` se retiran del `pubspec` (ADR 0033).
- Los golden tests se generan y comparan en macOS y se omiten en Linux (el render de texto difiere). **Enmienda del 2026-12-10: GitHub ya no los corre.** El job `goldens-macos` (runner `macos-26`) se retiró de `ci.yml` y del check requerido `flutter-tests`, porque la falta de máquina macOS hacía esperar a los PR más de una hora. **La referencia es la Mac local de quien cambia la UI**: `bin/verify` compara en ella los goldens afectados (los jobs de Linux siguen cubriendo los tests de comportamiento y de contraste) y `bin/tests-goldens --actualizar` los regenera; el PNG regenerado se revisa y se commitea en el mismo PR. Otra Mac (por ejemplo, una Intel) renderiza igual el texto y el layout, pero rasteriza distinto los desenfoques sobre fotos (un nivel de color en hasta el 4,3 % de los píxeles) y algunas sombras (hasta el 0,27 % de los píxeles con más de 8 niveles). Por eso, fuera de la CI, `test/flutter_test_config.dart` cuenta como distinto solo el píxel que cambia más de 8 niveles en algún canal y tolera hasta el 0,3 % de esos píxeles. Costo aceptado: ya no hay un segundo juez, así que un golden desactualizado o regenerado en una Mac distinta puede llegar a `develop` sin que nadie lo detecte en GitHub (la situación previa a la enmienda de diciembre de 2026 que había introducido el job).
- Los widgets del catálogo `*Campo` anteriores leen `ColoresCampo` (modo campo); los componentes nuevos leen `PaletaCampo` y funcionan en los tres modos. La migración del resto del catálogo a `PaletaCampo` es incremental, pantalla por pantalla.
- El proyecto `ios/` define un esquema Xcode por flavor (`cliente` y `operador`), con identificador de paquete `com.agrocom.agroya.<flavor>` y soporte de iPad.
