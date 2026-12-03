// El velo de la foto de las pantallas de acceso: el texto blanco que va
// directo sobre la foto (la marca y la barra de volver) llega a 4,5:1 aun
// sobre el peor píxel posible de la foto (blanco puro), en todas las paletas.

import 'package:agrocom_field/nucleo/ui/componentes/fondo_acceso_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/sobre_foto_campo.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// `PaletaCampo.claro` no la usa ningún flavor (ver su documentación).
const _paletas = {
  'claroCliente': PaletaCampo.claroCliente,
  'claroOperador': PaletaCampo.claroOperador,
  'oscuro': PaletaCampo.oscuro,
};

const _blanco = Color(0xFFFFFFFF);

/// Opacidad del velo en la fracción [t] (0 arriba, 1 abajo) de la foto.
double _opacidadEn(LinearGradient velo, double t) {
  final stops = velo.stops!;
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i]) {
      final k = (t - stops[i - 1]) / (stops[i] - stops[i - 1]);
      return velo.colors[i - 1].a +
          (velo.colors[i].a - velo.colors[i - 1].a) * k;
    }
  }
  return velo.colors.last.a;
}

void main() {
  for (final MapEntry(key: nombre, value: paleta) in _paletas.entries) {
    group('velo de $nombre', () {
      final velo = FondoAccesoCampo.velo(paleta);

      test('el texto blanco llega a 4,5:1 en toda la mitad inferior', () {
        for (var t = FondoAccesoCampo.inicioZonaTexto; t <= 1.0; t += 0.05) {
          final peor = Color.alphaBlend(
            FondoAccesoCampo.colorVelo(
              paleta,
            ).withValues(alpha: _opacidadEn(velo, t)),
            _blanco,
          );
          expect(
            ContrasteWcag.ratio(SobreFotoCampo.texto, peor),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: 'fracción $t de la foto',
          );
        }
      });

      test(
        'deja la foto visible en el medio y oscurece la barra de estado',
        () {
          expect(_opacidadEn(velo, 0.25), lessThanOrEqualTo(0.3));
          expect(
            _opacidadEn(velo, 0),
            greaterThanOrEqualTo(FondoAccesoCampo.opacidadVeloFoto),
          );
          // Íconos claros de la barra de estado sobre un cielo blanco.
          final barra = Color.alphaBlend(
            FondoAccesoCampo.colorVelo(
              paleta,
            ).withValues(alpha: _opacidadEn(velo, 0)),
            _blanco,
          );
          expect(
            ContrasteWcag.ratio(SobreFotoCampo.texto, barra),
            greaterThanOrEqualTo(ContrasteWcag.aaComponente),
          );
        },
      );
    });
  }

  test('el velo del oscuro es el verde casi negro de las cabeceras', () {
    expect(
      FondoAccesoCampo.colorVelo(PaletaCampo.oscuro),
      isNot(PaletaCampo.oscuro.cabecera),
    );
  });

  test('la foto mide una fracción de la pantalla con tope en tablets', () {
    expect(FondoAccesoCampo.alturaFoto(const Size(360, 640)), 240);
    expect(
      FondoAccesoCampo.alturaFoto(const Size(412, 915)),
      closeTo(329.4, 1),
    );
    expect(FondoAccesoCampo.alturaFoto(const Size(834, 1194)), 360);
  });
}
