// Piezas del catálogo que suma el rediseño de «Mis solicitudes» (cliente) y
// «Servicio» (operador): `BarrasMesCampo`, `ResumenHectareasCampo`,
// `FiltroChipCampo`, `DatoCifraCampo`, `AvanceHectareasCampo`, los
// `detalles` de `TarjetaFotoEstadoCampo`, el tono `atencion` de
// `ChipEstadoMarketplace` y la unidad pegada de `CifraCampo`.

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/chip_estado_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/barras_mes_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/cifra_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/cifras_tarjeta_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/filtro_chip_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/icono_agrocom.dart';
import 'package:agrocom_field/nucleo/ui/componentes/resumen_hectareas_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    Widget hijo, {
    double escala = 1,
    double ancho = 360,
  }) async {
    tester.view.physicalSize = Size(ancho, 800) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(padding: const EdgeInsets.all(20), children: [hijo]),
        ),
      ),
    );
  }

  final meses = [
    for (final (mes, valor) in [
      ('Jun', '0'),
      ('Jul', '0'),
      ('Ago', '0'),
      ('Sep', '0'),
      ('Oct', '240'),
      ('Nov', '280'),
    ])
      BarraMesCampo(etiqueta: mes, valor: Decimal.parse(valor), texto: valor),
  ];

  group('BarrasMesCampo', () {
    testWidgets('escribe el valor solo en los meses con dato', (tester) async {
      await montar(
        tester,
        BarrasMesCampo(meses: meses, etiquetaSemantica: 'Hectáreas por mes'),
      );
      expect(find.text('240'), findsOneWidget);
      expect(find.text('280'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      for (final m in ['Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov']) {
        expect(find.text(m), findsOneWidget);
      }
    });

    testWidgets('es bajo y se anuncia como un solo bloque', (tester) async {
      final manejador = tester.ensureSemantics();
      await montar(
        tester,
        BarrasMesCampo(meses: meses, etiquetaSemantica: 'Hectáreas por mes'),
      );
      expect(tester.getSize(find.byType(BarrasMesCampo)).height, lessThan(80));
      expect(
        tester.getSemantics(find.byType(BarrasMesCampo)),
        matchesSemantics(label: 'Hectáreas por mes'),
      );
      manejador.dispose();
    });

    testWidgets('sobre la cabecera, el mes actual va en ámbar', (tester) async {
      await montar(
        tester,
        BarrasMesCampo(
          meses: meses,
          etiquetaSemantica: 'Hectáreas por mes',
          sobreCabecera: true,
        ),
      );
      final paleta = tester.element(find.byType(BarrasMesCampo)).paleta;
      final colores = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(BarrasMesCampo),
              matching: find.byType(Container),
            ),
          )
          .map((c) => (c.decoration as BoxDecoration?)?.color)
          .toList();
      expect(colores.last, paleta.ambar);
      expect(colores.where((c) => c == paleta.ambar), hasLength(1));
    });

    testWidgets('al 200 % no desborda en un teléfono chico', (tester) async {
      await montar(
        tester,
        BarrasMesCampo(meses: meses, etiquetaSemantica: 'Hectáreas por mes'),
        escala: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ResumenHectareasCampo', () {
    Widget resumen() => ColoredBox(
      color: Colors.black,
      child: ResumenHectareasCampo(
        etiqueta: 'Fumigado con AgroYa',
        cifra: '520',
        detalle: 'en 4 servicios',
        grafico: BarrasMesCampo(
          meses: meses,
          etiquetaSemantica: 'Hectáreas por mes',
          sobreCabecera: true,
        ),
      ),
    );

    testWidgets('pone el gráfico a la derecha de la cifra', (tester) async {
      await montar(tester, resumen());
      expect(find.text('520 ha', findRichText: true), findsOneWidget);
      final cifra = tester.getRect(find.text('520 ha', findRichText: true));
      final grafico = tester.getRect(find.byType(BarrasMesCampo));
      expect(grafico.left, greaterThan(cifra.right));
    });

    testWidgets('con el texto ampliado, el gráfico baja bajo la cifra', (
      tester,
    ) async {
      await montar(tester, resumen(), escala: 2);
      expect(tester.takeException(), isNull);
      final cifra = tester.getRect(find.text('520 ha', findRichText: true));
      final grafico = tester.getRect(find.byType(BarrasMesCampo));
      expect(grafico.top, greaterThan(cifra.bottom));
    });
  });

  group('FiltroChipCampo', () {
    testWidgets('mide 48 de área táctil y anuncia su estado y cifra', (
      tester,
    ) async {
      final manejador = tester.ensureSemantics();
      var tocado = 0;
      await montar(
        tester,
        Wrap(
          children: [
            FiltroChipCampo(
              etiqueta: 'Activas',
              cifra: 2,
              seleccionado: true,
              onTap: () => tocado++,
            ),
          ],
        ),
      );
      final tamano = tester.getSize(find.byType(FiltroChipCampo));
      expect(tamano.height, greaterThanOrEqualTo(48));
      expect(tamano.width, lessThan(200));
      expect(
        tester.getSemantics(find.byType(FiltroChipCampo)),
        matchesSemantics(
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          label: 'Activas, 2',
        ),
      );
      await tester.tap(find.byType(FiltroChipCampo));
      expect(tocado, 1);
      manejador.dispose();
    });

    testWidgets('al 200 % los filtros pasan de línea sin cortar palabras', (
      tester,
    ) async {
      await montar(
        tester,
        Wrap(
          spacing: 8,
          children: [
            for (final e in ['Todas', 'Activas', 'Terminadas'])
              FiltroChipCampo(
                etiqueta: e,
                cifra: 12,
                seleccionado: e == 'Todas',
                onTap: () {},
              ),
          ],
        ),
        escala: 2,
      );
      expect(tester.takeException(), isNull);
      final primero = tester.getRect(find.byType(FiltroChipCampo).first);
      final ultimo = tester.getRect(find.byType(FiltroChipCampo).last);
      expect(ultimo.top, greaterThan(primero.top));
    });

    testWidgets('la cápsula visible es compacta y el toque llega al borde del '
        'área táctil', (tester) async {
      var tocado = 0;
      await montar(
        tester,
        Wrap(
          children: [
            FiltroChipCampo(
              etiqueta: 'Todos',
              seleccionado: false,
              alto: 56,
              onTap: () => tocado++,
            ),
          ],
        ),
      );
      final area = tester.getRect(find.byType(FiltroChipCampo));
      final visible = tester.getRect(
        find.descendant(
          of: find.byType(FiltroChipCampo),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(area.height, greaterThanOrEqualTo(56));
      expect(visible.height, FiltroChipCampo.altoVisible);
      expect(visible.height, lessThanOrEqualTo(36));
      await tester.tapAt(Offset(area.center.dx, area.top + 1));
      await tester.tapAt(Offset(area.center.dx, area.bottom - 1));
      expect(tocado, 2);
    });

    testWidgets('al 200 % la cápsula crece sin cortar el texto', (
      tester,
    ) async {
      await montar(
        tester,
        FiltroChipCampo(
          etiqueta: 'Terminados',
          cifra: 3,
          seleccionado: true,
          onTap: () {},
        ),
        escala: 2,
      );
      expect(tester.takeException(), isNull);
      final visible = tester.getSize(
        find.descendant(
          of: find.byType(FiltroChipCampo),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(visible.height, greaterThan(FiltroChipCampo.altoVisible));
    });

    testWidgets('el operador pasa 56 de alto', (tester) async {
      await montar(
        tester,
        Wrap(
          children: [
            FiltroChipCampo(
              etiqueta: 'Todos',
              seleccionado: false,
              alto: 56,
              onTap: () {},
            ),
          ],
        ),
      );
      expect(
        tester.getSize(find.byType(FiltroChipCampo)).height,
        greaterThanOrEqualTo(56),
      );
    });
  });

  group('Cifras de tarjeta', () {
    testWidgets('el dato destacado es más grande que el normal', (
      tester,
    ) async {
      await montar(
        tester,
        const Row(
          children: [
            DatoCifraCampo(
              etiqueta: 'Tu precio',
              valor: '110',
              unidad: 'Bs/ha',
            ),
            DatoCifraCampo(
              etiqueta: 'Total',
              valor: '13.200',
              unidad: 'Bs',
              destacado: true,
            ),
          ],
        ),
      );
      double tamano(String texto) {
        final rico = tester.widget<RichText>(
          find.text(texto, findRichText: true),
        );
        var mayor = 0.0;
        rico.text.visitChildren((span) {
          final t = span.style?.fontSize ?? 0;
          if (t > mayor) mayor = t;
          return true;
        });
        return mayor;
      }

      expect(tamano('13.200 Bs'), greaterThan(tamano('110 Bs/ha')));
    });

    testWidgets('el avance pega el % y se anuncia completo', (tester) async {
      final manejador = tester.ensureSemantics();
      await montar(
        tester,
        const AvanceHectareasCampo(
          hecho: '52',
          deTotal: 'de 85,5 ha',
          porcentaje: '61',
          fraccion: 0.61,
          etiquetaSemantica: 'Avance: 52 de 85,5 ha, 61 %',
        ),
      );
      expect(find.text('52 de 85,5 ha', findRichText: true), findsOneWidget);
      expect(find.text('61%', findRichText: true), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(AvanceHectareasCampo)),
        matchesSemantics(label: 'Avance: 52 de 85,5 ha, 61 %'),
      );
      manejador.dispose();
    });

    testWidgets('CifraCampo separa la unidad salvo que se pida pegada', (
      tester,
    ) async {
      await montar(
        tester,
        const Column(
          children: [
            CifraCampo(valor: '120', unidad: 'ha'),
            CifraCampo(valor: '61', unidad: '%', unidadPegada: true),
          ],
        ),
      );
      expect(find.text('120 ha', findRichText: true), findsOneWidget);
      expect(find.text('61%', findRichText: true), findsOneWidget);
    });
  });

  group('TarjetaFotoEstadoCampo con detalles', () {
    testWidgets('cada detalle lleva su ícono y entra en la semántica', (
      tester,
    ) async {
      final manejador = tester.ensureSemantics();
      await montar(
        tester,
        TarjetaFotoEstadoCampo(
          foto: ImagenesCampo.cultivoGenerico,
          titulo: 'Soya Norte',
          detalles: const [
            DetalleIconoCampo(
              icono: Icons.place_outlined,
              texto: 'Cuatro Cañadas',
            ),
            DetalleIconoCampo(
              iconoAgrocom: IconoAgrocomId.cultivo,
              texto: 'Soya',
            ),
          ],
          onTap: () {},
        ),
      );
      expect(find.byIcon(Icons.place_outlined), findsOneWidget);
      expect(find.byType(IconoAgrocom), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(TarjetaFotoEstadoCampo)),
        matchesSemantics(
          isButton: true,
          hasTapAction: true,
          label: 'Soya Norte, Cuatro Cañadas, Soya',
        ),
      );
      manejador.dispose();
    });
  });

  group('ChipEstadoMarketplace atención', () {
    testWidgets('va relleno en ámbar con texto grafito', (tester) async {
      await montar(
        tester,
        const ChipEstadoMarketplace(
          etiqueta: '3 ofertas',
          tono: TonoEstado.atencion,
          icono: Icons.local_offer_rounded,
        ),
      );
      final paleta = tester.element(find.text('3 ofertas')).paleta;
      final caja = tester.widget<Container>(
        find.descendant(
          of: find.byType(ChipEstadoMarketplace),
          matching: find.byType(Container),
        ),
      );
      final decoracion = caja.decoration! as BoxDecoration;
      expect(decoracion.color, paleta.ambar);
      expect(decoracion.border, isNull);
      expect(
        tester.widget<Text>(find.text('3 ofertas')).style?.color,
        paleta.sobreAmbar,
      );
    });
  });
}
