// Piezas del mercado del piloto (ADR 0029 y el inicio con el mapa a
// sangre): lo que se sumó al catálogo compartido sin cambiar al cliente
// (parámetros opcionales), los pines y los componentes nuevos, montados con
// el tema del flavor `piloto`.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/domain/negociacion.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/aviso_solicitudes_ocultas_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/pastilla_cola_oferta.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget hijo, {
  Flavor flavor = Flavor.piloto,
  ModoVisualCampo modo = ModoVisualCampo.claro,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(
    body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: hijo),
  ),
);

PaletaCampo _paleta(WidgetTester tester, Finder f) => tester.element(f).paleta;

void main() {
  group('BotonSecundarioCampo(enAcento)', () {
    testWidgets('en el piloto, por omisión el texto va en el tono principal', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(BotonSecundarioCampo(texto: 'Neutro', onPressed: () {})),
      );
      final estilo = tester
          .widget<OutlinedButton>(find.byType(OutlinedButton))
          .style!;
      final paleta = _paleta(tester, find.byType(OutlinedButton));
      expect(estilo.foregroundColor!.resolve({}), paleta.texto);
    });

    testWidgets('con enAcento va en verde, con borde de 1,5', (tester) async {
      await tester.pumpWidget(
        _app(
          BotonSecundarioCampo(
            texto: 'Aceptar',
            enAcento: true,
            onPressed: () {},
          ),
        ),
      );
      final estilo = tester
          .widget<OutlinedButton>(find.byType(OutlinedButton))
          .style!;
      final paleta = _paleta(tester, find.byType(OutlinedButton));
      expect(estilo.foregroundColor!.resolve({}), paleta.acentoTexto);
      final borde = estilo.side!.resolve({})!;
      expect(borde.color, paleta.acento);
      expect(borde.width, 1.5);
      expect(
        tester.getSize(find.byType(OutlinedButton)).height,
        greaterThanOrEqualTo(56),
      );
    });
  });

  group('CabeceraVerdeCampo', () {
    testWidgets('pone las acciones a la derecha del título', (tester) async {
      await tester.pumpWidget(
        _app(
          CabeceraVerdeCampo(
            titulo: 'Buenos días',
            bajoBarraEstado: false,
            acciones: [
              IconButton(
                key: const ValueKey('accion'),
                onPressed: () {},
                icon: const Icon(Icons.notifications_none_rounded),
              ),
            ],
          ),
        ),
      );
      final titulo = tester.getRect(find.text('Buenos días'));
      final accion = tester.getRect(find.byKey(const ValueKey('accion')));
      expect(accion.left, greaterThan(titulo.right));
    });

    testWidgets('la flecha de volver toma el lado del piloto', (tester) async {
      await tester.pumpWidget(
        _app(
          CabeceraVerdeCampo(
            titulo: 'Negociación',
            bajoBarraEstado: false,
            alVolver: () {},
            ladoVolver: 56,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('cabecera-volver'))).height,
        greaterThanOrEqualTo(56),
      );
    });
  });

  group('SegmentadoSobreCabeceraCampo(altoMinimo)', () {
    for (final modo in ModoVisualCampo.values) {
      testWidgets('mide 56 con altoMinimo 48 en ${modo.name}', (tester) async {
        await tester.pumpWidget(
          _app(
            SegmentadoSobreCabeceraCampo<int>(
              key: const ValueKey('seg'),
              altoMinimo: 48,
              opciones: const [
                OpcionCampo(0, 'Lista', icono: Icons.view_agenda_outlined),
                OpcionCampo(1, 'Mapa', icono: Icons.map_outlined),
              ],
              seleccionado: 0,
              onSeleccionar: (_) {},
            ),
            modo: modo,
          ),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('seg'))).height,
          greaterThanOrEqualTo(56),
        );
      });
    }

    testWidgets('en el oscuro la opción activa va en el acento', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          SegmentadoSobreCabeceraCampo<int>(
            opciones: const [OpcionCampo(0, 'Lista'), OpcionCampo(1, 'Mapa')],
            seleccionado: 0,
            onSeleccionar: (_) {},
          ),
          modo: ModoVisualCampo.oscuro,
        ),
      );
      final paleta = _paleta(tester, find.text('Lista'));
      final caja = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey('segmento-0')),
      );
      expect((caja.decoration! as BoxDecoration).color, paleta.acento);
      expect(
        tester.widget<Text>(find.text('Lista')).style!.color,
        paleta.sobreAcento,
      );
    });
  });

  group('TarjetaFotoFilaCampo(insignias, etiquetaSemantica)', () {
    testWidgets('muestra las pastillas y lee la etiqueta propia', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          TarjetaFotoFilaCampo(
            foto: ImagenesCampo.cultivoSoya,
            titulo: 'Soya',
            dato: '40 ha · Bs 121/ha',
            onTap: () {},
            etiquetaSemantica: 'Solicitud en Warnes, urgente',
            insignias: const [Text('Urgente')],
          ),
        ),
      );
      expect(find.text('Urgente'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Solicitud en Warnes, urgente'),
        findsOneWidget,
      );
      semantica.dispose();
    });

    testWidgets('en el oscuro la nota usa el acento legible', (tester) async {
      await tester.pumpWidget(
        _app(
          const TarjetaFotoFilaCampo(
            foto: ImagenesCampo.cultivoSoya,
            titulo: 'Soya',
            nota: 'Warnes',
          ),
          modo: ModoVisualCampo.oscuro,
        ),
      );
      final paleta = _paleta(tester, find.text('Warnes'));
      expect(
        tester.widget<Text>(find.text('Warnes')).style!.color,
        paleta.acentoTexto,
      );
    });
  });

  testWidgets('ControlMapaCampo toma el lado que se le pasa', (tester) async {
    await tester.pumpWidget(
      _app(
        ControlMapaCampo(
          key: const ValueKey('control'),
          icono: Icons.add_rounded,
          tooltip: 'Acercar',
          onPressed: () {},
          lado: 72,
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('control'))).height, 72);
  });

  group('ControlMapaCampo(sombra)', () {
    testWidgets('sin sombra por omisión y con la de nivel 2 al pedirla', (
      tester,
    ) async {
      BoxDecoration caja(String clave) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byKey(ValueKey(clave)),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              ControlMapaCampo(
                key: const ValueKey('plano'),
                icono: Icons.add_rounded,
                tooltip: 'Acercar',
                onPressed: () {},
              ),
              ControlMapaCampo(
                key: const ValueKey('sombra'),
                icono: Icons.add_rounded,
                tooltip: 'Acercar',
                onPressed: () {},
                sombra: true,
              ),
            ],
          ),
        ),
      );
      final paleta = _paleta(tester, find.byKey(const ValueKey('sombra')));
      expect(caja('plano').boxShadow, isNull);
      expect(caja('sombra').boxShadow, ElevacionCampo.sombras(paleta, 2));
    });
  });

  group('MapaConHojaCampo(superior, pie)', () {
    Widget organismo({Widget? pie}) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(flavor: Flavor.piloto),
      home: Scaffold(
        body: MapaConHojaCampo(
          mapa: const _MapaConEstado(),
          titulo: 'Solicitudes',
          conMinima: false,
          conZoom: false,
          sombraControles: true,
          superior: const Text('fila-superior'),
          hoja: const [Text('contenido')],
          pie: pie,
        ),
      ),
    );

    testWidgets('pone la fila superior arriba, sobre el mapa', (tester) async {
      await tester.pumpWidget(organismo());
      expect(find.text('fila-superior'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('fila-superior')).dy,
        lessThan(tester.getTopLeft(find.text('Solicitudes')).dy),
      );
    });

    testWidgets('el pie aparece y se va sin volver a crear el mapa', (
      tester,
    ) async {
      await tester.pumpWidget(organismo());
      final antes = tester.state(find.byType(_MapaConEstado));
      await tester.pumpWidget(organismo(pie: const Text('accion')));
      await tester.pumpAndSettle();
      expect(find.text('accion'), findsOneWidget);
      expect(tester.state(find.byType(_MapaConEstado)), same(antes));
      await tester.pumpWidget(organismo());
      await tester.pumpAndSettle();
      expect(find.text('accion'), findsNothing);
      expect(tester.state(find.byType(_MapaConEstado)), same(antes));
    });
  });

  testWidgets('un pin urgente va en ámbar con su signo; uno abierto, en '
      'verde', (tester) async {
    ConfiguracionMapa.teselas = false;
    addTearDown(() => ConfiguracionMapa.teselas = true);
    SolicitudAbierta solicitud(int id, {bool urgente = false}) =>
        SolicitudAbierta(
          id: id,
          hectareas: Decimal.fromInt(40),
          precioHaPropuesto: Decimal.fromInt(100 + id),
          ofertasVigentes: 0,
          centro: GeoPunto(-17.5 - id, -63.2),
          urgente: urgente,
        );
    final urgente = solicitud(1, urgente: true);
    final abierta = solicitud(2);
    expect(pideAtencion(urgente, DateTime(2026, 11, 24)), isTrue);
    expect(pideAtencion(abierta, DateTime(2026, 11, 24)), isFalse);
    await tester.pumpWidget(
      _app(
        SizedBox(
          height: 400,
          child: MapaSolicitudes(
            solicitudes: [urgente, abierta],
            ahora: DateTime(2026, 11, 24),
            alSeleccionar: (_) {},
          ),
        ),
      ),
    );
    final paleta = _paleta(tester, find.byType(MapaSolicitudes));
    Color? fondo(int id) =>
        (tester.widget<DecoratedBox>(find.byKey(ValueKey('pin-$id'))).decoration
                as BoxDecoration)
            .color;
    expect(fondo(1), paleta.ambar);
    expect(fondo(2), paleta.acento);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pin-1')),
        matching: find.byIcon(Icons.priority_high_rounded),
      ),
      findsOneWidget,
    );
  });

  group('AvisoSolicitudesOcultasCampo', () {
    testWidgets('dice cuántas hay sin mostrar lotes ni clientes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const AvisoSolicitudesOcultasCampo(
            cantidad: 12,
            departamento: 'Santa Cruz',
          ),
        ),
      );
      expect(find.text('12'), findsOneWidget);
      expect(find.text('En Santa Cruz'), findsOneWidget);
      expect(
        find.text(
          'Hay 12 solicitudes abiertas que no puedes ver hasta que te '
          'aprueben',
        ),
        findsOneWidget,
      );
    });

    testWidgets('en singular', (tester) async {
      await tester.pumpWidget(
        _app(const AvisoSolicitudesOcultasCampo(cantidad: 1)),
      );
      expect(
        find.text(
          'Hay 1 solicitud abierta que no puedes ver hasta que te aprueben',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('PastillaColaOferta muestra solo uno de los tres estados', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            PastillaColaOferta(estado: EstadoColaOferta.enCola),
            PastillaColaOferta(estado: EstadoColaOferta.laEstaViendo),
            PastillaColaOferta(estado: EstadoColaOferta.enConversacion),
          ],
        ),
      ),
    );
    expect(find.text('Tu oferta está en cola'), findsOneWidget);
    expect(find.text('El cliente la está viendo'), findsOneWidget);
    expect(find.text('En conversación'), findsOneWidget);
  });
}

/// Un «mapa» con estado propio, para saber si el organismo lo recrea.
class _MapaConEstado extends StatefulWidget {
  const _MapaConEstado();

  @override
  State<_MapaConEstado> createState() => _MapaConEstadoState();
}

class _MapaConEstadoState extends State<_MapaConEstado> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
