import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/avatar_aleatorio.dart';
import 'package:agrocom_field/nucleo/ui/colores_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/saludo_sobre_mapa_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/saludo_por_hora.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Una fuente que solo anota la URL pedida: ninguna prueba toca la red.
class _FuenteQueAnota implements FuenteAvatar {
  final urls = <Uri>[];

  @override
  Widget construir(Uri url, double tamano, Widget respaldo) {
    urls.add(url);
    return const ColoredBox(key: ValueKey('svg-local'), color: Colors.teal);
  }
}

void main() {
  Future<void> montar(
    WidgetTester tester, {
    ModoVisualCampo modo = ModoVisualCampo.claro,
    double escala = 1,
    FuenteAvatar fuente = const FuenteAvatarSinRed(),
    String? cuentaId = 'cuenta-42',
    VoidCallback? alTocar,
    bool colapsa = true,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(
          body: FuenteAvatarAmbito(
            fuente: fuente,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SaludoConAvatarCampo(
                franja: FranjaDelDia.tarde,
                nombre: 'Hugo',
                colapsaConTextoGrande: colapsa,
                avatar: AvatarCuenta(
                  key: const ValueKey('av'),
                  cuentaId: cuentaId,
                  iniciales: 'H',
                  etiqueta: 'Tu perfil',
                  alTocar: alTocar,
                ),
                accion: const SizedBox.square(
                  key: ValueKey('campana'),
                  dimension: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('avatar a la izquierda del saludo y campana a la derecha', (
    t,
  ) async {
    await montar(t);
    final avatar = t.getRect(find.byKey(const ValueKey('av')));
    final saludo = t.getRect(find.byKey(const ValueKey('saludo-franja')));
    final campana = t.getRect(find.byKey(const ValueKey('campana')));
    expect(avatar.right, lessThanOrEqualTo(saludo.left));
    expect(saludo.right, lessThanOrEqualTo(campana.left));
    expect(find.text('Buenas tardes'), findsOneWidget);
  });

  for (final modo in [ModoVisualCampo.claro, ModoVisualCampo.oscuro]) {
    testWidgets('colores del tema ($modo): franja en el texto, nombre en verde '
        'de marca, con sombra', (t) async {
      await montar(t, modo: modo);
      final paleta = modo == ModoVisualCampo.claro
          ? PaletaCampo.claroCliente
          : PaletaCampo.oscuro;
      final franja = t.widget<Text>(
        find.byKey(const ValueKey('saludo-franja')),
      );
      expect(franja.style!.color, paleta.texto);
      expect(franja.style!.shadows, isNotEmpty);
      final hola = t.widget<Text>(find.byKey(const ValueKey('saludo-hola')));
      expect(hola.style!.shadows, isNotEmpty);
      final nombre = (hola.textSpan! as TextSpan).children!.single as TextSpan;
      expect(nombre.text, 'Hugo');
      expect(nombre.style!.color, paleta.acentoTexto);
    });
  }

  test('el nombre en verde alcanza 4,5:1 sobre los fondos reales', () {
    const tesela = Color(0xFFFFFFFF);
    // Claro (cliente y operador): sobre el fondo y sobre el mapa con su velo.
    for (final paleta in [PaletaCampo.claroCliente, PaletaCampo.claroOperador]) {
      expect(
        ContrasteWcag.ratio(paleta.acentoTexto, paleta.fondo),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
      final sobreMapa = Color.alphaBlend(ColoresCampo.veloMapaClaro, tesela);
      expect(
        ContrasteWcag.ratio(paleta.acentoTexto, sobreMapa),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
      );
    }
    // Oscuro: la variante clara sobre el fondo y sobre el velo del mapa.
    const oscuro = PaletaCampo.oscuro;
    expect(
      ContrasteWcag.ratio(oscuro.acentoTexto, oscuro.fondo),
      greaterThanOrEqualTo(ContrasteWcag.aaTexto),
    );
    final velado = Color.alphaBlend(ColoresCampo.veloMapaCampo, tesela);
    final conDegradado = Color.alphaBlend(
      oscuro.fondo.withValues(alpha: VeloSuperiorMapaCampo.opacidad),
      velado,
    );
    expect(
      ContrasteWcag.ratio(oscuro.acentoTexto, conDegradado),
      greaterThanOrEqualTo(ContrasteWcag.aaTexto),
    );
  });

  for (final modo in [ModoVisualCampo.claro, ModoVisualCampo.oscuro]) {
    for (final escala in [1.0, 2.0]) {
      testWidgets('sin desborde en 360x640 ($modo, texto al $escala)', (
        t,
      ) async {
        await montar(t, modo: modo, escala: escala, colapsa: false);
        expect(t.takeException(), isNull);
        expect(find.text('Hola, Hugo', findRichText: true), findsOneWidget);
        await montar(t, modo: modo, escala: escala);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('sin red queda el avatar de iniciales', (t) async {
    await montar(t);
    expect(find.text('H'), findsOneWidget);
  });

  testWidgets('con red muestra el SVG y la URL no lleva datos personales', (
    t,
  ) async {
    final fuente = _FuenteQueAnota();
    await montar(t, fuente: fuente, cuentaId: 'cuenta-42');
    expect(find.byKey(const ValueKey('svg-local')), findsOneWidget);
    final url = fuente.urls.single;
    expect(url.host, 'avataaars.io');
    expect(url.queryParameters['avatarStyle'], 'Circle');
    expect(url.toString(), isNot(contains('cuenta-42')));
    expect(url.toString(), isNot(contains('Hugo')));
    expect(url.queryParameters.keys, containsAll(['topType', 'skinColor']));
  });

  test('la misma cuenta da siempre el mismo avatar y otras varían', () {
    expect(AvataaarsCuenta.de('7').url, AvataaarsCuenta.de('7').url);
    final distintos = {
      for (var i = 0; i < 40; i++) AvataaarsCuenta.de('$i').url.toString(),
    };
    expect(distintos.length, greaterThan(20));
    for (var i = 0; i < 200; i++) {
      final p = AvataaarsCuenta.de('c$i').parametros;
      expect(['Smile', 'Default'], contains(p['mouthType']));
      expect(['Default', 'Happy'], contains(p['eyeType']));
    }
  });

  test('todos los avatares son masculinos: pelo corto o gorro, sin hijab', () {
    const cabello = {
      'ShortHairShortFlat',
      'ShortHairShortRound',
      'ShortHairShortWaved',
      'ShortHairSides',
      'ShortHairTheCaesar',
      'ShortHairDreads01',
      'ShortHairFrizzle',
      'Hat',
      'WinterHat2',
      'NoHair',
    };
    const barba = {'Blank', 'BeardLight', 'BeardMedium', 'MoustacheFancy'};
    for (var i = 0; i < 500; i++) {
      final p = AvataaarsCuenta.de('cuenta-$i').parametros;
      expect(cabello, contains(p['topType']));
      expect(barba, contains(p['facialHairType']));
      expect(p['topType'], isNot(contains('LongHair')));
      expect(p['topType'], isNot(contains('Hijab')));
    }
  });

  testWidgets('siempre avataaars: no hay foto de perfil que lo reemplace', (
    t,
  ) async {
    final fuente = _FuenteQueAnota();
    await montar(t, fuente: fuente, cuentaId: 'demo-cliente-1');
    expect(fuente.urls, hasLength(1));
    expect(fuente.urls.single.host, 'avataaars.io');
  });

  testWidgets('sin id de cuenta quedan las iniciales como respaldo', (t) async {
    final fuente = _FuenteQueAnota();
    await montar(t, fuente: fuente, cuentaId: null);
    expect(fuente.urls, isEmpty);
    expect(find.text('H'), findsOneWidget);
  });

  testWidgets('tocable: botón «Tu perfil» de al menos 48 dp que avisa', (
    t,
  ) async {
    var toques = 0;
    await montar(t, alTocar: () => toques++);
    final caja = t.getSize(
      find
          .descendant(
            of: find.byKey(const ValueKey('av')),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(caja.width, greaterThanOrEqualTo(48));
    expect(caja.height, greaterThanOrEqualTo(48));
    await t.tap(find.byKey(const ValueKey('av')));
    expect(toques, 1);
    expect(find.bySemanticsLabel('Tu perfil'), findsOneWidget);
  });

  testWidgets('decorativo: no se anuncia ni se toca', (t) async {
    await montar(t);
    expect(find.bySemanticsLabel('Tu perfil'), findsNothing);
  });
}
