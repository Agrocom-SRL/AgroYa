# ADR 0059 — La propiedad es un punto, no un polígono

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Enmienda:** ADR 0010 (datos demo con polígonos), ADR 0014 (contorno dibujado y hectáreas desde el polígono) y ADR 0023 (el polígono ubica el lote) · **Referencia:** ADR 0095 de `agroya-web` (la propiedad es un punto en el contrato).

## Contexto

El cliente registra cada propiedad con un solo punto: la ubicación que marca en el mapa («Marcar aquí»), que viaja como GeoJSON `Point` (`lib/cliente/propiedades/data/propiedades_red.dart`, `nueva_propiedad_cubit.dart`). Ningún mapa dibuja lotes ni polígonos (ADR 0032). Aun así, algunos ADR y documentos seguían hablando del polígono del lote, de un contorno dibujado y del cálculo de hectáreas desde el polígono, y eso llevó a preguntarle al dueño por polígonos que no existen.

## Decisión

1. **La propiedad es un punto.** Su ubicación es lo único geográfico que pone el cliente. No hay dibujo de lotes, contornos ni polígonos, y no se planifica. Las hectáreas las escribe el cliente.
2. **El operador ve la ubicación del punto** en el detalle de la solicitud y en el contrato, junto con departamento, provincia y municipio.
3. **Los nombres de polígono que quedan en el código son legado.** `Lote.poligono`, `hectareasDePoligono`, el cuadrado de reserva de `mapeo_solicitud.dart` y los datos demo con vértices existen porque el modelo `Lote` pide vértices; se leen como un punto y no son una función del producto. No se renombran en esta decisión.
4. **Los documentos vivos hablan de «la ubicación de la propiedad (un punto)».** Los ADR anteriores conservan su texto con una nota de enmienda que remite aquí.

## Consecuencias

- Una tarea que pida dibujar, editar o medir un polígono se descarta por esta decisión.
- Quitar los nombres y vértices heredados del código queda como limpieza aparte.
