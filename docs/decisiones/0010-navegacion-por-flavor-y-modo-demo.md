# ADR 0010 — Navegación por flavor, capa de datos por interfaces y modo demo

**Estado:** Aceptada (decisión revisable); reescrita según el ADR 0033 · **Serie:** ADR propios de `AgroYa`.

> **Enmienda 2026-12-17:** la propiedad se registra con un punto (su ubicación), no con un polígono; nadie dibuja lotes ni contornos (ver ADR 0059).

## Contexto

La interfaz es la parte del producto que más hay que ver y probar, y el backend del marketplace avanza por separado. Las dos apps (`cliente` y `operador`) necesitan correr completas, con datos creíbles, sin servidor y sin red, para poder revisar el diseño en un emulador, un simulador o un iPad. Al mismo tiempo, las pantallas no pueden acoplarse a datos de ejemplo: cuando existen los repositorios reales, estos reemplazan a los de demostración sin tocar la interfaz.

## Decisión

### Navegación

- Cada flavor tiene un *shell* raíz en su `app/` que usa `NavegacionAdaptativaCampo` (barra inferior en teléfono, riel lateral en iPad y tabletas) y cambia de destino con estado local. Las pantallas secundarias (detalle, seguimiento, calificar) se apilan con `Navigator`.
- Destinos por flavor: `cliente` (Inicio, Solicitar, Solicitudes, Cuenta) y `operador` (Mapa, Ofertas, Servicios, Perfil; los drones se gestionan desde el perfil).
- No se agrega `go_router`: la app no tiene enlaces profundos ni rutas por URL, y un `Navigator` con un shell cubre todos los recorridos. Se reevalúa cuando haya notificaciones que abran una pantalla concreta.

### Capa de datos

- Cada función declara sus interfaces de repositorio en su `domain/` y las implementa en su `data/`, con una implementación de red y otra de demo en archivos separados.
- Las entidades que usan las dos apps (`Lote`, `Servicio`, `Proveedor`, `Dron`, `Oferta`, `Calificacion`) viven en `lib/nucleo/marketplace/dominio/`. Hectáreas, litros y dinero son `Decimal`; las coordenadas son `double`.
- Cada app compone sus repositorios en su propia raíz de composición (`di/`) y los expone con `RepositoryProvider<Interfaz>` por encima del `Navigator`. Las pantallas y los cubits reciben la interfaz (`context.read<Interfaz>()`) y nunca conocen la implementación. No hay `get_it` ni contenedores que agrupen todos los repositorios y se lean desde un widget (ADR 0033).
- Los repositorios demo (`*_demo.dart`) comparten un almacén en memoria por app. Los datos base (lotes con polígonos en Cuatro Cañadas, San Julián, Pailón y Colonia Okinawa, proveedores con calificaciones, ofertas, historial) están en `lib/nucleo/marketplace/demo/datos_demo.dart` y las fechas se calculan respecto del reloj para que la demo siempre se vea reciente.
- Las pantallas del operador leen por un cubit propio; las demás, por `StreamEstable` / `FuturoEstable`, que crean el `Stream` o el `Future` una sola vez: un `StreamBuilder` con el `stream` armado dentro de `build` se resuscribe en cada reconstrucción.

### Modo demo

- `MODO_DEMO=true` (`--dart-define-from-file=config/env.demo.json`, archivo versionado porque no contiene secretos) hace que `main_cliente.dart` y `main_operador.dart` arranquen con los repositorios demo, sin tocar la red.
- Sin el flag, las apps usan siempre los repositorios de red. Producción nunca cae a demo por defecto: un cableado que falta es un error, no datos falsos.
- Aceptar o rechazar una oferta exige red (ADR 0009): la demo lo modela con una respuesta asíncrona, clave de idempotencia por oferta y un resultado `perdida` fijo para una oferta, de modo que ese estado se pueda ver.

### Cómo correr cada flavor en demo

```
flutter run --flavor cliente  -t lib/main_cliente.dart  --dart-define-from-file=config/env.demo.json
flutter run --flavor operador -t lib/main_operador.dart --dart-define-from-file=config/env.demo.json
```

## Consecuencias

- Una pantalla nueva nace contra una interfaz y su demo; cuando llega el repositorio real, solo cambia la raíz de composición de la app.
- La prueba de arquitectura (`test/arquitectura/`, ADR 0009) vigila que `cliente` y `operador` no se importen entre sí y que `nucleo/` no importe de ninguna app.
- Los mapas se dibujan con Google Maps (ADR 0032); sin clave el mapa no se muestra y la pantalla lo dice. En las pruebas, los mapas se sustituyen por un doble.
- Los datos demo son ficticios. Ningún nombre ni documento corresponde a una persona real.
