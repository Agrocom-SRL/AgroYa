# Cola de tareas automatizables

Este es el backlog que `bin/ciclo` consume solo (ver [automatizacion_desarrollo.md](automatizacion_desarrollo.md)). Cada fila tiene un **criterio de aceptación ejecutable por comando**; la planificación de `bin/ciclo` escribe el prompt de la tarea que sigue en `prompts/NN-*.md` a partir de `prompts/plantillas/`, y el prompt de una tarea cerrada se borra (queda en git): es lo único que puede avanzar sin que nadie mire la pantalla. El alcance de negocio de cada tarea está en [plan_sprints.md](plan_sprints.md).

La cola en ejecución es `runs/cola.txt` (ids, uno por línea, en orden). `runs/` no se versiona; es la bitácora local de lo que ya corrió, así que un id no se reutiliza aunque su prompt se borre. Esta tabla es su versión legible. La numeración de la cola del marketplace arranca en `30`.

## Orden de ejecución

El orden respeta dependencias: primero el flavor, después el sistema visual, luego las funciones y, al final, el pulido de cada pantalla.

| Id | Tarea | Crítica | Criterio de aceptación (comando) | Estado |
|---|---|---|---|---|
| 30 | Flavor `cliente`: Gradle, `main_cliente.dart`, `applicationId` `com.agrocom.agroya.cliente` | no | `./bin/verify`; `flutter build apk --debug --flavor cliente -t lib/main_cliente.dart`; test de reglas de importación | Hecha (#81) |
| 31 | Adaptación del esquema `drift` al servicio asignado (migración sin pérdida de datos) | **sí** | sin criterio: tarea retirada | **RETIRADA, no se reimplementa** (ADR 0030): la app no guarda datos de campo ni registra la ejecución |
| 32 | Sistema de diseño: tokens, tema del cliente, componentes y base de golden tests | no | `./bin/verify`; `flutter test test/ui`; test de tokens | Hecha (#79) |
| 33 | Registro e inicio de sesión de cliente y de proveedor | no | `./bin/verify`; tests de `auth` por flavor | Hecha para `operador`: ingreso por usuario y alta del operador independiente contra la API (ADR 0018); acceso del cliente contra la API (ADR 0015) |
| 34 | Servicios adjudicados del operador (lista y detalle sin red) | **sí** | sin criterio: tarea retirada | **RETIRADA, no se reimplementa** (ADR 0030): la app no guarda datos de campo ni registra la ejecución |
| 35 | Dron como vehículo del proveedor (con ciclos de batería) | no | `./bin/verify`; `flutter test test/operador` | Hecha para `operador`: lista de drones con sus fotos y alta con fotos contra la API (ADR 0018); falta agregar un dron después del alta |
| 36 | Perfil y documentos del proveedor | no | `./bin/verify`; `flutter test test/operador` | Perfil contra la API hecho (ADR 0018); faltan documentos y hectáreas por mes |
| 37 | Negociación del operador: mapa de solicitudes, oferta, contraoferta y chat con red | **sí** | `./bin/verify`; `flutter test test/operador test/ui/ui_negociacion_operador`; sin `cola_sync` en `lib/operador/negociacion` | Hecha (ADR 0018) |
| 38 | Solicitar servicio: lote en el mapa, hectáreas, producto y fecha | no | `./bin/verify`; `flutter test test/cliente/solicitar`; reglas de importación | Hecha (#86); repositorios demo y de red (ADR 0013 y 0014) |
| 39 | Seguimiento del servicio: avance, fotos, mensajes y última ubicación del operador | no | sin criterio: tarea retirada | **RETIRADA, no se reimplementa** (ADR 0030): la app no guarda datos de campo ni registra la ejecución |
| 40 | Calificar al proveedor y ver la calificación recibida | no | `./bin/verify`; tests de calificación | Hecha (#85); repositorios demo y de red (ADR 0013 y 0030) |
| 41 | UI premium de acceso del cliente | no | `./bin/verify`; goldens de `ui_acceso_cliente` | Hecha (#82) |
| 42 | UI premium de solicitar servicio | no | `./bin/verify`; goldens de `ui_solicitar_servicio` | Hecha (#86) |
| 43 | UI premium de ofertas, seguimiento y calificación del cliente | no | `./bin/verify`; goldens de `ui_negociacion_cliente` | Hecha (#85) |
| 44 | UI premium del mapa de solicitudes, el detalle y mis ofertas del operador | no | `./bin/verify`; goldens de `ui_negociacion_operador` | Hecha (ADR 0018) |
| 45 | UI premium de perfil, documentos y drones | no | `./bin/verify`; goldens de `ui_perfil_dron` | Hecha (#83) |
| 46 | UI premium del servicio adjudicado y las fotos de avance | no | sin criterio: tarea retirada | **RETIRADA, no se reimplementa** (ADR 0030): la app no guarda datos de campo ni registra la ejecución |
| 47 | Pase transversal de UI: estados, accesibilidad y consistencia | no | `./bin/verify`; goldens de `ui_pase_transversal` | Parcial: QA visual, auditoría de accesibilidad automática y correcciones hechas (ver [informe-avance.md](informe-avance.md)); falta la suite de goldens `ui_pase_transversal` |
| 48 | Contrato en ejecución, rescisión con penalización y «Trabajo terminado» (cliente y operador) | **sí** | `./bin/verify`; `flutter test test/cliente/seguimiento test/operador` | Hecha (rama `feature/alcance-contrato-demo`; ADR 0030) |

La columna *Estado* refleja `develop`: los dos flavors corren contra la API y también en modo demo con repositorios en memoria (ADR 0010). Lo que falta está en cada fila.

Las tareas 33 a 40 dependen del contrato publicado por `agroya-web`. Si un endpoint no existe todavía, la tarea queda `BLOQUEADA` con un PR en borrador que lista la diferencia exacta, y la cola sigue con la siguiente.

## Fuera del ciclo automático

Una fila entra a la cola solo si su criterio de aceptación es un comando. Lo siguiente lo hace una persona.

| Trabajo | Motivo |
|---|---|
| Spike del control remoto del dron: instalar el APK de `operador` y confirmar versión de Android y rendimiento | Necesita el hardware en la mano |
| Revisión visual final de cada pantalla en el emulador de Android y el simulador de iOS | El criterio es de gusto del dueño; los goldens detectan regresiones, no deciden estética. Las capturas se toman al revisar (`tool/capturar_pantallas.sh`) y no se guardan en el repositorio |
| Distribución a tiendas (firmas, fichas, políticas de privacidad) | Requiere credenciales y decisiones del dueño que los agentes no leen |
| Cobro dentro de la app y modelo de comisión | La primera versión no cobra en la app; la decisión vive en el negocio |

## Deuda técnica detectada

Material para que el dueño decida; no trabajo que el ciclo se autoasigna. Se agrega aquí lo que una revisión encuentra y no entra en una tarea.

| Origen | Hallazgo | Severidad | Dónde tocar |
|---|---|---|---|
| Plan de pantallas del handoff | Quedan medidas literales (`fontSize`, `EdgeInsets`, `SizedBox`, `size`) fuera de `nucleo/ui` que ningún test vigila; `tokens_sin_sueltos_test.dart` solo cubre colores y radios. Las más cargadas: `ofertas_pantalla.dart` (6) y `solicitud_detalle_pantalla.dart` del operador (4) | Baja | Migrar a `EspaciadoCampo`, `RadioCampo`, `ObjetivoTactilCampo` y `TipografiaCampo` al tocar cada pantalla; extender el test a medidas |
| Plan de pantallas del handoff | El ingreso del diseño es celular +591 con código de 6 casillas; hoy se entra con usuario y contraseña; la entrada por celular con código de WhatsApp es la etapa 2 del ADR 0045 | Media | `cliente/acceso` y `operador/acceso`, cuando `agroya-web` publique la etapa 2 del ADR 0082 |
