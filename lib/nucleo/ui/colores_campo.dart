import 'package:flutter/material.dart';

/// Colores base del sistema visual Industrial AgTech (DESIGN.md): verde agrícola y verde pasto de marca, y la
/// paleta de alto contraste del modo "campo" (ADR 0008), pensada para uso a
/// sol fuerte y con guantes. El tema que la aplica es
/// `AgrocomThemeCampo.construir()`.
///
/// [textoPrincipal] nunca cambia de tono para expresar jerarquía — eso lo
/// resuelve la opacidad (ver [OpacidadesCampo]), igual que el mockup de origen.
abstract final class ColoresCampo {
  /// Verde agrícola: primario de marca en modo claro.
  static const Color verdeHoja = Color(0xFF347A36);

  /// Verde hierba profundo: banda de cabecera del perfil y héroes. Sale de la
  /// hierba de referencia del dueño (media #21691F); más oscuro y saturado que
  /// [verdeHoja], así no se lee como verde lechuga bajo un velo sobre foto.
  static const Color verdeHierba = Color(0xFF1A6420);

  /// Naranja de marca (#FF6A00): el marcador que la persona coloca en el
  /// mapa para ubicar su propiedad y, desde el ADR 0057, el relleno del
  /// botón principal ([naranjaBoton]). Nunca como color de texto.
  static const Color naranjaMarca = Color(0xFFFF6A00);

  // --- Tema claro del cliente (handoff «AgroYa Cliente») ---

  /// Verde profundo (green-900): cabeceras, pestaña activa, contadores y
  /// texto sobre el verde tenue.
  static const Color verdeProfundo = Color(0xFF0F3D2A);

  /// Verde bosque (green-700): acento del cliente — bordes de selección y
  /// foco, enlaces y barra de progreso.
  static const Color verdeBosque = Color(0xFF1B6B43);

  /// Verde tenue (green-100): chips seleccionados, pastillas de estado y
  /// casillas de ícono.
  static const Color verdeTenue = Color(0xFFE1EDE3);

  /// Texto secundario sobre [verdeProfundo] (green-text-on-dark).
  static const Color sobreVerdeProfundoSecundario = Color(0xFFCFE3D4);

  /// Grafito: texto principal del cliente.
  static const Color grafitoCliente = Color(0xFF1F2623);

  /// Texto secundario del cliente (muted).
  static const Color apagadoCliente = Color(0xFF5E6A64);

  /// Borde de campos y divisores del cliente.
  static const Color bordeCliente = Color(0xFFDDE3DC);

  /// Bloques de carga del cliente: base y brillo.
  static const Color esqueletoCliente = Color(0xFFE6EAE4);
  static const Color esqueletoBrilloCliente = Color(0xFFEEF1EC);

  /// Ámbar del cliente: contador de notificaciones, marcas y pines (la
  /// acción principal usa [naranjaBoton] desde el ADR 0057).
  static const Color ambarCliente = Color(0xFFF5A524);

  /// Relleno del botón principal en los dos flavors y los dos temas
  /// (ADR 0057, decisión del dueño 2026-12-17): naranja con texto e ícono
  /// blancos ([sobreNaranjaBoton]). El blanco da 2,9:1 sobre este naranja:
  /// por debajo del 4,5:1 de AA para texto normal, excepción aceptada por el
  /// dueño y documentada en `paleta_campo_test.dart`.
  static const Color naranjaBoton = naranjaMarca;

  /// Botón principal presionado (y, a medias, con foco o el puntero
  /// encima): el mismo naranja oscurecido, para que el toque se note sin
  /// cambiar de familia.
  static const Color naranjaBotonPresionado = Color(0xFFD45800);

  /// Texto e ícono sobre [naranjaBoton].
  static const Color sobreNaranjaBoton = Color(0xFFFFFFFF);

  /// Ámbar como texto de advertencia («Muchos obstáculos»).
  static const Color ambarTextoCliente = Color(0xFF8A5A00);

