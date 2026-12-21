# ADR 0029 — El operador adopta el lenguaje visual del cliente, en modo de campo

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` (ver nota de numeración en ADR 0001).

> **Enmienda 2026-12-21 (ADR 0060):** el ámbar `#F5A524` deja de ser solo la acción principal y pasa a ser el acento de las dos apps (paso en curso, indicador de la pestaña activa, distintivo de la app, insignias de «acción requerida» y marcador de la propiedad), con un acento por bloque y como máximo el 10 % de la pantalla. Nunca es texto sobre fondos claros (2,04:1 sobre blanco); el texto ámbar usa el rol nuevo `ambarTexto`, AA en el cliente y AAA en el claro del operador y en el oscuro.

## Contexto

El cliente tiene su propio claro desde el handoff «AgroYa Cliente» (ADR 0003, actualizado por las tareas de rediseño de inicio, propiedades y publicar solicitud): verde profundo `#0F3D2A` de identidad, verde bosque `#1B6B43` de acento, verde tenue `#E1EDE3` para chips, grafito `#1F2623` como texto y ámbar `#F5A524` solo en la acción principal. El operador (ADR 0008) seguía con la paleta Industrial AgTech original — verde agrícola `#347A36`, texto secundario `#5F6C65` — pensada antes de que existiera un claro propio del cliente. Dos lenguajes visuales sin relación entre sí, en dos apps que comparten cada tornillo del sistema (forma, espaciado, tipografía, movimiento) menos el color.

Esta fase (FASE 6) lleva al operador el lenguaje visual del cliente sin relajar lo que el operador no puede relajar: guantes, sol directo, el control remoto del dron (Android de gama media). El operador no tiene un modo «menos exigente»: su claro necesita el mismo contraste AAA (7:1) que antes solo pedía el modo oscuro fusionado con «campo» (ADR 0008).

## Decisión

### Paleta: `PaletaCampo.claroOperador`

Nueva paleta clara del flavor `operador`, con la misma familia de colores que `claroCliente` (mismo `fondo`, `superficie`, `grafito`, `ambar`, radios y formas), oscurecida donde hacía falta para que todo texto llegue a AAA sobre `fondo`, `superficie`, `superficieElevada` y `superficie2`. `PaletaCampo.deModo(modo, flavor: Flavor.operador)` la devuelve para el modo claro; el oscuro (ya AAA desde ADR 0008 y la fusión campo+oscuro) se mantiene sin cambios y sigue siendo común a los dos flavors.

| Rol | Cliente (AA) | Operador (AAA) | Ajuste |
|---|---|---|---|
| `texto` | `#1F2623` | `#1F2623` (sin cambio) | Ya AAA: 14,08:1 sobre `fondo`, 15,44:1 sobre `superficie` |
| `textoSecundario` | `#5E6A64` (5,14:1 / 5,64:1) | `#47504C` | 7,60:1 sobre `fondo`, 8,33:1 sobre `superficie`, 7,08:1 sobre `superficie2` |
| `acento` / `acentoTexto` / `exito` / `apoyo` | `#1B6B43` (5,93:1 / 6,50:1) | `#155535` | 8,03:1 / 8,81:1 / 7,49:1 (`superficie2`) / 7,31:1 (contenedor) |
| `alerta` | `#8A5A00` (5,40:1) | `#6B4600` | 7,65:1 / 8,40:1 / 7,14:1 / 7,43:1 (contenedor) |
| `error` | `#A12727` (6,75:1) | `#902323` | 7,81:1 / 8,57:1 / 7,28:1 / 7,18:1 (contenedor) |
| `info` | `#14577F` (7,09:1) | `#135379` | 7,53:1 / 8,26:1 / 7,02:1 / 7,11:1 (contenedor) |

Ratios medidos con `ContrasteWcag.ratio` (fórmula de luminancia relativa de WCAG 2.x), vigilados por el nuevo test `el claro del operador cumple AAA en todo texto` en `test/nucleo/ui/paleta_campo_test.dart`.

