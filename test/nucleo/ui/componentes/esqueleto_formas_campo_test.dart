// Cada esqueleto con la forma de un componente real: se pinta, no desborda
// en un teléfono de 360x640 ni con el texto al 200 %, anuncia «Cargando» una
// sola vez y, con «reducir movimiento», queda estático.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _variantes = <String, Widget>{
  'EsqueletoTarjetaSolicitudCliente': const EsqueletoTarjetaSolicitudCliente(),
  'EsqueletoTarjetaContrato': const EsqueletoTarjetaContrato(),
  'EsqueletoTarjetaPropiedad': const EsqueletoTarjetaPropiedad(),
  'EsqueletoFilaAviso': const EsqueletoFilaAviso(),
  'EsqueletoBandejaAvisos': const EsqueletoBandejaAvisos(),
  'EsqueletoBurbujasChat': const EsqueletoBurbujasChat(),
  'EsqueletoTarjetaOfertaCampo': const EsqueletoTarjetaOfertaCampo(),
  'EsqueletoGrupoFilasCampo': const EsqueletoGrupoFilasCampo(),
  'EsqueletoCifrasPerfil': const EsqueletoCifrasPerfil(),
  'EsqueletoPerfilCuenta': const EsqueletoPerfilCuenta(),
  'EsqueletoTarjetaPersona': const EsqueletoTarjetaPersona(),
  'EsqueletoDetalleSolicitud': const EsqueletoDetalleSolicitud(altoMapa: 200),
  'EsqueletoDetalleSolicitud sin mapa': const EsqueletoDetalleSolicitud(),
  'EsqueletoSeguimiento': const EsqueletoSeguimiento(),
  'EsqueletoPrecioFinal': const EsqueletoPrecioFinal(),
  'EsqueletoTarjetaCalificacion': const EsqueletoTarjetaCalificacion(),
  'EsqueletoTarjetaDron': const EsqueletoTarjetaDron(),
  'EsqueletoTarjetaDocumento': const EsqueletoTarjetaDocumento(),
  'EsqueletoFiltrosCampo': const EsqueletoFiltrosCampo(),
  'EsqueletoColumnaCampo': const EsqueletoColumnaCampo(
    hijos: [EsqueletoTarjetaContrato(), EsqueletoTarjetaContrato()],
  ),
};

Widget _envolver(
  Widget child, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.cliente,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(
    body: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: child,
    ),
  ),
);

void _pantalla(WidgetTester tester, {double escala = 1}) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = escala;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
}

void main() {
  for (final MapEntry(key: nombre, value: esqueleto) in _variantes.entries) {
    group(nombre, () {
      for (final escala in [1.0, 2.0]) {
        testWidgets('se pinta sin desbordar a 360x640 con texto x$escala', (
          tester,
        ) async {
          _pantalla(tester, escala: escala);
          await tester.pumpWidget(_envolver(esqueleto));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);
          expect(find.byType(EsqueletoCampo), findsWidgets);
        });
      }

      testWidgets('anuncia «Cargando» una sola vez, claro y oscuro', (
        tester,
      ) async {
        _pantalla(tester);
        for (final modo in ModoVisualCampo.values) {
          await tester.pumpWidget(_envolver(esqueleto, modo: modo));
          expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
        }
      });

      testWidgets('con reducir movimiento queda estático', (tester) async {
        _pantalla(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pumpWidget(_envolver(esqueleto));
        // Sin animación en curso, `pumpAndSettle` termina enseguida.
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('una raíz anidada no repite el anuncio', (tester) async {
    _pantalla(tester);
    await tester.pumpWidget(
      _envolver(
        const EsqueletoColumnaCampo(
          hijos: [
            EsqueletoTarjetaSolicitudCliente(),
            EsqueletoTarjetaSolicitudCliente(),
            EsqueletoFilaAviso(),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
  });

  testWidgets('las burbujas alternan de lado y respetan el ancho máximo', (
    tester,
  ) async {
    _pantalla(tester);
    await tester.pumpWidget(_envolver(const EsqueletoBurbujasChat()));
    final burbujas = find.byType(EsqueletoCampo);
    expect(burbujas, findsNWidgets(5));
    final centros = [
      for (var i = 0; i < 5; i++) tester.getCenter(burbujas.at(i)).dx,
    ];
    expect(centros[0], lessThan(180));
    expect(centros[1], greaterThan(180));
    expect(centros[2], lessThan(180));
    for (var i = 0; i < 5; i++) {
      expect(
        tester.getSize(burbujas.at(i)).width,
        lessThanOrEqualTo(360 * EsqueletoBurbujasChat.anchoMaximo),
      );
    }
  });

  testWidgets('la tarjeta de solicitud mide la foto del componente real', (
    tester,
  ) async {
    _pantalla(tester);
    await tester.pumpWidget(
      _envolver(const EsqueletoTarjetaSolicitudCliente()),
    );
    final foto = tester.getSize(find.byType(EsqueletoCampo).first);
    expect(foto, const Size.square(TarjetaFotoEstadoCampo.ladoFoto));
  });

  testWidgets('el perfil lleva el avatar redondo sobre la banda', (
    tester,
  ) async {
    _pantalla(tester);
    await tester.pumpWidget(_envolver(const EsqueletoPerfilCuenta()));
    final avatar = tester.getSize(find.byType(EsqueletoCampo).first);
    expect(avatar, const Size.square(EsqueletoPerfilCuenta.ladoAvatar));
  });
}
