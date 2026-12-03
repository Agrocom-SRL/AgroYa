---
name: ux-buenas-practicas-movil
description: Pautas de buen y mal diseño UI/UX para apps móviles (zona del pulgar, un CTA, jerarquía, simetría de espaciado, formularios, estados vacíos con ilustración, errores, animación con propósito, imágenes a sangre) extraídas de comparativos reales, más su aplicación en Agrocom. Usar antes de diseñar o rediseñar cualquier pantalla de esta app o de una app nueva, y al revisar una pantalla que "se ve simple" o "se ve sobrecargada".
---

# UX buena y mala en móvil — base de diseño

Fuente: 15 comparativos «Good vs Bad UX» recopilados por el dueño (zona del pulgar, perfil, bienvenida, formularios, planes, estados vacíos, Slack/Teams, Telegram/WhatsApp, Booking/Ryanair, Glassdoor/Workday, Apple). Este skill es la base para esta app y para las siguientes. Complementa `diseno-movil-flutter` (tokens, paleta, accesibilidad); si chocan, gana el que sea más estricto.

## Las 12 pautas

1. **Acción principal en la zona del pulgar.** El CTA va abajo, a ancho completo, nunca arriba a la derecha. La cabecera solo orienta (volver, título). El ojo recorre: título → contenido → CTA, sin saltar a una esquina.
2. **Un solo CTA lleno por pantalla.** Si hay dos acciones, la principal va llena (ámbar) y la secundaria de contorno, apiladas con el mismo ancho, alto y radio. Botones iguales en forma y tamaño, nunca uno gris y otro amarillo de estilos distintos.
3. **Menos elementos, mejor elegidos.** Si algo no ayuda a decidir o actuar, se quita. Señales de sobrecarga: más de tres colores de acento, banners de oferta, tres niveles de navegación, más de un CTA, texto en mayúsculas gritando, íconos sin etiqueta.
4. **Jerarquía clara y visible.** Título grande y fuerte, apoyo en gris legible (contraste AA), cifras en peso alto. Lo importante pesa más; lo demás se atenúa sin volverse ilegible (el «malo» suele tener todo gris claro).
5. **Simetría y ritmo de espaciado.** Dentro de un mismo cuadro: mismo padding en los cuatro lados, misma separación entre filas (escala de 4: 8, 12, 16, 24), mismo alto de fila, ícono y texto alineados al mismo eje, y una sola columna de borde izquierdo. Entre grupos distintos, el doble que dentro de un grupo (proximidad). Los elementos hermanos (tarjetas de métricas, chips, botones) miden lo mismo.
6. **Imagen a sangre cuando es bienvenida o perfil.** La foto llena el fondo y el texto va encima sobre un degradado oscuro; el avatar se solapa con la cabecera. Evitar foto pequeña en caja con texto arriba y botones aparte.
7. **Comparar opciones en tarjetas lado a lado, no en lista de radios.** La opción elegida se eleva y lleva borde de acento. Cada tarjeta: etiqueta, cifra grande, unidad en gris.
8. **Formularios en una columna.** Etiqueta encima del campo, un campo por fila, errores en línea, botón al final a ancho completo. Nada de dos campos por fila en teléfono.
9. **Estados vacíos como oportunidad.** Ilustración o imagen + una frase que oriente + máximo dos beneficios + el CTA. Nunca «No tienes nada» solo.
10. **Errores: reconocer, diagnosticar, recuperar.** Qué pasó en lenguaje llano, qué hacer, y el botón para hacerlo. Sin códigos.
11. **Precio y estado siempre claros.** Un solo precio final, sin costos escondidos; el resumen de «lo que importa» al alcance (cifra grande, estado con ícono y texto, no solo color).
12. **Consistencia entre plataformas y pantallas.** Mismo componente para lo mismo; fila de lista = ícono en burbuja + título + apoyo + dato a la derecha; mismo radio, mismo borde, misma sombra.

## Ilustración, imagen y animación (que no se vea plano)