  /// Estrella de calificación del cliente: dorado vivo de la familia del
  /// ámbar del handoff (distinto del ámbar de los botones, `#F5A524`). Es
  /// complemento, no el portador de la calificación: la cifra («4,5») y la
  /// semántica («Calificación: 4 de 5») la dicen en texto, por eso no se le
  /// exige el 3:1 de objeto gráfico (WCAG 1.4.11) sobre blanco (≈ 1,9:1).
  /// Las vacías van en contorno del mismo dorado.
  static const Color estrellaCliente = Color(0xFFF2B01E);

  /// Estrella de calificación del claro del operador: ocre más oscuro, que
  /// llega al 3:1 sobre blanco a pleno sol (ADR 0029).
  static const Color estrellaOperador = Color(0xFFB87A00);

  /// Ámbar como texto sobre fondo claro (números de los accesos del inicio):
  /// el ámbar de relleno `#F5A623` no llega a 3:1 sobre blanco; este sí, en
  /// cifras grandes y en negrita.
  static const Color ambarTextoClaro = Color(0xFFC47F00);

  /// Ámbar del foco de los campos en tema claro: línea o borde del campo
  /// enfocado, cursor y manijas de selección. El ámbar de relleno
  /// (`#F5A524`) da 2,0:1 sobre blanco y `ambarTextoClaro` queda en 2,999:1
  /// sobre el fondo `#F3F5F1`; este llega a 3,6:1 sobre blanco, 3,3:1 sobre
  /// el fondo y 3,1:1 sobre `superficie2` (≥ 3:1, WCAG 1.4.11). En oscuro
  /// el foco usa [acentoAmbar] (12:1 sobre la superficie).
  static const Color ambarFocoClaro = Color(0xFFB87A00);

  // --- Tema claro del operador (ADR 0029): misma familia del cliente,
  // oscurecida donde hacía falta para AAA (7:1) en todo texto, porque el
  // operador trabaja siempre a pleno sol y con guantes. Ratios documentados
  // en el ADR y vigilados en `test/nucleo/ui/paleta_campo_test.dart`. ---

  /// Texto secundario del operador (apagadoCliente oscurecido): 7,60:1 sobre
  /// `fondo`, 8,33:1 sobre `superficie`, 7,08:1 sobre `superficie2`.
  static const Color apagadoOperador = Color(0xFF47504C);

  /// Acento del operador (verdeBosque oscurecido): acción de texto, borde de
  /// selección y foco. 8,03:1 sobre `fondo`, 8,81:1 sobre `superficie`,
  /// 7,49:1 sobre `superficie2`, 7,31:1 sobre su contenedor tonal.
  static const Color verdeBosqueOperador = Color(0xFF155535);

  /// Alerta del operador (ambar-text oscurecido): 7,65:1 sobre `fondo`,
  /// 8,40:1 sobre `superficie`, 7,14:1 sobre `superficie2`, 7,43:1 sobre su
  /// contenedor tonal.
  static const Color ambarTextoOperador = Color(0xFF6B4600);

  /// Error del operador (oscurecido): 7,81:1 sobre `fondo`, 8,57:1 sobre
  /// `superficie`, 7,28:1 sobre `superficie2`, 7,18:1 sobre su contenedor
  /// tonal.
  static const Color errorOperador = Color(0xFF902323);

  /// Información del operador (oscurecida): 7,53:1 sobre `fondo`, 8,26:1
  /// sobre `superficie`, 7,02:1 sobre `superficie2`, 7,11:1 sobre su
  /// contenedor tonal.
  static const Color infoOperador = Color(0xFF135379);

  /// Verde pasto: apoyo de marca (relleno de íconos y gráficos, no texto).
  static const Color verdePasto = Color(0xFF4C8C3A);

  /// Verde hoja claro: primario del modo oscuro.
  static const Color acentoHojaOscuro = Color(0xFF62B66A);

  /// Verde del modo oscuro usado como texto o ícono: AA también sobre la
  /// superficie elevada (4,54:1), donde el relleno [acentoHojaOscuro] no llega.
  static const Color acentoTextoOscuro = Color(0xFF6BBE73);

  /// Velo del pasto en el oscuro: un verde casi negro que oscurece la
  /// textura en vez de taparla con el verde plano de la cabecera, así las
  /// briznas se siguen viendo y el texto blanco queda en AAA.
  static const Color veloPastoOscuro = Color(0xFF0A1F0E);

