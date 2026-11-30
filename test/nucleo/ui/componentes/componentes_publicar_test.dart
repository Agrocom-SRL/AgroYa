// Componentes que agrega el flujo «Publicar solicitud» del cliente
// (handoff «DronAgro Cliente», 1f y 1g): selector −/+, tarjeta de total,
// tarjeta de resumen, fila seleccionable y el ícono final del botón
// principal.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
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
  builder: (context, h) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala)),
    child: h!,
  ),
  home: Scaffold(
    body: Center(
      child: Padding(padding: const EdgeInsets.all(16), child: hijo),
    ),
  ),
);

void main() {
  group('SelectorCantidadCampo', () {
    testWidgets('suma y resta de a un paso sin salir del rango', (
      tester,
    ) async {
      var valor = Decimal.fromInt(9);
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => SelectorCantidadCampo(
              valor: valor,
              etiqueta: 'Número de aplicaciones',
              minimo: Decimal.one,
              maximo: Decimal.fromInt(10),
              onCambio: (v) => setState(() => valor = v),
            ),
          ),
        ),
      );
      expect(find.text('9'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      await tester.pump();
      expect(valor, Decimal.fromInt(10));
      // En el tope, «+» ya no hace nada.
      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      await tester.pump();
      expect(valor, Decimal.fromInt(10));
      expect(
        find.bySemanticsLabel('Número de aplicaciones: sumar'),
        findsOneWidget,
      );
    });

    testWidgets('en el mínimo «−» queda deshabilitado', (tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          SelectorCantidadCampo(
            valor: Decimal.one,
            etiqueta: 'Aplicaciones',
            minimo: Decimal.one,
            onCambio: (_) => toques++,
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('selector-menos')));
      await tester.pump();
      expect(toques, 0);
    });

    testWidgets('editable: los botones reescriben el campo en decimal exacto', (
      tester,
    ) async {
      Decimal? valor = Decimal.parse('118.4');
      final escritos = <String>[];
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => SelectorCantidadCampo(
              valor: valor,
              etiqueta: 'Precio por hectárea',
              prefijo: 'Bs',
              unidad: 'por hectárea',
              lado: 52,
              expandido: true,
              editable: true,
              textoInicial: '118,4',
              claveCampo: const ValueKey('campo'),
              onTexto: escritos.add,
              onCambio: (v) => setState(() => valor = v),
            ),
          ),
        ),
      );
      expect(find.text('Bs '), findsOneWidget);
      expect(find.text('por hectárea'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('selector-mas'))),
        const Size(52, 52),
      );

      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      await tester.pump();
      expect(valor, Decimal.parse('119.4'));
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('campo')))
            .controller!
            .text,
        '119,4',
      );

      await tester.enterText(find.byKey(const ValueKey('campo')), '95');
      expect(escritos, ['95']);
    });

    testWidgets('sin valor, «+» arranca en el mínimo', (tester) async {
      Decimal? recibido;
      await tester.pumpWidget(
        _app(
          SelectorCantidadCampo(
            valor: null,
            etiqueta: 'Precio',
            minimo: Decimal.fromInt(5),
            onCambio: (v) => recibido = v,
          ),
        ),
      );
      expect(find.text('—'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      expect(recibido, Decimal.fromInt(5));
    });

    testWidgets('con el texto al 200 % la cifra va sobre los botones', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          escala: 2,
          SelectorCantidadCampo(
            valor: Decimal.parse('118.4'),
            etiqueta: 'Precio',
            prefijo: 'Bs',
            expandido: true,
            estiloValor: const TextStyle(fontSize: 36),
            onCambio: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final cifra = tester.getRect(find.text('Bs 118,4'));
      final menos = tester.getRect(
        find.byKey(const ValueKey('selector-menos')),
      );
      expect(cifra.bottom, lessThanOrEqualTo(menos.top));
    });
  });

  group('TarjetaTotalCampo', () {
    testWidgets('sobre el verde de la cabecera, con detalle y nota', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const TarjetaTotalCampo(
            titulo: 'Total estimado',
            cifra: 'Bs 16.800',
            detalle: '210 ha × Bs 80',
            nota: 'El pago se hace fuera de la app.',
            claveCifra: ValueKey('cifra'),
          ),
        ),
      );
      final caja = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Total estimado'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (caja.decoration! as BoxDecoration).color,
        PaletaCampo.claroCliente.cabecera,
      );
      expect(find.byKey(const ValueKey('cifra')), findsOneWidget);
      expect(find.text('210 ha × Bs 80'), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);
    });
  });

  group('TarjetaResumenCampo', () {
    testWidgets('cada fila se lee como «etiqueta: valor»', (tester) async {
      await tester.pumpWidget(
        _app(
          const TarjetaResumenCampo(
            filas: [
              FilaResumenCampo(etiqueta: 'Propiedad', valor: 'El Palmar'),
              FilaResumenCampo(etiqueta: 'Cuándo', valor: '12 dic'),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Propiedad: El Palmar'), findsOneWidget);
      expect(find.bySemanticsLabel('Cuándo: 12 dic'), findsOneWidget);
    });

    testWidgets('con el texto al 200 % el valor baja de línea', (tester) async {
      await tester.pumpWidget(
        _app(
          escala: 2,
          const FilaResumenCampo(etiqueta: 'Propiedad', valor: 'El Palmar'),
        ),
      );
      final etiqueta = tester.getRect(find.text('Propiedad'));
      final valor = tester.getRect(find.text('El Palmar'));
      expect(valor.top, greaterThanOrEqualTo(etiqueta.bottom));
    });
  });

  group('FilaSeleccionableCampo', () {
    testWidgets('elegida: fondo tenue, borde de acento y check', (
      tester,
    ) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          FilaSeleccionableCampo(
            titulo: 'El Palmar',
            detalle: '420 ha · Soya',
            icono: Icons.location_on_rounded,
            seleccionada: true,
            onTap: () => toques++,
          ),
        ),
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('El Palmar'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, PaletaCampo.claroCliente.acentoContenedor);
      await tester.tap(find.text('El Palmar'));
      expect(toques, 1);
      expect(
        tester.getSemantics(find.byType(FilaSeleccionableCampo)),
        matchesSemantics(
          label: 'El Palmar, 420 ha · Soya',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('sin onTap es informativa y sin check', (tester) async {
      await tester.pumpWidget(
        _app(
          const FilaSeleccionableCampo(
            titulo: 'El Palmar',
            detalle: '420 ha · Soya',
            detalleAlLado: true,
          ),
        ),
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      final titulo = tester.getRect(find.text('El Palmar'));
      final detalle = tester.getRect(find.text('420 ha · Soya'));
      expect(detalle.left, greaterThan(titulo.left));
      expect((detalle.center.dy - titulo.center.dy).abs(), lessThan(4));
    });
  });

  testWidgets('IndicadorPasosCampo con soloBarras no dibuja etiquetas', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const IndicadorPasosCampo(
          pasos: ['Propiedad', 'Aplicación', 'Cuándo', 'Precio'],
          actual: 1,
          soloBarras: true,
        ),
      ),
    );
    expect(find.text('Aplicación'), findsNothing);
    expect(find.bySemanticsLabel('Paso 2 de 4: Aplicación'), findsOneWidget);
  });

  testWidgets('BotonPrimarioCampo pone iconoDespues a la derecha', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        BotonPrimarioCampo(
          texto: 'Continuar',
          iconoDespues: Icons.arrow_forward_rounded,
          onPressed: () {},
        ),
      ),
    );
    final texto = tester.getRect(find.text('Continuar'));
    final icono = tester.getRect(find.byIcon(Icons.arrow_forward_rounded));
    expect(icono.left, greaterThan(texto.right));
  });
}
