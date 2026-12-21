import 'package:flutter/painting.dart';

/// Colores para texto y velos que van encima de una foto. No salen de la
/// paleta del tema porque la foto es oscura en ambos modos; los velos
/// garantizan el contraste.
abstract final class SobreFotoCampo {
  static const Color texto = Color(0xFFFFFFFF);
  static const Color textoSecundario = Color(0xFFE6EBE7);

  /// Fondo oscuro translúcido del distintivo de rol sobre una foto.
  static const Color fondoDistintivo = Color(0x99101418);
  static const Color puntoInactivo = Color(0x80FFFFFF);

  /// Fondo de una pantalla de foto a sangre (la portada): negro, por si la
  /// foto tarda o no cubre todo.
  static const Color fondo = Color(0xFF000000);

  /// Velo superior: oscurece la barra de estado.
  static const List<Color> veloSuperior = [
    Color(0xA6050A06),
    Color(0x73050A06),
    Color(0x00050A06),
  ];

  /// Velo general de la portada: deja libre la foto y oscurece el pie.
  static const List<Color> veloPortada = [
    Color(0x00050A06),
    Color(0x00050A06),
    Color(0xB3050A06),
    Color(0xE6050A06),
  ];

  /// Velo propio del bloque de texto.
  static const List<Color> veloTexto = [
    Color(0x00050A06),
    Color(0x99050A06),
    Color(0xCC050A06),
  ];

  /// Opacidad mínima del velo bajo un texto que debe llegar a AAA (7:1) aun
  /// sobre la zona más clara de la foto (blanco puro): con 75 % de
  /// [_veloAaa], [texto] queda en 10,3:1 y [textoSecundario] en 8,5:1. Lo
  /// vigila `test/nucleo/ui/sobre_foto_campo_test.dart`.
  static const double opacidadMinimaAaa = 0.75;

  static const Color _veloAaa = Color(0xBF050A06);

  /// Fondo de la marca arriba de la portada del operador: crece con el texto
  /// y nunca baja de [opacidadMinimaAaa].
  static const List<Color> veloMarcaAaa = [Color(0xD9050A06), _veloAaa];

  /// Fondo del bloque de texto y acciones al pie de la portada del operador:
  /// de [opacidadMinimaAaa] hacia abajo, más oscuro.
  static const List<Color> veloTextoAaa = [_veloAaa, Color(0xE6050A06)];

  /// Fundido entre la foto libre y un velo AAA: de transparente a
  /// [opacidadMinimaAaa]. Ningún texto va encima del fundido.
  static const List<Color> fundidoAaa = [Color(0x00050A06), _veloAaa];

  /// Fondo casi negro de la alerta de nueva solicitud del operador.
  static const Color fondoAlerta = Color(0xFF050A06);

  /// Velo de la alerta sobre la foto: transparente arriba, 75 % a media
  /// altura y 90 % al pie (con `stops` 0,2 / 0,55 / 1).
  static const List<Color> veloAlerta = [
    Color(0x00050A06),
    Color(0xBF050A06),
    Color(0xE6050A06),
  ];

  /// Fundido bajo las acciones de la alerta: de transparente a 95 %.
  static const List<Color> fundidoAlerta = [
    Color(0x00050A06),
    Color(0xF2050A06),
  ];
}