  /// Píldora «Aprobado» de la cabecera de perfil: verde petróleo oscuro con
  /// letras blancas en el claro; verde suave cielo con letras negras en el
  /// oscuro. Ninguno es un verde vivo.
  static const Color insigniaAprobadoClaro = Color(0xFF0F4A47);
  static const Color sobreInsigniaAprobadoClaro = Color(0xFFFFFFFF);
  static const Color insigniaAprobadoOscuro = Color(0xFFBFE0D3);
  static const Color sobreInsigniaAprobadoOscuro = Color(0xFF000000);
  static const Color fondoProfundo = Color(0xFF000000);
  static const Color superficie = Color(0xFF0F1A13);

  /// Sombra de marcadores y botones sobre el mapa.
  static const Color sombraMapa = Color(0x55000000);

  /// Sombra proyectada del logo.
  static const Color sombraLogo = Color(0x8C000000);

  /// Sombra de una pastilla de precio sobre el mapa.
  static const Color sombraPastilla = Color(0x44000000);

  /// Halo claro de un texto sobre el mapa en el tema claro (el texto es
  /// oscuro): separa las letras de calles y etiquetas del mapa.
  static const Color haloTextoMapa = Color(0xCCFFFFFF);

  /// Sombra de un texto sobre el mapa en el modo campo (el texto es claro).
  static const Color sombraTextoMapa = Color(0xCC000000);

  /// Fondo de la atribución legal del mapa.
  static const Color atribucionMapa = Color(0xCCFFFFFF);

  /// Fondo del visor de fotos a pantalla completa.
  static const Color visorFoto = Color(0xFF000000);

  /// Velo `map-dim` sobre el mapa (tokens.json: overlay): rgb(23, 37, 28) con
  /// alfa .12 en claro, .38 en oscuro y .5 en campo. Baja el brillo de la
  /// imagen para que los pines y los lotes se lean encima.
  static const Color veloMapaClaro = Color(0x1F17251C);
  static const Color veloMapaOscuro = Color(0x6117251C);
  static const Color veloMapaCampo = Color(0x8017251C);

  /// Fondo del mapa mientras Google Maps carga. En el oscuro es un neutro casi negro, un
  /// paso por encima del fondo (`#0A0D0B`) y apenas bajo la superficie
  /// (`#141917`): no se confunde con los verdes de los pines y el lote.
  static const Color mapaVacioClaro = Color(0xFFE9EEE7);
  static const Color mapaVacioOscuro = Color(0xFF121614);

  static const Color textoPrincipal = Color(0xFFFFFFFF);

  /// CTA, éxito, dato positivo, registro ya sincronizado (modo campo).
  static const Color acentoHoja = Color(0xFF8EE08F);

  /// Fondo/borde de alerta y estado pendiente — nunca como color de texto
  /// (para eso, [acentoAmbarTexto], con mejor contraste sobre
  /// [fondoProfundo]).
  static const Color acentoAmbar = Color(0xFFFFC547);
  static const Color acentoAmbarTexto = Color(0xFFFFE3A3);

  /// Error / reintento. 9,92:1 sobre [fondoProfundo], 7,09:1 sobre la superficie 2 (AAA).
  /// Oro de las estrellas de calificación: igual en claro y oscuro y distinto
  /// del ámbar de los botones. Gradiente de tres paradas para el brillo.
  static const Color doradoClaro = Color(0xFFFFE08A);
  static const Color dorado = Color(0xFFFFC107);
  static const Color doradoOscuro = Color(0xFFE0A100);
  static const List<Color> gradienteDorado = [
    doradoClaro,
    dorado,
    doradoOscuro,
  ];

  static const Color acentoRojo = Color(0xFFFF9494);
}

/// Escala fija de opacidad para [ColoresCampo.textoPrincipal] — reproduce la
/// jerarquía tipográfica por opacidad del mockup de origen, para que
/// ninguna pantalla invente su propio valor suelto.
abstract final class OpacidadesCampo {
  static const double atenuada = 0.48;
  static const double secundaria = 0.55;
  static const double media = 0.62;
  static const double alta = 0.7;
  static const double casiPlena = 0.8;
  static const double plena = 1.0;
}
