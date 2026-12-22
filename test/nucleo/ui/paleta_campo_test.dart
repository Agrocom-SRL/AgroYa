// Contraste WCAG de cada par rol/superficie de la paleta, en los tres modos.
// Si un color se toca y deja de cumplir, este test lo dice antes que un
// usuario bajo el sol.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/contraste_wcag.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el contraste de referencia de la fórmula coincide con el estándar', () {
    expect(ContrasteWcag.ratio(Colors.black, Colors.white), closeTo(21, 0.001));
    expect(ContrasteWcag.ratio(Colors.white, Colors.white), closeTo(1, 0.001));
  });

  final paletas = {
    for (final modo in ModoVisualCampo.values)
      modo.name: PaletaCampo.deModo(modo),
    'claro del cliente': PaletaCampo.claroCliente,
  };
  for (final MapEntry(key: nombre, value: p) in paletas.entries) {
    group('paleta $nombre', () {
      test('texto cumple AAA sobre fondo y superficies', () {
        for (final base in [p.fondo, p.superficie, p.superficieElevada]) {
          expect(
            ContrasteWcag.ratio(p.texto, base),
            greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
          );
        }
      });

      test('texto secundario cumple AA sobre fondo y superficies', () {
        for (final base in [p.fondo, p.superficie, p.superficieElevada]) {
          expect(
            ContrasteWcag.ratio(p.textoSecundario, base),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
          );
        }
      });

      test('acento: texto sobre el relleno y acento como texto cumplen AA', () {
        expect(
          ContrasteWcag.ratio(p.sobreAcento, p.acento),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        );
        for (final base in [p.fondo, p.superficie, p.superficieElevada]) {
          expect(
            ContrasteWcag.ratio(p.acentoTexto, base),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
          );
        }
      });

      test('éxito, alerta, error e info cumplen AA como texto', () {
        for (final color in [p.exito, p.alerta, p.error, p.info]) {
          for (final base in [p.fondo, p.superficie]) {
            expect(
              ContrasteWcag.ratio(color, base),
              greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            );
          }
        }
      });

      test('texto y texto secundario cumplen AA sobre superficie2', () {
        expect(
          ContrasteWcag.ratio(p.texto, p.superficie2),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        );
        expect(
          ContrasteWcag.ratio(p.textoSecundario, p.superficie2),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        );
      });

      test('cada relleno de marca y contenedor lleva texto AA', () {
        final pares = {
          'grafito': (p.sobreGrafito, p.grafito),
          'ámbar': (p.sobreAmbar, p.ambar),
          'contenedor del acento': (
            p.sobreAcentoContenedor,
            p.acentoContenedor,
          ),
          'contenedor ámbar': (p.sobreAmbarContenedor, p.ambarContenedor),
          'contenedor info': (p.sobreInfoContenedor, p.infoContenedor),
          'contenedor error': (p.sobreErrorContenedor, p.errorContenedor),
          'post-it': (p.sobrePapel, p.papel),
          'post-it 2': (p.sobrePapel, p.papel2),
        };
        pares.forEach((nombre, par) {
          expect(
            ContrasteWcag.ratio(par.$1, par.$2),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: nombre,
          );
        });
      });

      test('los rellenos vivos se distinguen del fondo (3:1)', () {
        for (final relleno in [p.rellenoInfo, p.rellenoError]) {
          expect(
            ContrasteWcag.ratio(relleno, p.fondo),
            greaterThanOrEqualTo(ContrasteWcag.aaComponente),
            reason: '$relleno',
          );
        }
      });

      test('el borde de controles cumple 3:1 contra fondo y superficie', () {
        for (final base in [p.fondo, p.superficie]) {
          expect(
            ContrasteWcag.ratio(p.bordeFuerte, base),
            greaterThanOrEqualTo(ContrasteWcag.aaComponente),
          );
        }
      });
    });
  }

  test('el modo campo cumple AAA en todo texto y acento', () {
    final p = PaletaCampo.oscuro;
    for (final base in [
      p.fondo,
      p.superficie,
      p.superficieElevada,
      p.superficie2,
    ]) {
      for (final color in [
        p.texto,
        p.textoSecundario,
        p.acentoTexto,
        p.exito,
        p.alerta,
        p.error,
        p.info,
        p.ambar,
      ]) {
        expect(
          ContrasteWcag.ratio(color, base),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        );
      }
    }
    expect(
      ContrasteWcag.ratio(p.sobreAcento, p.acento),
      greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
    );
  });

  test('el fondo del oscuro es casi negro y neutro: los verdes se distinguen '
      'de él', () {
    final p = PaletaCampo.oscuro;
    final fondo = p.fondo;
    // Neutro: sus canales no se separan más de 4 (no es un verde profundo).
    final canales = [fondo.r, fondo.g, fondo.b].map((c) => (c * 255).round());
    expect(
      canales.reduce((a, b) => a > b ? a : b) -
          canales.reduce((a, b) => a < b ? a : b),
      lessThanOrEqualTo(4),
    );
    // No es negro puro, y es más oscuro que toda superficie.
    expect(fondo, isNot(const Color(0xFF000000)));
    for (final superficie in [
      p.superficie,
      p.superficieElevada,
      p.superficie2,
    ]) {
      expect(fondo.computeLuminance(), lessThan(superficie.computeLuminance()));
    }
    // La cabecera verde se separa del fondo (2:1 o más) y los contenedores
    // verdes son más claros que él.
    expect(ContrasteWcag.ratio(p.cabecera, fondo), greaterThanOrEqualTo(2));
    for (final verde in [p.acentoContenedor, p.navegacionActiva]) {
      expect(verde.computeLuminance(), greaterThan(fondo.computeLuminance()));
    }
  });

  test('el mapa vacío del oscuro es neutro, sobre el fondo y bajo la '
      'superficie, y los pines se leen encima', () {
    const mapa = ColoresCampo.mapaVacioOscuro;
    final p = PaletaCampo.oscuro;
    final canales = [mapa.r, mapa.g, mapa.b].map((c) => (c * 255).round());
    expect(
      canales.reduce((a, b) => a > b ? a : b) -
          canales.reduce((a, b) => a < b ? a : b),
      lessThanOrEqualTo(4),
    );
    expect(mapa.computeLuminance(), greaterThan(p.fondo.computeLuminance()));
    expect(mapa.computeLuminance(), lessThan(p.superficie.computeLuminance()));
    for (final pin in [p.acento, p.ambar]) {
      expect(
        ContrasteWcag.ratio(pin, mapa),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
      );
    }
  });

  test('el ámbar resalta lo elegido con su par legible en todo tema', () {
    for (final p in [
      PaletaCampo.claroCliente,
      PaletaCampo.claroOperador,
      PaletaCampo.oscuro,
    ]) {
      expect(
        ContrasteWcag.ratio(p.sobreAmbar, p.ambar),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
      expect(
        ContrasteWcag.ratio(p.sobreAmbarContenedor, p.ambarContenedor),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
    }
  });

  test(
    'el claro del operador cumple AAA en el texto neutro y semántico y usa el '
    'verde del cliente (ADR 0029)',
    () {
      final p = PaletaCampo.claroOperador;
      // [ambar] queda fuera a propósito: es un relleno (CTA, banner), nunca
      // texto (igual que en sistema-visual.md §2); su par de texto es
      // [sobreAmbar], comprobado más abajo junto al resto de los contenedores.
      for (final base in [
        p.fondo,
        p.superficie,
        p.superficieElevada,
        p.superficie2,
      ]) {
        for (final color in [
          p.texto,
          p.textoSecundario,
          p.alerta,
          p.error,
          p.info,
        ]) {
          expect(
            ContrasteWcag.ratio(color, base),
            greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
            reason: '$color sobre $base',
          );
        }
        // El verde es el del cliente (green-700) por decisión del dueño
        // (2026-11-30, ADR 0029): una sola identidad en las dos apps. Mide
        // AA (≥ 4,5:1), no AAA; el oscuro de campo sigue siendo AAA.
        for (final color in [p.acentoTexto, p.exito]) {
          expect(
            ContrasteWcag.ratio(color, base),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: '$color sobre $base',
          );
        }
      }
      expect(p.acento, PaletaCampo.claroCliente.acento);
      expect(p.cabecera, PaletaCampo.claroCliente.cabecera);
      expect(
        ContrasteWcag.ratio(p.sobreAcento, p.acento),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
      // Bonus ya presente en el handoff del cliente: el grafito sobre ámbar
      // también llega a AAA, aunque el test general solo le exige AA.
      expect(
        ContrasteWcag.ratio(p.sobreAmbar, p.ambar),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
      );
      final contenedores = {
        'contenedor del acento': (p.sobreAcentoContenedor, p.acentoContenedor),
        'contenedor ámbar': (p.sobreAmbarContenedor, p.ambarContenedor),
        'contenedor info': (p.sobreInfoContenedor, p.infoContenedor),
        'contenedor error': (p.sobreErrorContenedor, p.errorContenedor),
      };
      contenedores.forEach((nombre, par) {
        expect(
          ContrasteWcag.ratio(par.$1, par.$2),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
          reason: nombre,
        );
      });
    },
  );

  test(
    'el texto secundario del claro cumple AA sobre el fondo del handoff',
    () {
      // Pendiente conocido: text2 #68756D medía 4,4:1 sobre #F3F5F1.
      expect(
        ContrasteWcag.ratio(
          PaletaCampo.claro.textoSecundario,
          const Color(0xFFF3F5F1),
        ),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
    },
  );

  test('el verde pasto de apoyo cumple 3:1 contra fondo y superficie', () {
    for (final modo in ModoVisualCampo.values) {
      final p = PaletaCampo.deModo(modo);
      for (final base in [p.fondo, p.superficie]) {
        expect(
          ContrasteWcag.ratio(p.apoyo, base),
          greaterThanOrEqualTo(ContrasteWcag.aaComponente),
        );
      }
    }
  });

  test('construir() instala la paleta del modo en el tema', () {
    final tema = AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro);
    expect(tema.extension<PaletaCampo>(), PaletaCampo.claroOperador);
    expect(tema.brightness, Brightness.light);
    // Sin argumentos conserva el modo campo (tema de la app).
    expect(
      AgrocomThemeCampo.construir().extension<PaletaCampo>(),
      PaletaCampo.oscuro,
    );
  });

  test('el claro del cliente usa los tokens del handoff', () {
    const p = PaletaCampo.claroCliente;
    expect(p.cabecera, const Color(0xFF0F3D2A));
    expect(p.acento, const Color(0xFF1B6B43));
    expect(p.acentoContenedor, const Color(0xFFE1EDE3));
    expect(p.texto, const Color(0xFF1F2623));
    expect(p.textoSecundario, const Color(0xFF5E6A64));
    expect(p.fondo, const Color(0xFFF3F5F1));
    expect(p.borde, const Color(0xFFDDE3DC));
    expect(p.ambar, const Color(0xFFF5A524));
    expect(p.alerta, const Color(0xFF8A5A00));
    // Dorado vivo: complemento de la cifra, no portador (WCAG 1.4.11).
    expect(p.estrella, const Color(0xFFF2B01E));
    expect(PaletaCampo.claroOperador.estrella, const Color(0xFFB87A00));
    expect(p.colorEsqueleto, const Color(0xFFE6EAE4));
    // Verde profundo con texto blanco y su secundario: AA.
    expect(
      ContrasteWcag.ratio(p.sobreCabeceraSecundario, p.cabecera),
      greaterThanOrEqualTo(ContrasteWcag.aaTexto),
    );
    expect(
      ContrasteWcag.ratio(p.sobreNavegacionActiva, p.navegacionActiva),
      greaterThanOrEqualTo(ContrasteWcag.aaTexto),
    );
  });

  test('construir() por flavor: cada uno tiene su propio claro', () {
    final cliente = AgrocomThemeCampo.construir(
      modo: ModoVisualCampo.claro,
      flavor: Flavor.cliente,
    );
    expect(cliente.extension<PaletaCampo>(), PaletaCampo.claroCliente);
    expect(cliente.extension<TemaCampo>()?.flavor, Flavor.cliente);
    expect(cliente.extension<TemaCampo>()?.radioBotonPrincipal, 18);
    final operador = AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro);
    expect(operador.extension<PaletaCampo>(), PaletaCampo.claroOperador);
    expect(operador.extension<TemaCampo>()?.radioBotonPrincipal, 999);
    // El oscuro es común a los dos flavors.
    expect(
      AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.oscuro,
        flavor: Flavor.cliente,
      ).extension<PaletaCampo>(),
      PaletaCampo.oscuro,
    );
  });

  test('lerp interpola entre paletas', () {
    final mitad = PaletaCampo.claro.lerp(PaletaCampo.oscuro, 0.5);
    expect(
      mitad.fondo,
      Color.lerp(PaletaCampo.claro.fondo, PaletaCampo.oscuro.fondo, 0.5),
    );
  });

  test('las duraciones de interacción no superan 300 ms salvo la lenta', () {
    expect(MovimientoCampo.toque, lessThan(const Duration(milliseconds: 300)));
    expect(MovimientoCampo.rapida, lessThan(const Duration(milliseconds: 300)));
    expect(MovimientoCampo.media, lessThan(const Duration(milliseconds: 300)));
  });

  test('las clases de pantalla cortan en 600 y 840', () {
    expect(ClasePantallaCampo.deAncho(390), ClasePantallaCampo.compacto);
    expect(ClasePantallaCampo.deAncho(600), ClasePantallaCampo.medio);
    expect(ClasePantallaCampo.deAncho(834), ClasePantallaCampo.medio);
    expect(ClasePantallaCampo.deAncho(1194), ClasePantallaCampo.expandido);
  });

  testWidgets('movimiento reducido anula la duración', (tester) async {
    late Duration normal;
    late Duration reducido;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            reducido = MovimientoCampo.duracion(context, MovimientoCampo.media);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Builder(
          builder: (context) {
            normal = MovimientoCampo.duracion(context, MovimientoCampo.media);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(reducido, Duration.zero);
    expect(normal, MovimientoCampo.media);
  });

  // ADR 0060, punto 3: el ámbar es el acento. Mínimo por paleta: AA en el
  // claro del cliente; AAA en el claro del operador y en el oscuro.
  group('acento ámbar (ADR 0060)', () {
    final minimos = {
      'claro del cliente': (PaletaCampo.claroCliente, ContrasteWcag.aaTexto),
      'claro del operador': (PaletaCampo.claroOperador, ContrasteWcag.aaaTexto),
      'oscuro': (PaletaCampo.oscuro, ContrasteWcag.aaaTexto),
    };
    for (final MapEntry(key: nombre, value: (p, minimo)) in minimos.entries) {
      test('$nombre: ambarTexto como texto sobre fondo y superficies', () {
        for (final base in [p.fondo, p.superficie, p.superficieElevada]) {
          expect(
            ContrasteWcag.ratio(p.ambarTexto, base),
            greaterThanOrEqualTo(minimo),
          );
        }
        expect(
          ContrasteWcag.ratio(p.ambarTexto, p.superficie2),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        );
      });

      test('$nombre: sobreAmbar sobre ambar y el contenedor ámbar', () {
        expect(
          ContrasteWcag.ratio(p.sobreAmbar, p.ambar),
          greaterThanOrEqualTo(minimo),
        );
        expect(
          ContrasteWcag.ratio(p.sobreAmbarContenedor, p.ambarContenedor),
          greaterThanOrEqualTo(minimo),
        );
      });

      test('$nombre: ambar como gráfico sobre la pestaña activa (3:1)', () {
        expect(
          ContrasteWcag.ratio(p.ambar, p.navegacionActiva),
          greaterThanOrEqualTo(ContrasteWcag.aaComponente),
        );
      });
    }

    test('ambarTexto nace con el valor de alerta de cada paleta', () {
      for (final p in [
        PaletaCampo.claro,
        PaletaCampo.claroCliente,
        PaletaCampo.claroOperador,
        PaletaCampo.oscuro,
      ]) {
        expect(p.ambarTexto, p.alerta);
      }
    });

    test('el ámbar de relleno nunca alcanza para texto en los claros', () {
      for (final p in [PaletaCampo.claroCliente, PaletaCampo.claroOperador]) {
        expect(
          ContrasteWcag.ratio(p.ambar, p.superficie),
          lessThan(ContrasteWcag.aaComponente),
        );
        expect(p.ambarTexto, isNot(p.ambar));
      }
    });
  });

  group('pin de ubicación', () {
    test('cada paleta lleva el valor de tokens.json (locationPin)', () {
      for (final p in [
        PaletaCampo.claro,
        PaletaCampo.claroCliente,
        PaletaCampo.claroOperador,
      ]) {
        expect(p.pinUbicacion, const Color(0xFFD93025));
      }
      expect(PaletaCampo.oscuro.pinUbicacion, const Color(0xFFFF6B5E));
    });

    test('el pin se distingue de su contorno de superficie (3:1)', () {
      for (final p in [
        PaletaCampo.claro,
        PaletaCampo.claroCliente,
        PaletaCampo.claroOperador,
        PaletaCampo.oscuro,
      ]) {
        expect(
          ContrasteWcag.ratio(p.pinUbicacion, p.superficie),
          greaterThanOrEqualTo(ContrasteWcag.aaComponente),
        );
      }
    });

    test('el pin no es el rojo de error ni el ámbar de los demás pines', () {
      for (final p in [
        PaletaCampo.claro,
        PaletaCampo.claroCliente,
        PaletaCampo.claroOperador,
        PaletaCampo.oscuro,
      ]) {
        expect(p.pinUbicacion, isNot(p.ambar));
        expect(p.pinUbicacion, isNot(p.rellenoError));
      }
    });
  });
}
