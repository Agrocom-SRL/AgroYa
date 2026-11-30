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

  /// Ámbar como texto sobre fondo claro (números de los accesos del inicio):
  /// el ámbar de relleno `#F5A623` no llega a 3:1 sobre blanco; este sí, en
  /// cifras grandes y en negrita.
  static const Color ambarTextoClaro = Color(0xFFC47F00);

  /// Verde pasto: apoyo de marca (relleno de íconos y gráficos, no texto).
  static const Color verdePasto = Color(0xFF4C8C3A);

  /// Verde hoja claro: primario del modo oscuro.
  static const Color acentoHojaOscuro = Color(0xFF62B66A);

  /// Verde del modo oscuro usado como texto o ícono: AA también sobre la
  /// superficie elevada (4,54:1), donde el relleno [acentoHojaOscuro] no llega.
  static const Color acentoTextoOscuro = Color(0xFF6BBE73);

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

  /// Fondo del mapa sin teselas.
  static const Color mapaVacioClaro = Color(0xFFE9EEE7);
  static const Color mapaVacioOscuro = Color(0xFF17251C);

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
