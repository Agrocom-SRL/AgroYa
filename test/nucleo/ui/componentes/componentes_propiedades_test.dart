// Piezas de Propiedades y Agregar propiedad (handoff «AgroYa Cliente», 1d y
// 1e) montadas con el tema del flavor `cliente`: cabecera verde,
// fila con foto, campo de selección, campo con sufijo y
// los dos mapas de puntos.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: hijo),
  ),
);

void main() {
  setUp(() => ConfiguracionMapa.teselas = false);
  tearDown(() => ConfiguracionMapa.teselas = true);

  group('CabeceraVerdeCampo', () {
    testWidgets('banda de cabecera con radio 32 abajo, título y detalle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const CabeceraVerdeCampo(
            titulo: 'Mis propiedades',
            dato: '4 · 1.240 ha',
            datoSemantico: '4 propiedades, 1.240 ha en total',
            pie: Text('pie'),
          ),
        ),
      );
      final caja = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Mis propiedades'),
              matching: find.byType(Container),
            )
            .last,
      );
      final deco = caja.decoration! as BoxDecoration;
      expect(deco.color, PaletaCampo.claroCliente.cabecera);
      expect(
        deco.borderRadius,
        const BorderRadius.vertical(bottom: Radius.circular(32)),
      );
      expect(find.text('pie'), findsOneWidget);
      expect(
        find.bySemanticsLabel('4 propiedades, 1.240 ha en total'),
        findsOneWidget,
      );
    });
  });

  group('TarjetaFotoFilaCampo', () {
    testWidgets('foto de 84, nota con ícono y chevron si se toca', (
      tester,
    ) async {
      var tocada = false;
      await tester.pumpWidget(
        _app(
          TarjetaFotoFilaCampo(
            foto: ImagenesCampo.cultivoTrigo,
            titulo: 'Okinawa Norte',
            dato: '380 ha · Trigo',
            nota: 'Muchos obstáculos',
            notaIcono: Icons.warning_amber_rounded,
            notaTono: TonoNotaCampo.aviso,
            onTap: () => tocada = true,
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(Image)),
        const Size.square(TarjetaFotoFilaCampo.ladoFoto),
      );
      final nota = tester.widget<Text>(find.text('Muchos obstáculos'));
      expect(nota.style?.color, PaletaCampo.claroCliente.alerta);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Okinawa Norte, 380 ha · Trigo, Muchos obstáculos',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Okinawa Norte'));
      expect(tocada, isTrue);
    });

    testWidgets('sin onTap no lleva chevron', (tester) async {
      await tester.pumpWidget(
        _app(
          const TarjetaFotoFilaCampo(
            foto: ImagenesCampo.cultivoSoya,
            titulo: 'El Palmar',
          ),
        ),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('seleccionada: fondo del acento, borde, check y semántica', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TarjetaFotoFilaCampo(
            foto: ImagenesCampo.cultivoSoya,
            titulo: 'El Palmar',
            onTap: () {},
            seleccionada: true,
          ),
        ),
      );
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(TarjetaFotoFilaCampo),
              matching: find.byType(Material),
            )
            .first,
      );
      final paleta = PaletaCampo.claroCliente;
      expect(material.color, paleta.acentoContenedor);
      final forma = material.shape! as RoundedRectangleBorder;
      expect(forma.side.color, paleta.acento);
      expect(forma.side.width, 1.5);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('El Palmar')),
        isSemantics(label: 'El Palmar', isButton: true, isSelected: true),
      );
    });
  });

  group('CampoSelectorCampo', () {
    testWidgets('muestra el marcador, abre al tocar y lleva el error', (
      tester,
    ) async {
      var abierto = false;
      await tester.pumpWidget(
        _app(
          CampoSelectorCampo(
            etiqueta: 'Cultivo',
            marcador: 'Elige',
            error: 'Elige un cultivo.',
            onTap: () => abierto = true,
          ),
        ),
      );
      expect(find.text('Elige'), findsOneWidget);
      expect(find.text('Elige un cultivo.'), findsOneWidget);
      expect(
        tester.getSize(find.byType(InkWell)).height,
        greaterThanOrEqualTo(CampoSelectorCampo.altoMinimo),
      );
      await tester.tap(find.text('Elige'));
      expect(abierto, isTrue);
    });

    testWidgets('con valor lo muestra en el texto principal', (tester) async {
      await tester.pumpWidget(
        _app(
          const CampoSelectorCampo(
            etiqueta: 'Cultivo',
            valor: 'Soya',
            onTap: null,
          ),
        ),
      );
      final t = tester.widget<Text>(find.text('Soya'));
      expect(t.style?.color, PaletaCampo.claroCliente.texto);
    });
  });

  group('CampoFormularioMarketplace', () {
    testWidgets('cifra en mono con la unidad siempre visible y marcador', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const CampoFormularioMarketplace(
            etiqueta: 'Hectáreas',
            cifra: true,
            sufijo: 'ha',
            marcador: '0',
          ),
        ),
      );
      final campo = tester.widget<TextField>(find.byType(TextField));
      expect(find.text('ha'), findsOneWidget, reason: 'la unidad se ve vacío');
      expect(campo.decoration?.hintText, '0');
      expect(campo.style?.fontFamily, 'JetBrains Mono');
    });
  });

  group('MapaPuntosCampo', () {
    testWidgets('un pin por punto; tocar uno avisa', (tester) async {
      PuntoMapaCampo? tocado;
      await tester.pumpWidget(
        _app(
          SizedBox(
            height: 300,
            child: MapaPuntosCampo(
              etiqueta: 'Mapa con tus 2 propiedades',
              puntos: const [
                PuntoMapaCampo(
                  id: 'a',
                  punto: GeoPunto(-17.18, -62.55),
                  etiqueta: 'A',
                ),
                PuntoMapaCampo(
                  id: 'b',
                  punto: GeoPunto(-17.20, -62.85),
                  etiqueta: 'B',
                ),
              ],
              alTocar: (p) => tocado = p,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pin-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin-b')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pin-b')));
      expect(tocado?.id, 'b');
    });

    testWidgets('pintado sin puntos, se encuadra cuando llegan', (
      tester,
    ) async {
      Widget mapa(List<PuntoMapaCampo> puntos) => _app(
        SizedBox(
          height: 300,
          child: MapaPuntosCampo(
            key: const ValueKey('mapa'),
            etiqueta: 'Mapa con tus propiedades',
            puntos: puntos,
          ),
        ),
      );
      await tester.pumpWidget(mapa(const []));
      await tester.pumpAndSettle();
      // Un punto lejos del centro por defecto: fuera de la vista inicial.
      await tester.pumpWidget(
        mapa(const [
          PuntoMapaCampo(
            id: 'lejos',
            punto: GeoPunto(-14.8, -64.9),
            etiqueta: 'Lejos',
          ),
        ]),
      );
      await tester.pumpAndSettle();
      final caja = tester.getRect(find.byKey(const ValueKey('mapa')));
      final pin = tester.getRect(find.byKey(const ValueKey('pin-lejos')));
      expect(caja.contains(pin.bottomCenter), isTrue);
      expect(pin.bottomCenter.dx, closeTo(caja.center.dx, 1));
    });
  });

  group('MapaPuntoCentralCampo', () {
    testWidgets('tocar marca el punto, el marcador usa el naranja de marca', (
      tester,
    ) async {
      final marcados = <GeoPunto>[];
      final movidos = <GeoPunto>[];
      GeoPunto? marcado;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              height: 200,
              child: MapaPuntoCentralCampo(
                inicial: const GeoPunto(-17.2, -62.65),
                etiqueta: 'Mapa para ubicar la propiedad',
                alMover: movidos.add,
                marcado: marcado,
                alMarcar: (p) => setState(() {
                  marcados.add(p);
                  marcado = p;
                }),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      const pin = ValueKey('mapa-punto-central-pin');
      expect(find.byKey(pin), findsNothing);
      await tester.tap(find.byType(MapaPuntoCentralCampo));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(marcados, hasLength(1));
      expect(marcados.single.latitud, closeTo(-17.2, 0.05));
      expect(
        tester.widget<Icon>(find.byKey(pin)).color,
        ColoresCampo.naranjaMarca,
      );
      expect(ColoresCampo.naranjaMarca, const Color(0xFFFF6A00));
      // Tocar otro lugar lo mueve.
      await tester.tapAt(
        tester.getTopLeft(find.byType(MapaPuntoCentralCampo)) +
            const Offset(40, 40),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(marcados, hasLength(2));
      expect(marcados.last, isNot(marcados.first));
      expect(find.byKey(pin), findsOneWidget);
    });

    testWidgets('con el lector de pantalla, «Marcar el centro del mapa» marca '
        'el centro tras mover el mapa', (tester) async {
      final semantica = tester.ensureSemantics();
      final marcados = <GeoPunto>[];
      await tester.pumpWidget(
        _app(
          SizedBox(
            height: 200,
            child: MapaPuntoCentralCampo(
              inicial: const GeoPunto(-17.2, -62.65),
              etiqueta: 'Mapa para ubicar la propiedad',
              alMarcar: marcados.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(MapaPuntoCentralCampo),
        const Offset(-80, 40),
      );
      await tester.pumpAndSettle();
      final nodo = tester.getSemantics(
        find.bySemanticsLabel('Mapa para ubicar la propiedad'),
      );
      final acciones = nodo.getSemanticsData().customSemanticsActionIds!;
      final accion = acciones
          .map(CustomSemanticsAction.getAction)
          .firstWhere((a) => a!.label == 'Marcar el centro del mapa')!;
      tester.semantics.performAction(
        find.semantics.byLabel('Mapa para ubicar la propiedad'),
        SemanticsAction.customAction,
        args: CustomSemanticsAction.getIdentifier(accion),
      );
      await tester.pump();
      expect(marcados, hasLength(1));
      expect(marcados.single, isNot(const GeoPunto(-17.2, -62.65)));
      semantica.dispose();
    });

    testWidgets('sin alMarcar es solo una vista: no hay acción de marcar', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          const SizedBox(
            height: 200,
            child: MapaPuntoCentralCampo(
              inicial: GeoPunto(-17.2, -62.65),
              etiqueta: 'Punto elegido',
              marcado: GeoPunto(-17.2, -62.65),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mapa-punto-central-pin')), findsOne);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Punto elegido'))
            .getSemanticsData()
            .customSemanticsActionIds,
        anyOf(isNull, isEmpty),
      );
      semantica.dispose();
    });
  });
}