**Sin cambio** (ya cumplían o no son pares de texto):
- `sobreAmbar`/`ambar` (grafito sobre `#F5A524`): 7,57:1, ya AAA por coincidencia del handoff del cliente.
- `sobreAcentoContenedor` (verde profundo sobre verde tenue): 10,12:1.
- `bordeFuerte`, `estrella`: componentes gráficos, el umbral WCAG que les aplica es 3:1 (AA componente); WCAG no define un nivel AAA para bordes o íconos, solo para texto.
- `ambar` como relleno (fondo del botón principal, banners, pines): es un color de **fondo**, no de texto (documentado también en `sistema-visual.md` §2); no se le exige 7:1 contra la página porque nada lo exige contra WCAG — lo que sí es texto es `sobreAmbar`, ya AAA.
- `cabecera`, `navegacionActiva`, `papel*`: iguales al cliente; ya AAA o no son pares de texto crítico.

### Qué se conserva

- `TemaCampo()` del operador (sin nombre, el valor por omisión): botón principal 56 con radio píldora, botón secundario 56 con `altoBotonSecundario: ObjetivoTactilCampo.guantes`, sin cambios. El operador sigue en 56 dp como mínimo (72 en el oscuro/campo, vía `paleta.esCampo`); el `TemaCampo.cliente` (48/48) no se toca.
- El oscuro (`PaletaCampo.oscuro`): se mantiene tal cual. Acercarlo a la familia verde del cliente sin perder AAA queda fuera de esta fase — es un cambio de paleta de mayor alcance (toca el modo que comparten los dos flavors) que no tenía un motivo claro aparte de la estética, y el oscuro ya cumple el requisito duro (AAA).
- `PaletaCampo.claro` (la paleta Industrial AgTech original): se conserva sin modificar, porque la referencia directa una prueba fuera del alcance de esta fase (`test/nucleo/ui/perfil_ux_test.dart`, del lote de Perfil/Cuenta/Ajustes que reorganiza otro agente en paralelo). `deModo` ya no la devuelve para ningún flavor.

### Componentes: convergencia con el catálogo del cliente

Las pantallas priorizadas (mapa de solicitudes, negociación/ofertar, contratos) ya leían exclusivamente roles de `PaletaCampo` y tokens de `EspaciadoCampo`/`RadioCampo`/`TipografiaCampo` — ningún color ni medida literal — así que el cambio de paleta las alcanza sin tocarlas. El trabajo de esta fase fue reemplazar las piezas que construían la misma idea por su cuenta en vez de usar el átomo u organismo que ya existe en el catálogo compartido:

