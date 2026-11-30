// Piezas del comparador de ofertas del cliente (handoff «DronAgro Cliente»,
// 1i y 1j): el selector −/+ de una cantidad exacta, la tarjeta de oferta
// plegable, la cabecera verde de página y la pastilla de marca.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo, {double escala = 1}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(escala)),
    child: Scaffold(
      body: SingleChildScrollView(
        child: Padding(padding: const EdgeInsets.all(16), child: hijo),
      ),
    ),
  ),
);

Decimal _d(String v) => Decimal.parse(v);

/// Un selector con su valor en un `StatefulBuilder`, como lo usa una hoja.
Widget _selector({
  required Decimal inicial,
  Decimal? paso,
  Decimal? minimo,
  Decimal? maximo,
  void Function(Decimal)? alCambiar,
  bool bloqueado = false,
}) {
  var valor = inicial;
  return StatefulBuilder(
    builder: (context, setState) => SelectorCantidadCampo(
      valor: valor,
      paso: paso,
      minimo: minimo,
      maximo: maximo,
      etiqueta: 'Precio',
      etiquetaMenos: 'Bajar',
      etiquetaMas: 'Subir',
      leyenda: 'por ha',
      formato: (v) => 'Bs $v',
      onChanged: bloqueado
          ? null
          : (v) {
              alCambiar?.call(v);
              setState(() => valor = v);
            },
    ),
  );
}

