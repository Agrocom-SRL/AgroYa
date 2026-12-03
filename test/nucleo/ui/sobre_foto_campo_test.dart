// Los velos AAA de la portada del operador: el texto blanco y el secundario
// llegan a 7:1 aun sobre la zona más clara posible de la foto (blanco puro).

import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/sobre_foto_campo.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// El velo [velo] sobre un píxel blanco de la foto.
Color _sobreBlanco(Color velo) =>
    Color.alphaBlend(velo, const Color(0xFFFFFFFF));

void main() {
  final velosConTexto = {
    'veloMarcaAaa': SobreFotoCampo.veloMarcaAaa,
    'veloTextoAaa': SobreFotoCampo.veloTextoAaa,
  };

  for (final MapEntry(key: nombre, value: velo) in velosConTexto.entries) {
    test('$nombre nunca baja de la opacidad mínima AAA', () {
      for (final color in velo) {
        expect(
          color.a,
          greaterThanOrEqualTo(SobreFotoCampo.opacidadMinimaAaa - 0.005),
          reason: '$nombre: $color',
        );
      }
    });

    test('$nombre deja el texto en AAA sobre una foto blanca', () {
      for (final color in velo) {
        final fondo = _sobreBlanco(color);
        expect(
          ContrasteWcag.ratio(SobreFotoCampo.texto, fondo),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        );
        expect(
          ContrasteWcag.ratio(SobreFotoCampo.textoSecundario, fondo),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        );
      }
    });
  }

  test('el fundido termina en el velo mínimo AAA', () {
    expect(SobreFotoCampo.fundidoAaa.first.a, 0);
    expect(SobreFotoCampo.fundidoAaa.last, SobreFotoCampo.veloTextoAaa.first);
  });
}
