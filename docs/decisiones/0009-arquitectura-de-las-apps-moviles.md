# ADR 0009 — Arquitectura de las apps móviles

**Estado:** Aceptada; actualizada por los ADR 0021 (dos flavors), 0030 (todo en línea), 0033 (estructura por app y núcleo compartido) y [0061](0061-trabajo-en-marcha-y-cierre-por-el-operador.md) (el operador marca «Trabajo terminado») · **Serie:** ADR propios de `AgroYa` (ver nota de numeración en ADR 0001).

## Contexto

Agrocom es un marketplace de servicio de fumigación con drones. La app móvil atiende a dos tipos de persona: el cliente que solicita el servicio y el operador que lo ofrece. Ambos negocian, acuerdan y califican con red; lo que ocurre en el lote lo acuerdan las partes en persona (ADR 0030). Una sola base de código con dos flavors evita duplicar infraestructura (cliente HTTP, tema, autenticación) y mantiene un contrato único con `agroya-web`.

## Decisión

### Dos flavors, un código

| Flavor | Entrypoint | `applicationId` | Conectividad |
|---|---|---|---|
| `cliente` | `lib/main_cliente.dart` | `com.agrocom.agroya.cliente` | en línea |
| `operador` | `lib/main_operador.dart` | `com.agrocom.agroya.operador` | en línea |

Cada flavor define su `Flavor` en `nucleo/flavor.dart`, su `applicationIdSuffix` y su label de launcher en `android/app/build.gradle.kts`, y su entrypoint. El nombre visible es «AgroYa» (titular Agrocom; `CLAUDE.md`).

### Las dos apps son en línea

Las pantallas leen del repositorio y el repositorio resuelve contra la red. No hay registros del lote, ni base local, ni outbox, ni motor de sincronización, ni caché persistente (ADR 0030). Una solicitud se envía con una clave de idempotencia generada en el dispositivo al crear la solicitud y se reintenta con la misma clave si la respuesta se pierde, de modo que un doble toque no crea dos servicios. Sin red, la pantalla lo dice, ofrece reintentar y conserva lo ya escrito en el formulario. Dinero y hectáreas usan el decimal exacto (ADR 0002).

### Negociar y cerrar requieren red

Publicar, ofertar, contraofertar, aceptar, rechazar, retirar una oferta, rescindir, marcar «Trabajo terminado» y calificar son llamadas en línea a la API. La adjudicación es un acuerdo entre dos partes que el servidor resuelve de forma atómica y su respuesta incluye el resultado. Una respuesta perdida se reintenta con el mismo `uuid_cliente` y el servidor devuelve la misma oferta. El detalle está en los ADR 0016 y 0030.

### Estructura de carpetas (ADR 0033)

```
lib/
  main_cliente.dart  main_operador.dart
  cliente/    <función>/{presentation,domain,data}  · app/ · di/ · README.md
  operador/   <función>/{presentation,domain,data}  · app/ · di/ · README.md
  nucleo/     solo lo que usan las dos apps: api, auth, entorno, tipos, ui (tokens, atomos,
              moleculas, organismos), cuenta, legal, ubicación, permisos, cámara, mapas…
```

Cada función tiene tres capas: `presentation/` (pantallas y cubits), `domain/` (entidades, reglas puras e interfaces de repositorio) y `data/` (implementaciones de red y de demo). Cada app compone sus dependencias en su propia raíz (`di/`). El estado actual y lo que falta mover están en el ADR 0033.

### Reglas de importación

1. `cliente/` y `operador/` **no se importan entre sí**; solo importan de `nucleo/`.
2. Lo que dos flavors necesitan va a `nucleo/`; lo que usa uno solo vive en su app. No se duplica ni se importa cruzado.
3. `nucleo/` no importa de ningún flavor (salvo las raíces de composición mientras existan).
4. `domain/` no importa de `data/` ni de `presentation/`; `presentation/` habla con `domain/` por interfaz y nunca con la red directamente.
5. Una prueba de arquitectura (`test/arquitectura/`) recorre los imports y falla si se viola alguna de las reglas 1 a 4.

### Un rol escritor por registro

La solicitud la escribe el cliente; cada oferta, su autor (cliente o proveedor); la rescisión y su penalización, quien rescinde; «Trabajo terminado», el operador (ADR 0061); cada mensaje, su autor; la calificación del servicio, el cliente; la calificación del cliente, el proveedor. Cada una es un registro propio.

## Consecuencias

- Un cambio de contrato de `agroya-web` se absorbe en `nucleo/api` y en los repositorios de la app afectada.
- Las dos apps se pueden publicar y probar sin dispositivo de campo.
- La separación obliga a promover a `nucleo/` lo que de verdad usan las dos (tema, autenticación, mapa, tipos decimales) en vez de copiarlo, y a mantener fuera de `nucleo/` lo que usa una sola.
- Que toda acción de mercado requiera red es una decisión revisable: si la operación demostrara que hace falta ofertar sin señal, se rediseña con reserva temporal en el servidor y no con una cola local.