void main() {
  group('SelectorCantidadCampo', () {
    testWidgets('sube y baja de a paso con Decimal exacto', (tester) async {
      final vistos = <Decimal>[];
      await tester.pumpWidget(
        _app(
          _selector(inicial: _d('0.3'), paso: _d('0.1'), alCambiar: vistos.add),
        ),
      );
      expect(find.text('Bs 0.3'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-mas')));
      await tester.pump();
      // 0,3 + 0,1 es 0,4 exacto (en double sería 0,4000000000000001).
      expect(vistos.single, _d('0.4'));
      expect(find.text('Bs 0.4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-menos')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-menos')));
      await tester.pump();
      expect(find.text('Bs 0.2'), findsOneWidget);
      expect(find.text('por ha'), findsOneWidget);
    });

    testWidgets('no pasa del mínimo ni del máximo', (tester) async {
      await tester.pumpWidget(
        _app(_selector(inicial: _d('2'), minimo: _d('1'), maximo: _d('3'))),
      );
      IconButton boton(String clave) =>
          tester.widget<IconButton>(find.byKey(ValueKey(clave)));
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-menos')));
      await tester.pump();
      expect(find.text('Bs 1'), findsOneWidget);
      expect(boton('selector-cantidad-menos').onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-mas')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('selector-cantidad-mas')));
      await tester.pump();
      expect(find.text('Bs 3'), findsOneWidget);
      expect(boton('selector-cantidad-mas').onPressed, isNull);
    });

    testWidgets('sin onChanged queda bloqueado', (tester) async {
      await tester.pumpWidget(
        _app(_selector(inicial: _d('5'), bloqueado: true)),
      );
      for (final k in ['selector-cantidad-menos', 'selector-cantidad-mas']) {
        expect(
          tester.widget<IconButton>(find.byKey(ValueKey(k))).onPressed,
          isNull,
        );
      }
    });

    testWidgets('botones de 52 y se anuncia como control ajustable', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(_selector(inicial: _d('82'))));
      expect(
        tester.getSize(find.byKey(const ValueKey('selector-cantidad-mas'))),
        const Size.square(SelectorCantidadCampo.ladoBoton),
      );
      expect(
        tester.getSemantics(find.byType(SelectorCantidadCampo)),
        matchesSemantics(
          label: 'Precio',
          value: 'Bs 82',
          increasedValue: 'Bs 83',
          decreasedValue: 'Bs 81',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      semantica.dispose();
    });

    testWidgets('al 200 % la cifra se achica en vez de desbordar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_selector(inicial: _d('12345')), escala: 2));
      expect(tester.takeException(), isNull);
      expect(find.text('Bs 12345'), findsOneWidget);
    });
  });

  group('TarjetaOfertaCampo', () {
    Widget tarjeta({bool expandida = false, VoidCallback? alExpandir}) =>
        TarjetaOfertaCampo(
          letra: 'A',
          titulo: 'Piloto A',
          calificacion: '4,9',
          cantidadCalificaciones: '(32)',
          dron: 'Agras T40',
          precio: 'Bs 85',
          unidadPrecio: '/ha',
          etiquetaTotal: 'Total',
          total: 'Bs 17.850',
          pastillas: const [
            ChipEstadoMarketplace(
              etiqueta: 'Propio de Agrocom',
              icono: Icons.verified_rounded,
              tono: TonoEstado.marca,
            ),
          ],
          expandida: expandida,
          alExpandir: alExpandir,
          textoVerOferta: 'Ver oferta',
          claveVerOferta: const ValueKey('ver'),
          contenido: const Text('acciones'),
          etiquetaSemantica: 'Piloto A, resumen',
        );

    testWidgets('plegada muestra «Ver oferta» y se despliega al tocar', (
      tester,
    ) async {
      var veces = 0;
      await tester.pumpWidget(_app(tarjeta(alExpandir: () => veces++)));
      expect(find.text('Piloto A'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(
        find.textContaining('Agras T40', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('acciones'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('ver')));
      // Tocar la tarjeta también la despliega.
      await tester.tap(find.text('Piloto A'));
      expect(veces, 2);
    });

    testWidgets('desplegada muestra el contenido y no «Ver oferta»', (
      tester,
    ) async {
      await tester.pumpWidget(_app(tarjeta(expandida: true)));
      await tester.pumpAndSettle();
      expect(find.text('acciones'), findsOneWidget);
      expect(find.byKey(const ValueKey('ver')), findsNothing);
    });

    testWidgets('nunca dibuja una foto: el piloto es una letra', (
      tester,
    ) async {
      await tester.pumpWidget(_app(tarjeta(expandida: true)));
      expect(find.byType(Image), findsNothing);
      expect(find.byType(AvatarFoto), findsNothing);
    });

    testWidgets('el resumen lo lee el lector de pantalla de una vez', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(tarjeta()));
      expect(find.bySemanticsLabel('Piloto A, resumen'), findsOneWidget);
      semantica.dispose();
    });

    testWidgets('al 200 % en un teléfono chico no desborda', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(tarjeta(), escala: 2));
      expect(tester.takeException(), isNull);
    });
  });

  group('CabeceraPaginaVerdeCampo', () {
    testWidgets('fondo de cabecera, título y dato a la derecha', (
      tester,
    ) async {
      var volvio = false;
      await tester.pumpWidget(
        _app(
          CabeceraPaginaVerdeCampo(
            titulo: 'Ofertas',
            subtitulo: 'Soya · El Palmar · 210 ha',
            etiquetaDato: 'Tu precio',
            valorDato: 'Bs 80/ha',
            alVolver: () => volvio = true,
          ),
        ),
      );
      final caja = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CabeceraPaginaVerdeCampo),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (caja.decoration! as BoxDecoration).color,
        PaletaCampo.claroCliente.cabecera,
      );
      expect(find.text('Tu precio'), findsOneWidget);
      // El dato va a la derecha del título.
      expect(
        tester.getTopLeft(find.text('Bs 80/ha')).dx,
        greaterThan(tester.getTopLeft(find.text('Ofertas')).dx),
      );
      await tester.tap(find.byKey(const ValueKey('cabecera-volver')));
      expect(volvio, isTrue);
    });

    testWidgets('sin alVolver no hay flecha', (tester) async {
      await tester.pumpWidget(
        _app(const CabeceraPaginaVerdeCampo(titulo: 'Ofertas')),
      );
      expect(find.byKey(const ValueKey('cabecera-volver')), findsNothing);
    });

    testWidgets('con el texto grande el dato baja bajo el título', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          CabeceraPaginaVerdeCampo(
            titulo: 'Ofertas',
            subtitulo: 'Soya · El Palmar · 210 ha',
            etiquetaDato: 'Tu precio',
            valorDato: 'Bs 110/ha',
            alVolver: () {},
          ),
          escala: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Bs 110/ha')).dy,
        greaterThan(tester.getTopLeft(find.text('Ofertas')).dy),
      );
    });
  });

  testWidgets('la pastilla de marca va rellena en el verde de identidad', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const ChipEstadoMarketplace(
          etiqueta: 'Propio de Agrocom',
          icono: Icons.verified_rounded,
          tono: TonoEstado.marca,
        ),
      ),
    );
    final caja = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ChipEstadoMarketplace),
            matching: find.byType(Container),
          )
          .first,
    );
    final deco = caja.decoration! as BoxDecoration;
    expect(deco.color, PaletaCampo.claroCliente.cabecera);
    expect(deco.border, isNull);
    expect(
      tester.widget<Text>(find.text('Propio de Agrocom')).style?.color,
      PaletaCampo.claroCliente.sobreCabecera,
    );
  });
}
