# Recorrido visual contra la API real

> **Estado: las dos pruebas de recorrido no corren hoy.** Todavía entran con usuario y contraseña (claves `login-usuario` y `login-contrasena`) y `contraparte_api.dart` llama a `POST /api/auth/token`, una ruta que ya no existe. Las apps se abren solo con el celular y un código de 6 dígitos. Hasta que se reescriban, la única forma vigente de ver pantallas es la de [Capturas con datos ficticios](#capturas-con-datos-ficticios).

## Cómo se entra hoy a las apps

Las cuentas de las apps no tienen usuario ni contraseña (ADR 0045; ADR 0082 de `agroya-web`). Se entra con el celular y el código de 6 dígitos que envía el servidor: si la cuenta existe, entra; si no, empieza el registro (nombre y apellido, celular, código; con el código verificado el servidor crea la cuenta). En el modo demo de la app y en la demo local de `agroya-web` el código es `000000`.

La demo local de `agroya-web` (`bin/demo`, ver su `docs/gestion/demo-local.md`) ya no siembra cuentas de las apps: deja el catálogo, la configuración de la plataforma y el administrador del panel. Cada persona se registra con su celular desde la app y un administrador la aprueba en el panel.

## Qué dice el diseño de las pruebas (desactualizado)

Dos pruebas de `integration_test/` recorren el marketplace de punta a punta en un simulador de iOS, contra la API local (no la demo), y guardan una captura por paso:

| Prueba | Recorrido |
|---|---|
| `integration_test/recorrido_cliente_test.dart` | ingreso (hoy con usuario y contraseña), publicar solicitud (lote, aplicación, cuándo, precio), ofertas de dos proveedores, contraofertar, elegir operador, contrato en ejecución, chat, trabajo terminado, calificar |
| `integration_test/recorrido_operador_test.dart` | ingreso (hoy con usuario y contraseña), mapa de solicitudes abiertas, detalle, contraoferta, oferta aceptada, contratos, contrato adjudicado, perfil |

Cada prueba es una sola app. La otra mitad del marketplace (los operadores que ofertan y ejecutan, o el cliente que publica y elige) actúa por la API desde `integration_test/contraparte_api.dart`, que hoy ingresa con usuario y contraseña. En el operador, la cámara se reemplaza por una foto de `assets/imagenes/`, porque el simulador no tiene cámara (`componerProveedor(selectorFoto:)`).

**No corren en `bin/verify` ni en CI.** `flutter test` solo recorre `test/`, y estas pruebas necesitan la API local y un simulador. No se agregan a ningún workflow.

## Requisitos

- La API de `agroya-web` corriendo con la demo local (`bin/demo up`), sin cuentas de las apps sembradas. Cada corrida crea solicitudes nuevas en esa base.
- `config/env.local.json` con `API_BASE_URL` apuntando a la API desde el simulador (`http://localhost:8000`). El archivo es local y no entra a git; `config/env.local.json.example` es la plantilla. El texto plano solo se permite en debug.
- Un simulador de iOS encendido y el código generado (`dart run build_runner build --delete-conflicting-outputs`).

## Correrlo

```bash
tool/recorrido_visual.sh cliente <id-simulador> [carpeta]
tool/recorrido_visual.sh operador  <id-simulador> [carpeta]
```

El script corre `flutter drive` con el flavor correspondiente y, por cada pedido de captura de la prueba, toma la imagen con `xcrun simctl io <id> screenshot`. Las PNG quedan en `carpeta` (por defecto `~/Desktop/agrocom-demo`) con nombres ordenados: `cliente_01_acceso.png`, `operador_01_acceso.png`, etc. Un paso que falla se imprime como `PASO FALLIDO` y la prueba termina en rojo, pero las capturas de los demás pasos se conservan.

Se comprimen a JPEG (`sips -s format jpeg -s formatOptions 78 --resampleWidth 560`) en `docs/diseno/capturas/recorrido/`, carpeta local que no se versiona (está en `.gitignore`).

### Capturas del iPad y del modo oscuro

Las mismas dos pruebas se corren en un iPad (simulador `qa-ipad`) en claro y en oscuro (`xcrun simctl ui <id> appearance dark`). Los JPEG quedan en `docs/diseno/capturas/recorrido/ipad-claro/` y `docs/diseno/capturas/recorrido/ipad-oscuro/`, con la misma numeración que las de teléfono. El recorrido del cliente cubre el contrato en ejecución (16 y 17), el trabajo terminado y el monto a pagar (21 y 22) y la calificación (23 a 25).

## Qué necesita el recorrido nuevo

Para volver a correr, las pruebas y `contraparte_api.dart` deben reescribirse así:

1. Registrar un cliente y un operador con celular y código `000000`, por la API (la contraparte) o por la pantalla (la app bajo prueba).
2. Completar lo que pide la cuenta: documento, correo de respaldo, y en el operador selfie, documentos y dron (la cámara se reemplaza por una foto de `assets/imagenes/`).
3. Aprobar las dos cuentas en el panel de `agroya-web` (hasta entonces no pueden publicar ni ofertar).
4. Recién entonces negociar: publicar, ofertar, contraofertar, elegir, chat, trabajo terminado y calificar.

## Cuándo correrlo

Cuando se reescriba, antes de abrir el PR de un cambio que toque un flujo del cliente o del operador, y después de cambiar el contrato con la API. Complementa a las pruebas golden: estas validan cada pantalla aislada; el recorrido valida que el flujo real funciona con datos reales.

## Capturas con datos ficticios

Para los dos flavors, sin API, `tool/capturar_pantallas.sh <cliente|operador> <simulador> <dispositivo> <claro|oscuro|campo>` corre `integration_test/<flavor>_capturas_test.dart` en modo demo y deja JPEG (560 px, calidad 78) en `docs/diseno/capturas/<flavor>/<dispositivo>/`. Cubre una pantalla por destino de navegación: cliente (acceso, inicio, solicitar, solicitudes, cuenta) y operador (mapa, ofertas, servicio, drones, perfil). Los flujos completos con datos reales los cubre el recorrido de arriba.