- **`OutlinedButton` suelto → `BotonSecundarioCampo`.** El tema global de `OutlinedButton` (borde `bordeFuerte` opaco) y el átomo `BotonSecundarioCampo` (borde `texto` al 20 % de alfa en el operador) no pintan igual: dos look distintos para la misma acción secundaria según qué pantalla la escribiera a mano. Se migró: «Contraofertar» y «Ver más solicitudes» (mapa de solicitudes), «Aceptar» (negociación), «Contraofertar el precio» (detalle de la solicitud), «Marcar avance», «Finalizar servicio» y «Compartir ubicación» (servicio en el lote). Los `TextButton` de acción destructiva (texto en `error`: «Rechazar», «Retirar oferta») y los de acción terciaria simple («Ver detalle del lote», «Ahora no», «Actualizar»/«Ver» de la distancia) se dejaron: coinciden con el patrón ya documentado «texto (primary) / destructivo (texto en error)» de `sistema-visual.md` §6 y no tienen un átomo propio en el catálogo.
- **Burbuja de chat a mano → `BurbujaTextoChatCampo`.** El chat del operador (`chat_pantalla.dart`) dibujaba su propia burbuja (rectángulo redondeado sin cola) con los mismos roles de paleta que ya usa `BurbujaTextoChatCampo` (`lib/nucleo/ui/componentes/chat_campo.dart`, sobre el paquete `chat_bubbles`, ya aprobado y en uso por el chat del cliente). Se migró a ese componente compartido: misma forma de burbuja con cola en las dos apps, cero piezas nuevas.
- **`SelectorCantidadCampo` para el precio por hectárea — evaluado y descartado por ahora.** El panel de negociación usaba `StepperCampo` (borrado después por falta de uso) (±1, enteros) para el precio por hectárea; `SelectorCantidadCampo` (con `Decimal`, prefijo «Bs» y estilo `cifraHeroe`) es el átomo que usa el cliente para el mismo tipo de dato en «Publicar solicitud» y en la idea de «Contraofertar» del handoff. No se migró: `SelectorCantidadCampo.lado` por omisión es 48 (`ObjetivoTactilCampo.minimo`, el mínimo del cliente) y su variante de precio (`ladoPrecio`, 52) sigue bajo el piso de 56 que el operador no puede relajar; migrar bien exige pasar `lado` explícito por llamada (56 o 72 según `paleta.esCampo`) y cambiar el tipo del precio del cubit de `int` a algo que hable con `Decimal` en la vista — más que «wiring visual» para esta fase. Queda documentado como pendiente, no como pieza rota.
- **`InterruptorCampo` — hallazgo, no se usa (después se borró del código).** Al evaluarlo para los interruptores de Avisos del operador se encontró que pinta con `ColoresCampo.acentoHoja`/`fondoProfundo`/`textoPrincipal`/`superficie` literales (la paleta oscura original de ADR 0008, de antes de que existiera un claro), sin pasar por `PaletaCampo`: en claro se vería con los colores del oscuro. No tiene ningún uso en el código (`grep` no encuentra otro sitio que lo instancie). Se deja tal cual — corregirlo es una tarea de catálogo, no de esta migración — y `avisos_pantalla.dart` sigue con el `Switch`/`FilterChip`/`ChoiceChip` de Material, que sí heredan el `ColorScheme` construido desde `PaletaCampo` en `AgrocomThemeCampo.construir()` y se ven bien en los dos modos.
- **Mapa de solicitudes, mis ofertas y el mapa del lote completo**: ya usaban `MapaLote`, `ChipEstadoMarketplace`, `SuperficieMarketplace`, `EsqueletoCampo`, `CifraCampo`, `PestanasCampo`, `HojaArrastrableCampo`, `BannerSinSenalCampo` — ningún cambio de pieza, solo heredan la paleta nueva.
- **`MapaLoteCompletoPantalla` — evaluado y descartado por ahora.** Su propio comentario señala que es «el punto de integración» de `MapaExpandibleCampo` (el organismo compartido con el cliente). No se migró: `MapaExpandibleCampo` no tiene un parámetro `pie` (a diferencia de `MapaConHojaCampo`), así que cambiar el cuerpo de esta pantalla a ese organismo perdería la franja de `DistanciaAlLoteVista` que hoy se ve debajo del mapa — una regresión funcional, no solo visual. Sumarle un `pie` a `MapaExpandibleCampo` es un cambio al organismo compartido (afecta también al cliente) fuera del alcance de «solo presentación del operador» de esta fase.

### Pantallas pendientes

El **acceso y registro del proveedor** (`acceso_pantallas.dart`, `portada_operador_pantalla.dart`, `registro_proveedor_pantalla.dart`) ya pasó (fase 4): portada fotográfica con velos AAA, ingreso en `LienzoAccesoOperador` y registro con la cabecera y el `IndicadorPasosCampo` de «Publicar solicitud» y el CTA anclado; detalle en `especificacion-pantallas.md` («Acceso del operador»). Le falta, por contrato, el correo de respaldo, la declaración de mayor de 18 y la aceptación de términos con su versión.

**Perfil, Cuenta, Ajustes, Apariencia y Mis drones** ya tienen el lenguaje del cliente: el Perfil del operador usa la cabecera de perfil del cliente y todas sus páginas usan `PaginaPerfilCampo` con la cabecera verde y el botón principal verde de marca en los dos flavors. Cabecera en el oscuro de campo: se queda en el verde de cabecera común `#24562F` (no en green-900 `#0F3D2A`, que sobre el fondo `#0F1A13` casi no se distingue), con el título en blanco (8,6:1, AAA) y sin texto secundario dentro de la banda de una página (el secundario de cabecera mide 6,4:1). En la cabecera del perfil el velo verde se cierra al 94 % desde el 45 % del alto y el detalle va en blanco pleno: AAA aun sobre el verde más vivo del pasto o un píxel blanco de la foto (`test/nucleo/ui/perfil_ux_test.dart`). Detalle en `docs/diseno/especificacion-pantallas.md` (Perfiles) y `docs/diseno/componentes.md` §10. Paso a paso para quien las retome:

