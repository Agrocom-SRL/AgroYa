# Informe de avance de la app móvil

Estado de `agrocom-field` sobre `develop`: qué hay construido en cada flavor, qué falta, qué riesgos hay y qué debe revisar una persona. El estado fila por fila de las tareas está en [cola_tareas.md](cola_tareas.md); el alcance, en [plan_sprints.md](plan_sprints.md); las decisiones, en `docs/decisiones/`.

## Resumen

- El marketplace es por negociación: el cliente publica una solicitud con un precio por hectárea, los operadores aceptan o contraofertan por rondas, el cliente elige y, una vez adjudicado, ve el contrato; el trabajo en el lote queda entre las partes (ADR 0030). La app no asigna ni calcula comisión; el monto acordado lo calcula el servidor y el pago ocurre fuera de ella.
- **Cliente** (en línea, ADR 0013 y 0030): arranque, presentación, ingreso, registro, inicio, solicitar (lote, aplicación, cuándo y precio), ofertas recibidas con aceptar, contraofertar y rechazar, contrato en ejecución (operador, contacto, dron, monto acordado y chat), rescindir, «Trabajo terminado», calificación, reporte de un problema y cuenta.
- **Operador** (en línea, ADR 0012, 0018 y 0030): mapa de solicitudes abiertas con filtros, oferta y contraoferta, mis ofertas, chat y avisos de solicitudes nuevas, alta del operador independiente, drones con fotos, perfil, contratos con contacto y chat, y rescindir.
- El sistema visual es común a los tres (`docs/diseno/sistema-visual.md`): claro y oscuro en el cliente, modo campo de alto contraste en operador.
- Los dos flavors corren contra la API y también en modo demo con repositorios en memoria (ADR 0010).

## Auditoría de accesibilidad

`test/ui/ui_qa_accesibilidad` aplica las guías de accesibilidad de Flutter a las pestañas raíz de cada flavor, en 360x640 y 412x915, con texto al 100 % y al 200 %, en claro y oscuro (cliente) o modo campo (operador).

| Aspecto | Criterio |
|---|---|
| Contraste | Los ratios de la paleta los vigila `test/nucleo/ui/paleta_campo_test.dart`; la guía `textContrastGuideline` pasa en las combinaciones auditadas. |
| Objetivos táctiles | `androidTapTargetGuideline` (48 dp), `iOSTapTargetGuideline` (44 pt) y `labeledTapTargetGuideline`. |
| Texto dinámico | Sin desbordes con escala 2,0. Con el tamaño máximo de accesibilidad del sistema (muy superior al 200 %) los títulos grandes parten palabras largas; conviene decidir un tope de 200 %. |
| Rendimiento | No medido: el simulador de iOS solo corre en modo depuración. Pendiente en un dispositivo real con `flutter run --profile`. |
| Animaciones | Los tokens de `MovimientoCampo` (100 a 320 ms) y la reducción de movimiento los cubren las pruebas; el esqueleto de carga y el indicador de sincronización son los únicos bucles. |
| Mapa | Las teselas abiertas de OpenStreetMap rechazan las peticiones del simulador (HTTP 400): en las capturas el mapa puede verse sin teselas. |

## Capturas

Las capturas del simulador de iOS (iPhone 17 Pro e iPad Pro 11 pulgadas) están en `docs/diseno/capturas/`. Las de operador se retiraron porque mostraban pantallas que ya no existen; los recorridos de `integration_test/operador_capturas_test.dart` y `auxiliar_capturas_test.dart` se reescriben para las pantallas vigentes antes de regenerarlas con `tool/capturar_pantallas.sh`. No hay emulador de Android en esta máquina.

```bash
xcrun simctl boot <id-del-simulador>
tool/capturar_pantallas.sh cliente  <id> iphone17pro claro
tool/capturar_pantallas.sh cliente  <id> iphone17pro oscuro
tool/capturar_pantallas.sh operador   <id> iphone17pro campo
```

El script usa `flutter drive` con `integration_test/<flavor>_capturas_test.dart` y el perfil demo.

## Qué publica la API

`agrocom-api` publica el contrato de la negociación (`docs/especificacion/negociacion-contrato.md`): solicitudes, mapa de abiertas, ofertas por rondas, adjudicación, contrato, rescisión con penalización, cierre por el cliente, mensajes, calificaciones, reclamos y métricas. `GET /api/proveedores/mi/servicios` entrega los contratos del operador.

## Qué falta

1. **Perfil del proveedor**: documentos y hectáreas por mes; agregar un dron después del alta (ADR 0018).
2. **Android**: no hay emulador ni `adb` en esta máquina; las capturas y la auditoría visual de Android quedan pendientes.
3. **Rendimiento en dispositivo real**: fotogramas en perfil, en el control remoto del operador y en un teléfono de gama baja.
4. **Suite `ui_pase_transversal`** de la tarea 47: goldens de estados y escalas de texto por pantalla de operador.
5. **Canal en tiempo real del chat** (hoy consulta periódica) y proveedor de teselas propio para producción.
6. **Modo claro y oscuro en operador**: la demo solo monta el modo campo; si el dueño quiere que sigan el sistema, es una decisión de producto.

## Riesgos

- **Negociar exige red** y compite contra otras ofertas: el flujo con red inestable (reintento, oferta no vigente, doble toque) se resuelve con `uuid_cliente` por intento y la respuesta del servidor; conviene probarlo en campo.
- **Teselas del mapa**: el servidor público de OpenStreetMap no es apto para producción.
- **Dependencia de desarrollo**: `integration_test` (del SDK de Flutter) trae `flutter_driver`, `webdriver` y `sync_http` solo para desarrollo; no entran en la app.

## Qué debe revisar una persona

Según `CLAUDE.md`, la revisión es línea por línea y posterior a la integración:

1. **Rescisión y penalización**: quién puede rescindir, el motivo y que se registre una sola penalización a quien rescinde.
2. **Negociación con red** (`lib/nucleo/marketplace/proveedor/negociacion/`): su manejo de errores define si dos partes creen haber cerrado lo mismo.
3. **Decisiones de producto y de gusto**: tuteo en las dos apps y la estética en el emulador de Android.
