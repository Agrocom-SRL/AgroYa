# ADR 0032 — Google Maps como motor de mapas de las dos apps

**Estado:** Aceptada · **Serie:** ADR propios de `agrocom-field` · **Fecha:** 2026-12-08 · **Decide:** el dueño · **Sucede a:** la elección de `flutter_map` con teselas de OpenStreetMap del ADR 0019 (fila «Mapas») y su aviso del ADR 0025, punto 19 (las teselas públicas no sirven para una app publicada).

## Contexto

El ADR 0019 eligió `flutter_map` porque no pedía llave de API ni facturación. Era una elección de beta: el servidor público de teselas de OpenStreetMap no admite el uso de una app publicada y rechaza peticiones del simulador. Desde el 2026-12-03 el mapa de solicitudes del operador usa `google_maps_flutter`, y el dueño decidió que Google Maps es el motor de todos los mapas de las dos apps.

## Decisión

1. Los mapas de `cliente` y `operador` se dibujan con `google_maps_flutter` (`lib/nucleo/marketplace/ui/mapa_google_campo.dart`), con las capas «Mapa» e «Híbrido» y el botón «Usar mi ubicación» (la posición se usa solo en el dispositivo, ADR 0025).
2. Las claves son secretos: no entran al repo, a un prompt ni a logs. Se inyectan en el build y se restringen por plataforma e identificador de app (`docs/seguridad/claves-google-maps.md`).
3. Google Maps es el único motor: no hay respaldo con `flutter_map`. Sin clave en el build no hay mapa: la pantalla lo dice con una salida clara. `flutter_map` y `latlong2` se retiran del proyecto (ADR 0033); las pruebas sustituyen el mapa por un doble, porque `flutter test` no puede mostrar una vista de plataforma.

## Consecuencias

- Las teselas dejan de depender de un servidor público sin garantías; el costo es una clave por plataforma y la facturación de Google Cloud.
- Las frases de otros ADR que dicen «`flutter_map` con teselas abiertas» describen la decisión de beta y se leen con este ADR por encima.
- `flutter_map` y `latlong2` ya se retiraron del código y del `pubspec`. Sin clave, o bajo `flutter test`, cada mapa es la tarjeta «Mapa no disponible» (`MapaNoDisponibleCampo`). Ningún mapa dibuja lotes ni polígonos: solo el marcador de la propiedad que pone el cliente.
