# ADR 0033 — Estructura por app y núcleo compartido

**Estado:** Aceptada, revisable; se alcanza por etapas (ver «Qué falta mover») · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-08 · **Decide:** el dueño · **Sustituye a:** ADR 0012 · **Reescribe:** ADR 0009 y 0010.

> **Enmienda 2026-12-21 (ADR 0060):** los flujos que las dos apps comparten (acceso, onboarding, registro y «Retomar registro», estado de la cuenta, verificación de identidad, «Mis datos», avisos y chat) viven una sola vez en `nucleo`, con su pantalla, su estado y su red; cada app aporta solo su contenido por `ConfiguracionDeApp`. Esto enmienda el punto 3 («las pantallas viven en cada app»: valen solo para lo exclusivo de cada app) y el punto 5 (la verificación de identidad es una sola pantalla en `nucleo`, sobre un endpoint único para las dos apps).

## Contexto

El ADR 0012 puso toda la superficie del proveedor en `lib/nucleo/marketplace/proveedor/` con el argumento de que la comparten el flavor `operador` y «quien la use de empresa». No es cierto: solo la usa el flavor `operador` (ningún archivo de `lib/cliente/` la importa). El resultado es que `lib/operador/` casi está vacío, `nucleo/` guarda unos 70 archivos de una sola app y la regla «lo que dos flavors necesitan va a `nucleo/`» se cumple por la vía equivocada. Además, el catálogo de interfaz tiene dos familias de componentes que hacen lo mismo (`*Campo` y `*Marketplace`), la inyección mezcla `get_it`, contenedores gordos leídos desde widgets y valores por defecto de demo dentro de constructores de producción, y el test de arquitectura vigila una carpeta (`features/`) que ya no existe.

## Decisión

1. **Una carpeta por app, organizada por función.** `lib/cliente/<función>/` y `lib/operador/<función>/`; cada función tiene `presentation/`, `domain/` y `data/`. Cada app tiene su `app/` y su `di/` con una raíz de composición propia (la del cliente no conoce a la del operador). La carpeta de cada app muestra sus funciones, y cada una trae un `README.md` corto que las lista.
2. **`lib/nucleo/` contiene solo lo que usan las dos apps.** Lo vigila una prueba de arquitectura en `test/arquitectura/`: `cliente/` no importa de `operador/` ni al revés, `nucleo/` no importa de ninguna app (salvo las raíces de composición mientras existan) y lo que está en `nucleo/` lo usan las dos. Lo exclusivo del operador que hoy está en `nucleo/marketplace/proveedor/` (acceso, contratos, cuenta, dron, negociación, perfil, demo y di) se muda a `lib/operador/`; lo exclusivo del cliente, a `lib/cliente/`.
3. **(Enmendado por el ADR 0060: los flujos compartidos viven en `nucleo`.)** **Interfaz por niveles (atomic design).** `lib/nucleo/ui/` se ordena en `tokens/`, `atomos/`, `moleculas/` y `organismos/`. Las pantallas viven en cada app, no en `nucleo/ui/`. Hay un solo componente por función: no se mantienen dos catálogos (`*Campo` y `*Marketplace`) para lo mismo, y los dos modos visuales (ADR 0003, 0008 y 0029) se resuelven con tokens, no con copias.
4. **Contratos por interfaz.** Cada función declara sus interfaces en `domain/` y `data/` las implementa (red y demo, en archivos separados). La UI recibe sus dependencias por interfaz con `RepositoryProvider`. Se retira `get_it`; no hay contenedores gordos (`Dependencias*`) leídos desde widgets: cada pantalla pide la interfaz que necesita. Los constructores de producción no traen valores por defecto de demo y producción nunca cae a demo por defecto: la demo se activa solo con `MODO_DEMO` (ADR 0010).
5. **(Enmendado por el ADR 0060: una sola pantalla de verificación en `nucleo` para las dos apps.)** **La app cliente tiene su propia pantalla de verificación de identidad** (selfie y documento), que reutiliza lo compartido desde `nucleo/` (cámara, envío, borrado de la copia temporal; ADR 0024). La pantalla de cada app es suya; la captura y el envío no se duplican.
6. **Sin distancia al lote.** El operador no ve distancia al lote. La ubicación del teléfono solo centra el mapa y no sale del dispositivo (ADR 0023 y 0025).
7. **Se retiran `drift` y la base local** (la migración v16 incluida), `flutter_map` y `latlong2`, `freezed` y `json_serializable`. Google Maps es el único motor de mapas (ADR 0032): sin clave de Google el mapa no se muestra y la pantalla lo dice. Los DTO se mapean a mano (`mapeo_*.dart`, ADR 0001).
8. **Fuera de vigencia.** ADR 0012 queda sustituido por este. Este ADR sustituye a 0020 en lo que toca a pago confirmado, junto con el ADR 0030 (no hay cobro ni «pago confirmado» en la app); las fotos y el token push del 0020 siguen vigentes. ADR 0005 queda retirado (lo reemplazan los ADR 0021 y 0024).

## Qué falta mover

La estructura es el destino, no el estado actual. Ya se movieron la superficie del operador (`lib/operador/`, con su raíz de composición `di/composicion_proveedor.dart`) y lo exclusivo del cliente (`lib/cliente/`); `service_locator_cliente.dart` (`get_it`) sigue en uso; `drift` y `nucleo/db/` ya se retiraron (el arranque del operador borra una vez el sqlite viejo), y `flutter_map` y `latlong2` también (sin Google Maps el mapa es la tarjeta «Mapa no disponible»); `nucleo/ui/` aún tiene `componentes/` plano, con los dos catálogos; `cliente/seguimiento/` y `cliente/comun/` no tienen las tres capas; `cliente/red/` agrupa los `mapeo_*` que pertenecen a la `data/` de cada función; hay duplicados (cambiar contraseña, bandeja de avisos, documentos del proveedor, dos chats). Cada movimiento es un PR propio, con su prueba, y todos se fusionan solos con la CI en verde (ADR 0031). Mientras tanto, las partes aún no movidas se leen con este ADR por encima.

## Alternativas descartadas

- **Dejar la superficie del proveedor en `nucleo/` (ADR 0012).** Esconde el flavor `operador` y hace que la regla de importación no proteja nada.
- **Un único `features/` compartido por las dos apps.** Obliga a mirar dentro de cada función para saber a qué app pertenece y favorece que una app dependa de la otra.
- **Mantener `get_it` junto a `RepositoryProvider`.** Dos mecanismos para lo mismo; el localizador oculta qué necesita cada pantalla.
- **Mantener `flutter_map` de respaldo.** Duplica cada mapa y obliga a probar dos implementaciones; sin clave, un estado «mapa no disponible» es más honesto.

## Consecuencias

- Quien abre `lib/operador/` o `lib/cliente/` ve las funciones de esa app; lo compartido es solo lo que de verdad comparten.
- La prueba de arquitectura vuelve a proteger las reglas del ADR 0009.
- Retirar `drift` quita `build_runner` de `drift_dev` y la migración v16: una instalación anterior a la v16 perdería su base local, que ya no guarda nada (ADR 0030).
- Los PR de mudanza son amplios y mecánicos; los goldens se regeneran una sola vez por pantalla movida.
