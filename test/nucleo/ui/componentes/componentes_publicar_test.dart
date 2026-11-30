// Componentes que agrega el flujo «Publicar solicitud» del cliente
// (handoff «DronAgro Cliente», 1f y 1g): selector −/+ (también el de la
// contraoferta, 1j), tarjeta de total,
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

    testWidgets('paso decimal exacto: 0,3 + 0,1 es 0,4', (tester) async {
      var valor = Decimal.parse('0.3');
      final vistos = <Decimal>[];
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => SelectorCantidadCampo(
              valor: valor,
              paso: Decimal.parse('0.1'),
              etiqueta: 'Precio',
              onCambio: (v) {
                vistos.add(v);
                setState(() => valor = v);
              },
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      await tester.pump();
      // En double sería 0,4000000000000001.
      expect(vistos.single, Decimal.parse('0.4'));
      expect(find.text('0,4'), findsOneWidget);
    });

    testWidgets('sin onCambio queda bloqueado', (tester) async {
      await tester.pumpWidget(
        _app(
          SelectorCantidadCampo(
            valor: Decimal.fromInt(5),
            etiqueta: 'Precio',
            onCambio: null,
          ),
        ),
      );
      for (final k in ['selector-menos', 'selector-mas']) {
        expect(
          tester.getSemantics(find.byKey(ValueKey(k))),
          matchesSemantics(isButton: true, hasEnabledState: true),
        );
      }
    });

    testWidgets('la cifra se anuncia como control ajustable y los botones '
        'con sus etiquetas propias', (tester) async {
      final semantica = tester.ensureSemantics();
      var valor = Decimal.fromInt(82);
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => SelectorCantidadCampo(
              valor: valor,
              etiqueta: 'Precio',
              etiquetaMenos: 'Bajar el precio',
              etiquetaMas: 'Subir el precio',
              formato: (v) => 'Bs $v',
              onCambio: (v) => setState(() => valor = v),
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Precio')),
        matchesSemantics(
          label: 'Precio',
          value: 'Bs 82',
          increasedValue: 'Bs 83',
          decreasedValue: 'Bs 81',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Bajar el precio'), findsOneWidget);
      expect(find.bySemanticsLabel('Subir el precio'), findsOneWidget);
      semantica.dispose();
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

  group('FilaSeleccionableCampo y TarjetaResumenCampo con foto', () {
    testWidgets('la fila lleva la miniatura en lugar del ícono', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          FilaSeleccionableCampo(
            titulo: 'El Palmar',
            detalle: '420 ha · Soya',
            foto: 'assets/imagenes/cultivo_soya.jpg',
            icono: Icons.location_on_rounded,
            onTap: () {},
          ),
        ),
      );
      expect(find.byType(ImagenRedCampo), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsNothing);
      expect(
        tester.getSize(find.byType(ImagenRedCampo)),
        const Size.square(FilaSeleccionableCampo.ladoFoto),
      );
      expect(find.bySemanticsLabel('El Palmar, 420 ha · Soya'), findsOneWidget);
    });

    testWidgets('el resumen con título lleva la foto arriba de las filas', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const TarjetaResumenCampo(
            titulo: 'El Palmar',
            subtitulo: '210 ha · Soya',
            foto: 'assets/imagenes/cultivo_soya.jpg',
            filas: [FilaResumenCampo(etiqueta: 'Cuándo', valor: '12 dic')],
          ),
        ),
      );
      expect(find.byType(ImagenRedCampo), findsOneWidget);
      expect(find.bySemanticsLabel('El Palmar, 210 ha · Soya'), findsOneWidget);
      final foto = tester.getRect(find.byType(ImagenRedCampo));
      final fila = tester.getRect(find.text('Cuándo'));
      expect(fila.top, greaterThan(foto.bottom));
    });
  });

  group('CalendarioBloquesCampo', () {
    // De mañana (martes 24 de noviembre de 2026) a un año.
    final primero = DateTime(2026, 11, 24);
    final ultimo = DateTime(2027, 11, 23);

    Future<List<DateTime>> montar(
      WidgetTester tester, {
      DateTime? seleccionado,
      double escala = 1,
    }) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final elegidos = <DateTime>[];
      await tester.pumpWidget(
        _app(
          escala: escala,
          SingleChildScrollView(
            child: CalendarioBloquesCampo(
              primerDia: primero,
              ultimoDia: ultimo,
              seleccionado: seleccionado,
              alElegir: elegidos.add,
              claveDia: (d) => ValueKey('dia-${d.month}-${d.day}'),
            ),
          ),
        ),
      );
      return elegidos;
    }

    testWidgets('elige año, mes y día para pedir con meses de anticipación', (
      tester,
    ) async {
      final elegidos = await montar(tester);
      // Arranca en el mes del primer día elegible.
      expect(
        tester.getSemantics(find.bySemanticsLabel('noviembre de 2026')),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasSelectedState: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
          label: 'noviembre de 2026',
        ),
      );
      await tester.tap(find.byKey(const ValueKey('calendario-anio-2027')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('calendario-mes-2027-2')));
      await tester.pump();
      expect(find.byKey(const ValueKey('dia-2-28')), findsOneWidget);
      expect(find.byKey(const ValueKey('dia-2-29')), findsNothing);
      await tester.tap(find.bySemanticsLabel('lunes 8 de febrero de 2027'));
      await tester.pump();
      expect(elegidos, [DateTime(2027, 2, 8)]);
    });

    testWidgets('los días y meses fuera del rango están deshabilitados', (
      tester,
    ) async {
      final elegidos = await montar(tester);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('lunes 23 de noviembre de 2026'),
        ),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isInMutuallyExclusiveGroup: true,
          hasSelectedState: true,
          label: 'lunes 23 de noviembre de 2026',
        ),
      );
      await tester.tap(find.bySemanticsLabel('lunes 23 de noviembre de 2026'));
      await tester.pump();
      expect(elegidos, isEmpty, reason: 'un día pasado no se elige');
      expect(
        tester.getSemantics(find.bySemanticsLabel('octubre de 2026')),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isInMutuallyExclusiveGroup: true,
          hasSelectedState: true,
          label: 'octubre de 2026',
        ),
      );
      await tester.tap(find.bySemanticsLabel('martes 24 de noviembre de 2026'));
      await tester.pump();
      expect(elegidos, [DateTime(2026, 11, 24)]);
      // En 2027, diciembre queda fuera del año de anticipación.
      await tester.tap(find.byKey(const ValueKey('calendario-anio-2027')));
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('diciembre de 2027')),
        isSemantics(isEnabled: false, hasEnabledState: true),
      );
    });

    testWidgets('el día elegido se anuncia y se marca con borde, no solo '
        'color', (tester) async {
      await montar(tester, seleccionado: DateTime(2027, 2, 8));
      // Abre en el mes del día elegido.
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('lunes 8 de febrero de 2027'),
        ),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasSelectedState: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
          label: 'lunes 8 de febrero de 2027',
        ),
      );
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const ValueKey('dia-2-8')),
              matching: find.byType(Material),
            )
            .first,
      );
      final forma = material.shape! as RoundedRectangleBorder;
      expect(forma.side.width, 2);
      expect(forma.side.color, PaletaCampo.claroCliente.acento);
    });

    testWidgets('al 200 % los días van de a 4 con su día de la semana', (
      tester,
    ) async {
      await montar(tester, escala: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('mar'), findsWidgets);
      final d1 = tester.getRect(find.byKey(const ValueKey('dia-11-1')));
      final d5 = tester.getRect(find.byKey(const ValueKey('dia-11-5')));
      expect(d5.top, greaterThan(d1.bottom), reason: 'cuatro por fila');
    });

    Future<void> montarPlegable(
      WidgetTester tester, {
      DateTime? inicial,
      double escala = 1,
      bool sinMovimiento = false,
    }) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var elegido = inicial;
      await tester.pumpWidget(
        _app(
          escala: escala,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: sinMovimiento),
              child: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) => CalendarioBloquesCampo(
                    primerDia: primero,
                    ultimoDia: ultimo,
                    seleccionado: elegido,
                    alElegir: (d) => setState(() => elegido = d),
                    claveDia: (d) => ValueKey('dia-${d.month}-${d.day}'),
                    plegableAlElegir: true,
                    etiquetaResumen: 'Fecha deseada',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('plegable: sin día abre el calendario; al elegir se pliega '
        'a la fila resumen y «Cambiar» lo vuelve a abrir', (tester) async {
      final semantica = tester.ensureSemantics();
      await montarPlegable(tester);
      expect(find.byKey(const ValueKey('calendario-cambiar')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('calendario-anio-2027')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('calendario-mes-2027-2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('dia-2-8')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('dia-2-8')), findsNothing);
      expect(find.text('lunes 8 de febrero de 2027'), findsOneWidget);
      expect(find.text('Cambiar'), findsOneWidget);
      final fila = find.byKey(const ValueKey('calendario-cambiar'));
      expect(tester.getSize(fila).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            'Fecha deseada: lunes 8 de febrero de 2027. Cambiar',
          ),
        ),
        matchesSemantics(
          isButton: true,
          isLiveRegion: true,
          hasTapAction: true,
          label: 'Fecha deseada: lunes 8 de febrero de 2027. Cambiar',
        ),
      );

      await tester.tap(fila);
      await tester.pumpAndSettle();
      // Vuelve abierto en el mes del día elegido, que sigue marcado.
      expect(fila, findsNothing);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('lunes 8 de febrero de 2027'),
        ),
        isSemantics(isSelected: true),
      );
      semantica.dispose();
    });

    testWidgets('plegable con día ya elegido arranca plegado y mide menos '
        'que el abierto', (tester) async {
      await montarPlegable(tester, inicial: DateTime(2027, 2, 8));
      final plegado = tester.getSize(find.byType(CalendarioBloquesCampo));
      expect(find.byKey(const ValueKey('calendario-cambiar')), findsOneWidget);
      expect(plegado.height, lessThan(80));
      await tester.tap(find.byKey(const ValueKey('calendario-cambiar')));
      await tester.pumpAndSettle();
      final abierto = tester.getSize(find.byType(CalendarioBloquesCampo));
      expect(abierto.height, greaterThan(plegado.height * 4));
    });

    testWidgets('con «reducir movimiento» el pliegue es inmediato', (
      tester,
    ) async {
      await montarPlegable(tester, sinMovimiento: true);
      await tester.tap(find.byKey(const ValueKey('dia-11-26')));
      // Un solo cuadro: el alto ya es el plegado.
      await tester.pump();
      expect(find.byKey(const ValueKey('calendario-cambiar')), findsOneWidget);
      expect(
        tester.getSize(find.byType(CalendarioBloquesCampo)).height,
        lessThan(80),
      );
    });

    testWidgets('al 200 % la fila resumen no se corta', (tester) async {
      await montarPlegable(tester, inicial: DateTime(2027, 2, 8), escala: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('Cambiar'), findsOneWidget);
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
