// Átomos y moléculas del sistema visual del cliente (handoff «DronAgro
// Cliente») montados con el tema del flavor `cliente`, y lo que cambia (o
// no) con el tema del `piloto`.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/demo/avatar_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo, {Flavor flavor = Flavor.cliente}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: flavor,
  ),
  home: Scaffold(
    body: Center(
      child: Padding(padding: const EdgeInsets.all(16), child: hijo),
    ),
  ),
);

ShapeBorder? _formaDe(WidgetTester tester, Finder boton) =>
    tester.widget<ButtonStyleButton>(boton).style?.shape?.resolve({});

void main() {
  group('BotonPrimarioCampo', () {
    testWidgets('en el cliente: radio 18, ámbar y 56 de alto', (tester) async {
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(
            texto: 'Publicar solicitud',
            icono: Icons.add_rounded,
            anchoCompleto: true,
            onPressed: () {},
          ),
        ),
      );
      final forma =
          _formaDe(tester, find.byType(FilledButton))!
              as RoundedRectangleBorder;
      expect(forma.borderRadius, BorderRadius.circular(18));
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(56),
      );
      // A todo el ancho: 800 de la superficie de prueba menos el margen.
      expect(tester.getSize(find.byType(FilledButton)).width, 800 - 32);
    });

    testWidgets('en el piloto sigue siendo una píldora', (tester) async {
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(texto: 'Guardar', onPressed: () {}),
          flavor: Flavor.piloto,
        ),
      );
      final forma =
          _formaDe(tester, find.byType(FilledButton))!
              as RoundedRectangleBorder;
      expect(forma.borderRadius, BorderRadius.circular(999));
    });

    testWidgets('cargando no acepta toques y lo anuncia', (tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(
            texto: 'Publicar',
            cargando: true,
            onPressed: () => toques++,
          ),
        ),
      );
      await tester.tap(find.byType(FilledButton));
      expect(toques, 0);
      expect(find.bySemanticsLabel('Publicar, en curso'), findsOneWidget);
    });
  });

  testWidgets('BotonSecundarioCampo del cliente: 48, radio 16, borde 1,5 en '
      'el acento', (tester) async {
    await tester.pumpWidget(
      _app(BotonSecundarioCampo(texto: 'Comparar ofertas', onPressed: () {})),
    );
    final estilo = tester
        .widget<OutlinedButton>(find.byType(OutlinedButton))
        .style!;
    final lado = estilo.side!.resolve({})!;
    expect(lado.width, 1.5);
    expect(lado.color, PaletaCampo.claroCliente.acento);
    // Texto green-700: ninguna acción secundaria del cliente va en grafito.
    final texto = estilo.foregroundColor!.resolve({});
    expect(texto, PaletaCampo.claroCliente.acentoTexto);
    expect(texto, isNot(PaletaCampo.claroCliente.grafito));
    expect(texto, isNot(PaletaCampo.claroCliente.texto));
    expect(
      (estilo.shape!.resolve({})! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(16),
    );
    expect(
      tester.getSize(find.byType(OutlinedButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  group('ContadorCampo', () {
    testWidgets('con 0 no se dibuja y desde 100 muestra 99+', (tester) async {
      await tester.pumpWidget(_app(const ContadorCampo(valor: 0)));
      expect(find.byType(Text), findsNothing);
      await tester.pumpWidget(_app(const ContadorCampo(valor: 120)));
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('el tono aviso es ámbar con cifra grafito', (tester) async {
      await tester.pumpWidget(
        _app(const ContadorCampo(valor: 3, tono: TonoContador.aviso)),
      );
      final caja = tester.widget<Container>(find.byType(Container).last);
      expect(
        (caja.decoration! as BoxDecoration).color,
        PaletaCampo.claroCliente.ambar,
      );
    });
  });

  group('opciones seleccionables', () {
    testWidgets('la seleccionada lleva check, no solo color', (tester) async {
      await tester.pumpWidget(
        _app(
          OpcionSeleccionableCampo(
            etiqueta: 'Herbicida',
            seleccionada: true,
            onTap: () {},
          ),
        ),
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(OpcionSeleccionableCampo)),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets('lo visible es compacto y el área táctil llega a 48 en el '
        'cliente y a 56 en el piloto', (tester) async {
      for (final (flavor, tactil) in [
        (Flavor.cliente, ObjetivoTactilCampo.minimo),
        (Flavor.piloto, ObjetivoTactilCampo.guantes),
      ]) {
        var toques = 0;
        await tester.pumpWidget(
          _app(
            OpcionSeleccionableCampo(
              etiqueta: 'Herbicida',
              seleccionada: false,
              onTap: () => toques++,
            ),
            flavor: flavor,
          ),
        );
        // El tema anima el cambio de flavor: se espera a que termine.
        await tester.pumpAndSettle();
        final total = tester.getRect(find.byType(OpcionSeleccionableCampo));
        final visible = tester.getRect(
          find.descendant(
            of: find.byType(OpcionSeleccionableCampo),
            matching: find.byType(Material),
          ),
        );
        expect(total.height, greaterThanOrEqualTo(tactil), reason: flavor.name);
        expect(visible.height, lessThan(total.height), reason: flavor.name);
        expect(
          visible.height,
          tactil - OpcionSeleccionableCampo.margenTactil * 2,
          reason: flavor.name,
        );
        // Tocar el margen transparente, fuera de lo visible, también elige.
        await tester.tapAt(Offset(total.center.dx, total.top + 1));
        expect(toques, 1, reason: flavor.name);
      }
    });

    testWidgets('la elegida lleva la marca ámbar con el ícono en sobreAmbar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          OpcionSeleccionableCampo(
            etiqueta: 'Líquido',
            icono: Icons.water_drop_outlined,
            seleccionada: true,
            onTap: () {},
          ),
        ),
      );
      const paleta = PaletaCampo.claroCliente;
      final disco = tester.widget<Container>(
        find.descendant(
          of: find.byType(MarcaElegidaCampo),
          matching: find.byType(Container),
        ),
      );
      expect((disco.decoration! as BoxDecoration).color, paleta.ambar);
      final icono = tester.widget<Icon>(find.byIcon(Icons.water_drop_outlined));
      expect(icono.color, paleta.sobreAmbar);
    });

    testWidgets('segmentado elige una sola', (tester) async {
      String? elegido = 'liquido';
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _app(
            GrupoOpcionesCampo<String>.segmentado(
              opciones: const [
                OpcionCampo('liquido', 'Líquido'),
                OpcionCampo('solido', 'Sólido'),
              ],
              seleccionado: elegido,
              onSeleccionar: (v) => setState(() => elegido = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Sólido'));
      await tester.pump();
      expect(elegido, 'solido');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('segmentado angosto apila el ícono sobre la etiqueta', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          GrupoOpcionesCampo<String>.segmentado(
            opciones: const [
              OpcionCampo('l', 'Ninguno', icono: Icons.check_circle_rounded),
              OpcionCampo('a', 'Algunos', icono: Icons.warning_amber_rounded),
              OpcionCampo('m', 'Muchos', icono: Icons.warning_rounded),
            ],
            seleccionado: 'l',
            onSeleccionar: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final icono = tester.getCenter(find.byIcon(Icons.warning_rounded));
      final texto = tester.getCenter(find.text('Muchos'));
      expect(icono.dy, lessThan(texto.dy));
    });

    testWidgets('chips alterna la selección múltiple', (tester) async {
      var elegidos = <String>{'h'};
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _app(
            GrupoOpcionesCampo<String>.chips(
              opciones: const [
                OpcionCampo('h', 'Herbicida'),
                OpcionCampo('f', 'Fungicida'),
              ],
              seleccionados: elegidos,
              onCambiar: (v) => setState(() => elegidos = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Fungicida'));
      await tester.pump();
      expect(elegidos, {'h', 'f'});
      await tester.tap(find.text('Herbicida'));
      await tester.pump();
      expect(elegidos, {'f'});
    });
  });

  testWidgets(
    'IndicadorPasosCampo marca los hechos con un check y anuncia el paso',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const IndicadorPasosCampo(
            pasos: ['Propiedad', 'Aplicación', 'Cuándo', 'Precio'],
            actual: 1,
          ),
        ),
      );
      // El check es un ícono (Manrope no trae el glifo «✓»): solo el paso
      // hecho lo lleva.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.textContaining('Propiedad'), findsOneWidget);
      expect(find.textContaining('Aplicación'), findsOneWidget);
      expect(find.bySemanticsLabel('Paso 2 de 4: Aplicación'), findsOneWidget);
    },
  );

  testWidgets('AccesoRapidoCampo suma el contador a su etiqueta y navega', (
    tester,
  ) async {
    var toques = 0;
    await tester.pumpWidget(
      _app(
        AccesoRapidoCampo(
          icono: Icons.list_alt_outlined,
          etiqueta: 'Mis solicitudes',
          contador: 2,
          onTap: () => toques++,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Mis solicitudes, 2'), findsOneWidget);
    expect(find.byType(ContadorCampo), findsOneWidget);
    await tester.tap(find.byType(AccesoRapidoCampo));
    expect(toques, 1);
    expect(
      tester.getSize(find.byType(AccesoRapidoCampo)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('AccesoRapidoCampo pasa el tono del contador: verde por '
      'omisión, ámbar si lo que espera pide respuesta', (tester) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            AccesoRapidoCampo(
              icono: Icons.list_alt_outlined,
              etiqueta: 'Mis solicitudes',
              contador: 2,
              onTap: () {},
            ),
            AccesoRapidoCampo(
              icono: Icons.star_outline_rounded,
              etiqueta: 'Mis calificaciones',
              contador: 1,
              tonoContador: TonoContador.aviso,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    final tonos = tester
        .widgetList<ContadorCampo>(find.byType(ContadorCampo))
        .map((c) => c.tono);
    expect(tonos, [TonoContador.marca, TonoContador.aviso]);
  });

  testWidgets('BotonIconoContadorCampo mide 48 y anuncia las no leídas', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        BotonIconoContadorCampo(
          icono: Icons.notifications_none_rounded,
          etiqueta: 'Notificaciones',
          contador: 3,
          onPressed: () {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(BotonIconoContadorCampo)).height, 48);
    expect(find.bySemanticsLabel('Notificaciones, 3'), findsOneWidget);
  });

  group('TarjetaFotoProgresoCampo', () {
    testWidgets('con progreso dibuja la barra y la acción responde', (
      tester,
    ) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          SingleChildScrollView(
            child: TarjetaFotoProgresoCampo(
              foto: ImagenesCampo.dronMontana,
              pastilla: const ChipEstadoMarketplace(
                etiqueta: 'En ejecución',
                tono: TonoEstado.sobreFoto,
                icono: Icons.flight_rounded,
              ),
              titulo: 'Soya · El Palmar',
              cifra: '62 %',
              progreso: 0.62,
              detalle: '130 de 210 ha',
              accion: 'Ver seguimiento',
              onAccion: () => toques++,
            ),
          ),
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('62 %'), findsOneWidget);
      expect(
        tester.getSize(find.byType(TarjetaFotoProgresoCampo)).height,
        greaterThanOrEqualTo(TarjetaFotoProgresoCampo.altoPredeterminado),
      );
      await tester.tap(find.text('Ver seguimiento'));
      expect(toques, 1);
    });

    testWidgets('sin progreso no hay barra', (tester) async {
      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(
            child: TarjetaFotoProgresoCampo(
              foto: ImagenesCampo.dronMontana,
              titulo: 'No tienes solicitudes en curso',
              descripcion: 'Publica tu primera solicitud.',
            ),
          ),
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Publica tu primera solicitud.'), findsOneWidget);
    });
  });

  testWidgets('TarjetaMiniaturaFotoCampo se anuncia con su dato', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 110,
          child: TarjetaMiniaturaFotoCampo(
            foto: ImagenesCampo.cultivoSoya,
            titulo: 'Soya',
            dato: '640 ha',
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Soya, 640 ha'), findsOneWidget);
  });

  group('PresionableCampo', () {
    Widget presionable(VoidCallback? onTap) => PresionableCampo(
      key: const Key('presionable'),
      onTap: onTap,
      child: const SizedBox(width: 120, height: 80),
    );

    double escala(WidgetTester tester) => tester
        .widget<AnimatedScale>(
          find.descendant(
            of: find.byKey(const Key('presionable')),
            matching: find.byType(AnimatedScale),
          ),
        )
        .scale;

    testWidgets('se encoge a 0,97 mientras se presiona y vuelve al soltar', (
      tester,
    ) async {
      var toques = 0;
      await tester.pumpWidget(_app(presionable(() => toques++)));
      expect(escala(tester), 1);
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('presionable'))),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(escala(tester), MovimientoCampo.escalaPresionado);
      await gesto.up();
      await tester.pumpAndSettle();
      expect(escala(tester), 1);
      expect(toques, 1);
    });

    testWidgets('con «reducir movimiento» no escala, pero responde', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      var toques = 0;
      await tester.pumpWidget(_app(presionable(() => toques++)));
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('presionable'))),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(escala(tester), 1);
      await gesto.up();
      await tester.pumpAndSettle();
      expect(toques, 1);
    });

    testWidgets('sin onTap no reacciona', (tester) async {
      await tester.pumpWidget(_app(presionable(null)));
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('presionable'))),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(escala(tester), 1);
      await gesto.up();
    });
  });

  testWidgets('BarraInferiorCampo del cliente: píldora verde profunda', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        BarraInferiorCampo(
          destinos: const [
            DestinoCampo(
              icono: Icons.home_outlined,
              iconoActivo: Icons.home_rounded,
              etiqueta: 'Inicio',
            ),
            DestinoCampo(
              icono: Icons.person_outline_rounded,
              iconoActivo: Icons.person_rounded,
              etiqueta: 'Perfil',
            ),
          ],
          indice: 0,
          onSeleccionar: (_) {},
        ),
      ),
    );
    final icono = tester.widget<Icon>(find.byIcon(Icons.home_rounded));
    expect(icono.color, PaletaCampo.claroCliente.sobreNavegacionActiva);
    final pildora = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.byIcon(Icons.home_rounded),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(
      (pildora.decoration! as BoxDecoration).color,
      PaletaCampo.claroCliente.navegacionActiva,
    );
  });

  testWidgets('CampoFormularioMarketplace marca «(opcional)»', (tester) async {
    await tester.pumpWidget(
      _app(
        const CampoFormularioMarketplace(
          etiqueta: 'Cómo se llega',
          opcional: true,
        ),
      ),
    );
    expect(find.text('Cómo se llega (opcional)', findRichText: true), findsOne);
  });

  test('ImagenesCampo.deCultivo elige la foto por cultivo', () {
    expect(ImagenesCampo.deCultivo('Soya'), ImagenesCampo.cultivoSoya);
    expect(ImagenesCampo.deCultivo('soja'), ImagenesCampo.cultivoSoya);
    expect(ImagenesCampo.deCultivo('Maíz'), ImagenesCampo.cultivoMaiz);
    expect(ImagenesCampo.deCultivo('Trigo'), ImagenesCampo.cultivoTrigo);
    expect(ImagenesCampo.deCultivo('Girasol'), ImagenesCampo.cultivoGenerico);
  });

  test('avatarDemo usa un identificador inventado y un respaldo ilustrado', () {
    final url = Uri.parse(avatarDemo('Hugo Antelo Suárez'));
    expect(url.host, 'unavatar.io');
    expect(url.path, '/tiktok/hugo.demo');
    final respaldo = Uri.parse(url.queryParameters['fallback']!);
    expect(respaldo.host, 'api.dicebear.com');
    expect(respaldo.path, '/9.x/notionists/png');
    expect(respaldo.queryParameters['seed'], 'Hugo');
    expect(Uri.parse(avatarDemo('Ángel')).path, '/tiktok/angel.demo');
  });
}
