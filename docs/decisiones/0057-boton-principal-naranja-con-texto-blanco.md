# ADR 0057 — Botón principal naranja #FF6A00 con texto blanco

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Enmienda:** ADR 0008 (catálogo de componentes de campo con la paleta Industrial AgTech: el CTA era ámbar con texto grafito) y la regla de `DESIGN.md` de que el naranja de marca era solo el marcador del mapa.

## Contexto

El botón principal de las dos apps («Agregar foto», «Guardar», «Enviar a revisión», «Usar foto», «Ingresar»…) era ámbar `#F5A623`/`#F5A524` con texto grafito. El dueño pidió que sea naranja `#FF6A00` con letras blancas, en el `cliente` y el `operador`, en claro y en oscuro.

El blanco sobre `#FF6A00` da unos 2,9:1. No llega al 4,5:1 que exige WCAG 2.2 AA para texto normal (ni al 3:1 de texto grande). El grafito sobre ese naranja sí llegaría (≈ 5,5:1), pero el pedido es explícito: texto blanco.

## Decisión

1. **Rol propio para el botón principal.** `PaletaCampo` gana `botonPrincipal` (`ColoresCampo.naranjaBoton`, el mismo `#FF6A00` que `naranjaMarca`), `sobreBotonPrincipal` (blanco), `botonPrincipalPresionado` (`#D45800`) y `capaBotonPrincipal` (capa de estado). Son iguales en los dos flavors y los dos temas.
2. **Lo usan el tema y los dos botones principales.** `filledButtonTheme` de `AgrocomThemeCampo`, `BotonPrimarioCampo` y `BotonPrincipalMarketplace` leen ese rol, así que todo `FilledButton` de las dos apps se pinta de naranja sin tocar pantallas.
3. **Estados.** Presionado oscurece el naranja (`#D45800`, en vez de la capa blanca que derivaría Material del texto); con foco o el puntero encima, la misma capa a medias. Deshabilitado y «enviando» conservan su comportamiento: el `BotonPrimarioCampo` deshabilitado es el naranja al 40 %; el del marketplace, gris; enviando mantiene el naranja.
4. **El ámbar no cambia.** `paleta.ambar` sigue en lo que pide atención: contador de avisos, pastillas «3 ofertas», marcas de elegido, pines del mapa, banner sin señal, el «+» de la cabecera e insignias. Solo el botón principal cambia de color.
5. **Excepción de contraste aceptada.** El par blanco/`#FF6A00` queda exento del AA por decisión del dueño (2026-12-17). `test/nucleo/ui/paleta_campo_test.dart` lo documenta en su propio grupo, con un piso (≥ 2,8:1) para que no empeore; los demás pares conservan sus umbrales AA y AAA.

## Consecuencias

- Se regeneran los goldens con botón principal de las dos apps.
- La muestra de «Apariencia» pinta la acción en el naranja del botón.
- Mitigaciones del contraste bajo: la etiqueta del botón es grande y gruesa (16/700 en el operador, 17/800 en el cliente), el botón mide 56 de alto y su función se anuncia al lector de pantalla. Si el uso a pleno sol muestra problemas, la salida es volver al texto grafito sobre el mismo naranja (≈ 5,5:1) sin cambiar el relleno.