1. Leer este ADR y `docs/diseno/sistema-visual.md` §2 y §8 antes de tocar nada.
2. Confirmar que la pantalla ya lee `context.paleta`/`context.temaCampo` y los tokens de `EspaciadoCampo`/`RadioCampo`/`TipografiaCampo` (si declara un color o una medida literal, corregir eso primero: lo vigila `test/nucleo/ui/tokens_sin_sueltos_test.dart`).
3. Buscar botones, chips o tarjetas armados a mano que dupliquen un átomo o molécula ya documentado en `docs/diseno/componentes.md` §10 y reemplazarlos, igual que en esta fase.
4. Regenerar solo los goldens de esa pantalla (`flutter test --update-goldens --plain-name "<grupo>" <archivo>`, nunca el directorio entero) y mirarlos.
5. No usar `InterruptorCampo`: se borró; los interruptores son el `Switch` de Material.

## Alternativas descartadas

- **Un solo claro para los dos flavors.** Perdería el margen AAA que el operador necesita siempre, no solo en su modo oscuro; el cliente no necesita pagar ese costo de contraste en interiores y con buena luz.
- **Acercar también el oscuro a la familia verde del cliente en esta fase.** Sin un motivo de accesibilidad (ya es AAA) ni un pedido explícito, es un cambio de mayor alcance (toca el modo compartido) que no aporta a la prioridad de esta fase.
- **Migrar todas las pantallas del operador de una sola vez.** El pedido fue priorizar inicio/mapa, ofertar/negociación y contratos; forzar todas en el mismo cambio hubiera bajado la calidad de la revisión y mezclado zonas que otro agente está tocando en paralelo (Perfil, Cuenta, Ajustes).

## Consecuencias

- `test/nucleo/ui/paleta_campo_test.dart` gana un test dedicado que exige AAA en todo el claro del operador (espejo del que ya existía para el oscuro); un cambio futuro a `claroOperador` que baje de 7:1 lo hace fallar antes de llegar a una pantalla real.
- Los goldens de `test/ui/ui_negociacion_operador/` (mapa de solicitudes, negociación, mis ofertas, detalle de la solicitud, chat, avisos y contratos) se regeneraron con el nuevo diseño. Los de **Ingreso y registro** (`lote_y_acceso_test.dart`, grupo «Ingreso y registro») y los del acceso del operador en `test/ui/ui_pantallas_acceso/` (grupo «acceso del operador · goldens»: portada, ingreso, registro y en revisión, en claro y oscuro, 360 y 412, al 100 y 200 %) se regeneraron en la fase 4.
- ADR 0008 queda «revisada por 0029» en lo que toca al claro del operador; sus tokens de alto contraste (ADR 0008) y el oscuro siguen vigentes sin cambios.

### Revisión: cabecera del perfil en claro (2026-11-30)

El dueño vio la cabecera del perfil del operador demasiado oscura y opaca frente a la del cliente. En claro, el operador usa ahora la misma cabecera que el cliente: `cabecera` de `PaletaCampo.claroOperador` es green-900 `#0F3D2A` (el mismo del cliente) y `CabeceraPerfilCampo` aplica el velo suave del cliente, que deja ver la textura de pasto y la foto. El velo denso (`opacidadVeloOperador`, 94 % desde el 45 % del alto) y la insignia sólida quedan solo para el oscuro de campo, que es el modo para leer a pleno sol. Sobre la foto, en claro, el texto del perfil comparte el contraste del cliente y no se le exige AAA en cada píxel; es una decisión revisable si en campo se lee mal.

### Revisión: un solo verde en las dos apps (2026-11-30)

El dueño pidió respetar el verde del cliente también en el operador. En `PaletaCampo.claroOperador`, `acento`, `apoyo`, `acentoTexto`, `exito` y `acentoHover` pasan de `verdeBosqueOperador` `#155535` a green-700 `#1B6B43`, el del cliente, y la cabecera es green-900 `#0F3D2A`. El precio es contraste: el texto verde sobre blanco y el blanco sobre el botón verde miden 6,5:1 (AA), no 7:1 (AAA). Se acepta porque es una identidad de marca y el texto de lectura (grafito, secundario, alertas, errores) sigue en AAA; el oscuro de campo, el modo para pleno sol, conserva AAA en todo. Lo vigila `test/nucleo/ui/paleta_campo_test.dart`.
