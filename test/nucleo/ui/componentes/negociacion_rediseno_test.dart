// Piezas de la negociación compartidas por el operador y el cliente: el
// precio de la contraparte, el indicador de rondas, el historial a ancho
// completo, el total liviano y la moneda en Manrope delante de la cifra.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tipografia_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _cargarFuente(String familia, String ruta) async {
  final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
  await cargador.load();
}

Widget _envolver(
  Widget child, {
  double ancho = 360,
  double escala = 1,
  Flavor flavor = Flavor.operador,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  debugShowCheckedModeBanner: false,
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: flavor,
  ),
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(ancho, 800),
      textScaler: TextScaler.linear(escala),
      disableAnimations: true,
    ),
    child: Scaffold(
      body: ListView(padding: const EdgeInsets.all(16), children: [child]),
    ),
  ),
);

const _rondas = [
  RondaHistorialCampo(
    numero: 1,
    autor: AutorRonda.cliente,
    quien: 'Cliente',
    precioHa: '121',
    total: '4.840',
    detalle: 'Publicado',
  ),
  RondaHistorialCampo(
    numero: 2,
    autor: AutorRonda.operador,
    quien: 'Tú',
    precioHa: '1.105',
    total: '44.200',
    nota: 'Incluye dos pasadas.',
  ),
  RondaHistorialCampo(
    numero: 3,
    autor: AutorRonda.cliente,
    quien: 'Cliente',
    precioHa: '112',
    total: '4.480',
    vigente: true,
  ),
];

void main() {
  setUpAll(() async {
    await _cargarFuente('Manrope', 'assets/fonts/Manrope.ttf');
    await _cargarFuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  });

  group('CifraCampo con prefijo', () {
    testWidgets('la moneda va en Manrope y la cifra en mono, un espacio', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolver(
          const CifraCampo(
            valor: '4.840',
            prefijo: 'Bs',
            estilo: TipografiaCampo.cifraGrande,
          ),
        ),
      );
      final texto = tester.widget<Text>(find.byType(Text)).textSpan!;
      expect(texto.toPlainText(), 'Bs 4.840');
      final partes = (texto as TextSpan).children!.cast<TextSpan>();
      expect(partes.first.style!.fontFamily, 'Manrope');
      expect(partes[1].style!.fontFamily, 'JetBrains Mono');
    });

    testWidgets('«/ha» va pegada a la cifra', (tester) async {
      await tester.pumpWidget(
        _envolver(const CifraCampo(valor: '121', prefijo: 'Bs', unidad: '/ha')),
      );
      expect(find.text('Bs 121/ha'), findsOneWidget);
    });
  });

  group('HistorialRondasCampo', () {
    for (final (ancho, escala) in [(360.0, 1.0), (360.0, 2.0), (412.0, 1.3)]) {
      testWidgets('cabe a ancho completo sin desbordar en $ancho x$escala', (
        tester,
      ) async {
        tester.view
          ..physicalSize = Size(ancho, 800)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _envolver(
            const HistorialRondasCampo(rondas: _rondas),
            ancho: ancho,
            escala: escala,
          ),
        );
        expect(tester.takeException(), isNull);
        final tarjeta = tester.getSize(find.byType(HistorialRondasCampo));
        expect(tarjeta.width, ancho - 32);
        for (final n in [1, 2, 3]) {
          expect(
            tester.getSize(find.byKey(ValueKey('historial-ronda-$n'))).width,
            ancho - 32,
          );
        }
      });
    }

    testWidgets('cada fila dice quién, ronda, precio por hectárea y total', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _envolver(const HistorialRondasCampo(rondas: _rondas)),
      );
      expect(find.text('Ronda 1 · Publicado'), findsOneWidget);
      expect(find.text('Bs 121/ha'), findsOneWidget);
      expect(find.text('Total Bs 4.840'), findsOneWidget);
      expect(find.text('Vigente'), findsOneWidget);
      expect(find.text('Incluye dos pasadas.'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Ronda 3, Cliente: 112 bolivianos por hectárea.*vigente'),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.person_outline_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.flight_rounded), findsOneWidget);
      semantica.dispose();
    });
  });

  group('IndicadorRondasCampo', () {
    testWidgets('con turno, pastilla ámbar y segmento ámbar', (tester) async {
      await tester.pumpWidget(
        _envolver(
          const IndicadorRondasCampo(
            titulo: 'Ronda 2 de 5',
            ronda: 2,
            total: 5,
            etiquetaTurno: 'Tu turno',
            semantica: 'Ronda 2 de 5, es tu turno',
          ),
        ),
      );
      expect(find.text('Ronda 2 de 5'), findsOneWidget);
      expect(find.text('Tu turno'), findsOneWidget);
      final contexto = tester.element(find.byType(IndicadorRondasCampo));
      final pastilla = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('indicador-rondas-turno')),
      );
      expect(
        (pastilla.decoration as BoxDecoration).color,
        contexto.paleta.ambarContenedor,
      );
      final colores = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => (c.decoration as BoxDecoration?)?.color)
          .toList();
      expect(colores.where((c) => c == contexto.paleta.ambar), hasLength(1));
    });

    testWidgets('sin turno no hay pastilla ni ámbar', (tester) async {
      await tester.pumpWidget(
        _envolver(
          const IndicadorRondasCampo(
            titulo: 'Ronda 3 de 5',
            ronda: 3,
            total: 5,
            semantica: 'Ronda 3 de 5',
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('indicador-rondas-turno')),
        findsNothing,
      );
      final contexto = tester.element(find.byType(IndicadorRondasCampo));
      final colores = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => (c.decoration as BoxDecoration?)?.color);
      expect(colores.where((c) => c == contexto.paleta.ambar), isEmpty);
    });
  });

  group('TarjetaPrecioContraparteCampo', () {
    testWidgets('superficie ámbar tenue con la cifra destacada', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolver(
          const TarjetaPrecioContraparteCampo(
            titulo: 'Precio del cliente',
            moneda: 'Bs',
            cifra: '121',
            unidad: '/ha',
            detalle: 'Total Bs 4.840 · 40 ha',
          ),
          escala: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Bs 121/ha'), findsOneWidget);
      expect(find.text('Precio del cliente'), findsOneWidget);
      final contexto = tester.element(
        find.byType(TarjetaPrecioContraparteCampo),
      );
      final caja = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(TarjetaPrecioContraparteCampo),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (caja.decoration as BoxDecoration).color,
        contexto.paleta.ambarContenedor,
      );
    });
  });

  group('TarjetaTotalCampo liviana', () {
    testWidgets('superficie clara, no el verde de cabecera', (tester) async {
      await tester.pumpWidget(
        _envolver(
          const TarjetaTotalCampo(
            liviana: true,
            titulo: 'Total estimado',
            moneda: 'Bs',
            cifra: '4.840',
            detalle: '40 ha × Bs 121',
            nota: 'Vista previa.',
          ),
          flavor: Flavor.cliente,
        ),
      );
      expect(find.text('Bs 4.840'), findsOneWidget);
      expect(find.text('Vista previa.'), findsOneWidget);
      final contexto = tester.element(find.byType(TarjetaTotalCampo));
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(TarjetaTotalCampo),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, contexto.paleta.superficie);
      expect(material.color, isNot(contexto.paleta.cabecera));
    });
  });
}
