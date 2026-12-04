# Diseño de la interfaz

| Contenido | Dónde |
|---|---|
| Guía de diseño viva (principios, color, tipografía, componentes) | [`../../DESIGN.md`](../../DESIGN.md) |
| Sistema visual implementado en código | [`sistema-visual.md`](sistema-visual.md) |
| API y ejemplos de los componentes nuevos (listas paginadas, envío, avisos, íconos, transiciones, mapa expandible) | [`componentes.md`](componentes.md) |
| Cómo se escriben los textos de las apps (español neutro, vocabulario, ejemplos) | [`guia-de-textos.md`](guia-de-textos.md) |
| Especificación de las 21 pantallas (medidas, comportamiento) | [`especificacion-pantallas.md`](especificacion-pantallas.md) |
| Tokens del handoff original (`tokens.json`, `tokens.css`, `agrocom_tokens.dart`) | [`tokens/`](tokens/) |
| Capturas de referencia del diseño (claro, oscuro, campo AAA) | [`referencia/`](referencia/) |
| Prototipo HTML con las 21 pantallas (abrir `prototipo/Agrocom Direcciones.dc.html`) y sus fotos de demo | [`prototipo/`](prototipo/) |
| Capturas de la app corriendo | [`capturas/`](capturas/) |

El prototipo, las capturas de `referencia/` y `tokens/` son la referencia de diseño tal como se entregó, no código: describen el handoff original de tres variantes (claro, oscuro y campo AAA). Los valores vigentes viven en `lib/nucleo/ui/paleta_campo.dart` (`PaletaCampo`), con dos modos — claro y un oscuro que fusiona el antiguo oscuro y el antiguo campo AAA (DESIGN.md §7) — y `sistema-visual.md` los documenta ya fusionados. Las fotos de `prototipo/assets/` son de demo (Unsplash) y la captura satelital no puede ir a producción.