- **Un héroe por pantalla clave, no por todas.** Cabecera de color con forma (esquinas inferiores redondeadas) o foto con degradado en inicio, perfil, portada y vacíos. Las pantallas de trabajo (formularios, listas) quedan limpias.
- **Íconos solo de Material** (`Icons.*_rounded` / `_outlined`), dentro de una burbuja ámbar (`IconoBurbujaCampo`) cuando marcan una fila o beneficio. Nada de íconos dibujados a mano. Para lote: `Icons.landscape`; dron: `Icons.flight`; oferta: `Icons.handshake`; mapa: `Icons.map`.
- **Ilustración de estado vacío.** Composición de formas simples + ícono de Material grande sobre un círculo tonal, o animación Lottie (paquete `lottie` ya está en `pubspec.yaml`) en vacíos, éxito y carga larga. Máximo 160 dp de alto.
- **Fotos reales de campo** (`assets/imagenes/`, comprimidas): dron pulverizando, lote, equipo. Siempre con degradado para que el texto sobre foto cumpla contraste.
- **Animación con propósito, 150 a 300 ms:** entrada escalonada de tarjetas (fundido + desplazamiento de 12 dp, retraso de 40 ms por elemento), cifras que cuentan hasta su valor, el CTA que aparece al final, `Hero` del avatar al detalle. Respetar «reducir movimiento» (`MediaQuery.disableAnimations`): sin movimiento, solo aparece.
- Nada decorativo en bucle; nada que retrase una acción.

## Aplicación en Agrocom

- **Temas:** solo Claro (predeterminado en los dos flavors) y Oscuro (alto contraste AAA sobre un fondo casi negro y neutro, no negro puro, para que los verdes se distingan). Son dos modos, no tres: el oscuro fusiona lo que un diseño anterior separaba en «Oscuro» y «Campo AAA» — detalle en `DESIGN.md` §7 y en el skill `diseno-movil-flutter`. Ver [[dos temas]] en la memoria del proyecto y `lib/nucleo/ui/paleta_campo.dart`.
- **Color 60/30/10:** 60 % neutros (fondo, superficies), 30 % verde de marca (cabeceras, identidad, navegación activa), 10 % ámbar donde debe concentrarse el usuario: el botón principal del marketplace, los contadores y lo que pide respuesta, lo elegido, lo urgente y las alertas; nunca un bloque grande. Toda acción secundaria va en verde, nunca en grafito.
- **Cabecera con pasto:** `CabeceraVerdeCampo(conPasto: true)` en las páginas con cabecera de las dos apps y en los dos temas (banda verde con pasto, radio 32 solo abajo, solo el título en la banda); `CabeceraPerfilCampo` en Perfil (avatar centrado). Propiedades y el inicio del operador son mapa a sangre. El Inicio del cliente ya no lleva cabecera verde: es de fondo claro con un saludo simple y una tarjeta fotográfica como héroe (ver «imagen a sangre» arriba).
- **CTA:** `BotonPrimarioCampo` (ámbar) al pie, una por pantalla, con `BarraAccionesCampo`; secundario siempre `BotonSecundarioCampo` en verde.
- **Espaciado:** tokens `EspaciadoCampo`; el padding de una tarjeta es el mismo en los cuatro lados, y entre filas de una misma tarjeta `EspaciadoCampo.m`.
- **Toque con feedback:** `PresionableCampo` en toda tarjeta o fila tocable (se encoge a 0,97 en 120 ms; respeta «reducir movimiento»).
- **Carrusel con peek (patrón «Mis campos»):** tarjetas de ancho fijo que dejan asomar la siguiente, sin avance automático, con una casilla «Ver todas» al final — la variante de este sistema de la pauta 1 (zona del pulgar) y la pauta 12 (consistencia) para listas horizontales.
- **Mapa + hoja:** un mapa nunca es un bloque aislado — se abre a pantalla completa con `MapaConHojaCampo` y lo que lo acompaña va en su hoja (tres alturas con la mínima casi a ras, como Apple Maps), nunca en una lista separada debajo; los controles del mapa son chicos y translúcidos, con el área táctil por fuera de lo visible.
- **Operador:** además, objetivos de 56 dp o más (72 dp en sus controles de modo campo) y alto contraste; el lote no tiene señal, así que los vacíos y errores explican qué queda guardado sin red.

## Checklist rápida antes de abrir el PR

- [ ] ¿El CTA está abajo, a ancho completo, y es el único relleno?
- [ ] ¿Se entiende en dos segundos qué es y qué hacer?
- [ ] ¿Los espacios dentro de cada cuadro son simétricos y de la escala de 4?
- [ ] ¿Hay un héroe (color con forma, foto o ilustración) en las pantallas clave?
- [ ] ¿Los vacíos orientan con imagen y CTA?
- [ ] ¿Los errores dicen qué hacer?
- [ ] ¿Las animaciones duran 150 a 300 ms y respetan reducir movimiento?
- [ ] ¿Solo íconos de Material?
- [ ] En el cliente, ¿el ámbar aparece solo en el CTA principal y el contador de notificaciones, con toda secundaria en verde?
