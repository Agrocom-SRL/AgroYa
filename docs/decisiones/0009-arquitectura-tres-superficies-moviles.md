# ADR 0009 — Arquitectura de las superficies móviles

**Estado:** Aceptada; actualizada por los ADR 0021 (dos flavors) y 0030 (todo en línea) · **Serie:** ADR propios de `agrocom-field` (ver nota de numeración en ADR 0001).

## Contexto

Agrocom es un marketplace de servicio de fumigación con drones. La app móvil atiende a dos tipos de persona: el cliente que solicita el servicio y el operador que lo ofrece. Ambos negocian, acuerdan y califican con red; lo que ocurre en el lote lo acuerdan las partes en persona (ADR 0030). Una sola base de código con dos flavors evita duplicar infraestructura (cliente HTTP, tema, autenticación) y mantiene un contrato único con `agrocom-api`.

## Decisión

### Dos flavors, un código

| Flavor | Entrypoint | `applicationId` | Conectividad | Persistencia |
|---|---|---|---|---|
| `cliente` | `lib/main_cliente.dart` | `com.agrocom.agrocom_field.cliente` | online-first | caché liviana de lectura |
| `operador` | `lib/main_operador.dart` | `com.agrocom.agrocom_field.operador` | online-first | caché liviana de lectura |

Cada flavor define su `Flavor` en `nucleo/flavor.dart`, su `applicationIdSuffix` y su label de launcher en `android/app/build.gradle.kts`, y su entrypoint. El nombre visible es «AgroYa» (titular Agrocom; `CLAUDE.md`).

### El flavor `cliente` es online-first

Las pantallas del cliente leen del repositorio, y el repositorio resuelve contra la red con una caché de lectura para que la app abra con la última lista conocida. No hay cola de escritura diferida: una solicitud de servicio se envía con una clave de idempotencia generada en el dispositivo al crear la solicitud y se reintenta con la misma clave si la respuesta se pierde, de modo que un doble toque no crea dos servicios. Si no hay red, la pantalla lo dice y conserva lo ya escrito en el formulario.

### El flavor `operador` es también online-first

Igual que el cliente: las pantallas leen del repositorio, que resuelve contra la red con una caché de lectura. No hay registros del lote, ni base de datos de campo, ni outbox, ni motor de sincronización (ADR 0030). Dinero y hectáreas usan el decimal exacto (ADR 0002).

### Negociar y cerrar requieren red

Publicar, ofertar, contraofertar, aceptar, rechazar, retirar una oferta, rescindir, marcar «Trabajo terminado» y calificar son llamadas en línea a la API. La adjudicación es un acuerdo entre dos partes que el servidor resuelve de forma atómica y su respuesta incluye el resultado. Una respuesta perdida se reintenta con el mismo `uuid_cliente` y el servidor devuelve la misma oferta. El detalle está en los ADR 0016 y 0030.

### Estructura de carpetas

```
lib/
  main_cliente.dart  main_operador.dart
  nucleo/        api, auth, evidencias, preferencias, tipos, ui, di, entorno
  cliente/       solicitar, contrato, calificar, servicios, cuenta
  nucleo/marketplace/proveedor/   mapa, ofertas, perfil, dron (superficie del proveedor, ADR 0012)
  operador/        contratos
  features/      <feature>/{presentation,domain,data}  (hasta que cada una se ubique en su flavor)
```

Cada feature tiene tres capas: `presentation/` (pantallas y blocs), `domain/` (entidades y reglas puras) y `data/` (repositorios, fuentes remota y local).

### Reglas de importación

1. `cliente/` y `operador/` **no se importan entre sí**; solo importan de `nucleo/`.
2. Lo que dos flavors necesitan va a `nucleo/`; no se duplica ni se importa cruzado.
3. `nucleo/` no importa de ningún flavor.
4. `domain/` no importa de `data/` ni de `presentation/`; `presentation/` habla con `domain/` y nunca con la red directamente.
5. Un test de arquitectura recorre los imports y falla si se viola alguna regla.

### Un rol escritor por registro

La solicitud la escribe el cliente; cada oferta, su autor (cliente o proveedor); la rescisión y su penalización, quien rescinde; «Trabajo terminado», el cliente; cada mensaje, su autor; la calificación del servicio, el cliente; la calificación del cliente, el proveedor. Cada una es un registro propio.

## Consecuencias

- Un cambio de contrato de `agrocom-api` se absorbe en `nucleo/api` y en los repositorios del flavor afectado.
- Los dos flavors se pueden publicar y probar sin dispositivo de campo.
- La separación obliga a promover a `nucleo/` lo compartido (tema, autenticación, mapa, tipos decimales) en vez de copiarlo.
- Que toda acción de mercado requiera red es una decisión revisable: si la operación demostrara que hace falta ofertar sin señal, se rediseña con reserva temporal en el servidor y no con una cola local.
