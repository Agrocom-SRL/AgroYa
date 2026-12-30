// Inicio del operador (el mapa de solicitudes abiertas), detalle, primera oferta, mis ofertas, chat y
// avisos del operador, en modo campo: comportamiento, estados (carga, vacío,
// error, sin red, éxito), texto al 200 % y goldens.

import 'dart:math' as math;

import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agroya/nucleo/ui/componentes/chip_compacto_campo.dart';
import 'package:agroya/nucleo/ui/componentes/cifra_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_precio_contraparte_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_total_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_fila_campo.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/controles_mapa_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('Tarjeta del mercado con el nombre de la propiedad', () {
    Future<void> ver(
      WidgetTester tester,
      Object? terreno, {
      double escala = 1.0,
    }) async {
      final s = MapeoNegociacion.solicitud({
        'id': 77,
        'hectareas_solicitadas': '40.0000',
        'precio_ha_propuesto': '121.0000',
        'cultivo': 'soya',
        'terreno': ?terreno,
      });
      await montar(
        tester,
        TarjetaSolicitudAbierta(
          solicitud: s,
          ahora: relojFijo(),
          alTocar: () {},
        ),
        dependencias: entorno.dependencias,
        tamano: telefonoChico,
        escala: escala,
      );
      await esperar(tester);
    }

    Finder titulo(String texto) => find.descendant(
      of: find.byType(TarjetaFotoFilaCampo),
      matching: find.text(texto),
    );

    testWidgets('el título es la propiedad y el cultivo pasa al dato', (
      tester,
    ) async {
      await ver(tester, {'nombre': 'Finca Los Tajibos'});
      expect(titulo('Finca Los Tajibos'), findsOneWidget);
      expect(find.textContaining('Soya · '), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('un nombre largo no desborda al 200 %', (tester) async {
      await ver(tester, {
        'nombre': 'Hacienda ${'Santa Rosa ' * 12}',
      }, escala: 2);
      expect(tester.takeException(), isNull);
    });

    for (final terreno in [
      null,
      {'nombre': '  '},
    ]) {
      testWidgets('sin nombre la tarjeta queda con el cultivo de título', (
        tester,
      ) async {
        await ver(tester, terreno);
        expect(titulo('Soya'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Inicio del operador: el mapa de solicitudes', () {
    Finder chip(String texto) => find.descendant(
      of: find.byKey(const ValueKey('mercado-filtros')),
      matching: find.text(texto),
    );
    Finder tarjeta(int id) => find.byKey(ValueKey('solicitud-$id'));

    /// Toca el pin de la solicitud [id]. Bajo `flutter test` el mapa es la
    /// tarjeta «Mapa no disponible»: se llama a su `alSeleccionar`, el mismo
    /// camino que toma el toque sobre un pin de Google Maps.
    Future<void> tocarPin(WidgetTester tester, int id) async {
      final mapa = tester.widget<MapaSolicitudes>(find.byType(MapaSolicitudes));
      mapa.alSeleccionar(mapa.solicitudes.firstWhere((s) => s.id == id));
      await esperar(tester);
    }

    final hoja = find.descendant(
      of: find.byKey(const ValueKey('mapa-con-hoja-lista')),
      matching: find.byType(Scrollable),
    );
    final accion = find.byKey(const ValueKey('mercado-accion-elegida'));

    /// Alto de la barra de estado simulada: el mapa pinta por detrás.
    const barraEstado = 24.0;

    Future<void> abrir(
      WidgetTester tester, {
      Size tamano = telefonoGrande,
      double escala = 1.0,
      List<Widget Function(Widget)> envoltorios = const [],
    }) async {
      tester.view.padding = const FakeViewPadding(top: barraEstado * 2);
      addTearDown(tester.view.resetPadding);
      // Como en el shell: el destino Solicitudes no recorta la barra de estado.
      await montar(
        tester,
        Scaffold(body: MapaSolicitudesPantalla(reloj: relojFijo)),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
        envolverEnScaffold: false,
        envoltorios: envoltorios,
      );
      await esperar(tester);
    }

    Future<void> verEnHoja(WidgetTester tester, Finder destino) async {
      await tester.scrollUntilVisible(destino, 200, scrollable: hoja.first);
      await tester.pump();
    }

    /// Lleva la franja de filtros al principio y la desliza hasta [texto].
    Future<void> verFiltro(WidgetTester tester, String texto) async {
      final franja = find.descendant(
        of: find.byKey(const ValueKey('mercado-filtros')),
        matching: find.byType(Scrollable),
      );
      tester.state<ScrollableState>(franja.first).position.jumpTo(0);
      await tester.pump();
      await tester.dragUntilVisible(
        chip(texto),
        find.byKey(const ValueKey('mercado-filtros')),
        const Offset(-200, 0),
      );
      await tester.pump();
    }

    /// Desliza la franja de filtros hasta [texto] y lo toca.
    Future<void> tocarFiltro(WidgetTester tester, String texto) async {
      await verFiltro(tester, texto);
      await tester.tap(chip(texto));
      await esperar(tester);
    }

    PaletaCampo paleta(WidgetTester tester) =>
        tester.element(find.byType(MapaSolicitudes)).paleta;

    /// El brillo de los íconos de la barra de estado que pide el inicio.
    Brightness? iconosBarraEstado(WidgetTester tester) => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find
              .ancestor(
                of: find.byType(MapaConHojaCampo),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first,
        )
        .value
        .statusBarIconBrightness;

    /// El color con que se pinta la acción principal de la hoja.
    Color? fondoAccion(WidgetTester tester) => tester
        .widget<Material>(
          find.descendant(of: accion, matching: find.byType(Material)).first,
        )
        .color;

    for (final (tamano, escala) in matriz) {
      testWidgets('el inicio es el mapa con su hoja en '
          '${sufijo(tamano, escala)}', (tester) async {
        await abrir(tester, tamano: tamano, escala: escala);
        expect(find.byType(MapaSolicitudes), findsOneWidget);
        expect(find.byType(MapaConHojaCampo), findsOneWidget);
        expect(find.byType(TarjetaSolicitudAbierta), findsWidgets);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'mapa_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('no hay segmentado Lista | Mapa', (tester) async {
      await abrir(tester);
      expect(find.byKey(const Key('mercado-vista')), findsNothing);
      expect(find.text('Lista'), findsNothing);
    });

    testWidgets('saluda según la hora con el nombre de pila, sin fondo y como '
        'encabezado', (tester) async {
      await abrir(tester);
      final saludo = find.byKey(const ValueKey('mercado-saludo'));
      final pastilla = find.byKey(const ValueKey('mercado-disponibilidad'));
      expect(saludo, findsOneWidget);
      // El reloj fijo marca las 9: mañana.
      expect(find.text('Buenos días'), findsOneWidget);
      expect(find.text('Hola, Rodrigo'), findsOneWidget);
      // Solo texto sobre el mapa: ni píldora, ni tarjeta, ni color de fondo.
      for (final contenedor in [
        find.byType(DecoratedBox),
        find.byType(ColoredBox),
        find.byType(Material),
        find.byType(Card),
      ]) {
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('saludo-texto')),
            matching: contenedor,
          ),
          findsNothing,
        );
      }
      // El avatar va a la izquierda del saludo y la campana a la derecha.
      final avatar = tester.getRect(
        find.byKey(const ValueKey('mercado-avatar')),
      );
      final texto = tester.getRect(find.byKey(const ValueKey('saludo-texto')));
      final campana = tester.getRect(find.byType(CampanaMercado));
      expect(avatar.right, lessThanOrEqualTo(texto.left));
      expect(texto.right, lessThanOrEqualTo(campana.left));
      // Sin navegación (la pantalla suelta) el avatar es solo decorativo.
      expect(find.bySemanticsLabel('Abrir mi perfil'), findsNothing);
      // Se lee como encabezado.
      final semantica = tester.getSemantics(find.text('Hola, Rodrigo'));
      expect(semantica.getSemanticsData().flagsCollection.isHeader, isTrue);
      // Encima de la disponibilidad, al margen.
      expect(
        tester.getRect(saludo).bottom,
        lessThanOrEqualTo(tester.getTopLeft(pastilla).dy),
      );
      expect(tester.getTopLeft(saludo).dx, tester.getTopLeft(pastilla).dx);
    });

    testWidgets('el saludo cambia con la franja del reloj', (tester) async {
      tester.view.padding = const FakeViewPadding(top: barraEstado * 2);
      addTearDown(tester.view.resetPadding);
      await montar(
        tester,
        Scaffold(
          body: MapaSolicitudesPantalla(
            reloj: () => DateTime(2026, 11, 24, 20),
          ),
        ),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      expect(find.text('Buenas noches'), findsOneWidget);
      expect(find.text('Hola, Rodrigo'), findsOneWidget);
    });

    testWidgets('con texto al 200 % el saludo no rompe la fila de arriba', (
      tester,
    ) async {
      await abrir(tester, tamano: telefonoChico, escala: 2.0);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('mercado-saludo')), findsOneWidget);
      expect(find.text('Buenos días'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mercado-disponibilidad')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('campana-avisos')), findsOneWidget);
    });

    testWidgets('el mapa llega a sangre bajo la barra de estado y los '
        'controles quedan debajo de ella', (tester) async {
      await abrir(tester);
      expect(tester.getTopLeft(find.byType(MapaSolicitudes)).dy, 0);
      for (final clave in [
        'mercado-disponibilidad',
        'campana-avisos',
        'mapa-con-hoja-ampliar',
      ]) {
        expect(
          tester.getTopLeft(find.byKey(ValueKey(clave))).dy,
          greaterThanOrEqualTo(barraEstado),
          reason: clave,
        );
      }
      // Este montaje usa el oscuro de campo: íconos claros sobre el mapa
      // oscuro (el claro, con íconos oscuros, lo cubre la prueba siguiente).
      expect(paleta(tester).brillo, Brightness.dark);
      expect(
        iconosBarraEstado(tester),
        SystemUiOverlayStyle.light.statusBarIconBrightness,
      );
    });

    testWidgets('en el claro los íconos de la barra de estado van oscuros', (
      tester,
    ) async {
      tester.view.physicalSize = telefonoGrande * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: entorno.dependencias.proveer(child: child!),
          ),
          home: Scaffold(body: MapaSolicitudesPantalla(reloj: relojFijo)),
        ),
      );
      await esperar(tester);
      expect(paleta(tester).brillo, Brightness.light);
      expect(
        iconosBarraEstado(tester),
        SystemUiOverlayStyle.dark.statusBarIconBrightness,
      );
    });

    testWidgets('lo primero es el mapa, con la disponibilidad, la campana y '
        'cuántas hay en la hoja', (tester) async {
      await abrir(tester);
      expect(find.text('6 solicitudes abiertas'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mercado-disponibilidad')),
        findsOneWidget,
      );
      expect(find.text('Disponible'), findsOneWidget);
      expect(find.byKey(const ValueKey('campana-avisos')), findsOneWidget);
      // La búsqueda y los filtros viven en la hoja, no sobre el mapa.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('mapa-con-hoja-lista')),
          matching: find.byKey(const ValueKey('mercado-buscar')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('los controles se ven de 44 y se tocan en 56 o más '
        '(guantes)', (tester) async {
      await abrir(tester);
      for (final clave in [
        'mercado-disponibilidad',
        'campana-avisos',
        'mapa-con-hoja-ampliar',
        'mapa-mi-ubicacion',
        'mapa-con-hoja-alternar',
      ]) {
        final tamano = tester.getSize(find.byKey(ValueKey(clave)));
        expect(tamano.height, greaterThanOrEqualTo(56), reason: clave);
      }
      // Lo dibujado es chico, como en Apple Maps: 44 de alto (o de ancho, la
      // cápsula de pantalla completa y mi ubicación).
      final superficies = find.byType(SuperficieFlotanteCampo);
      expect(superficies, findsWidgets);
      for (final e in superficies.evaluate()) {
        final caja = e.renderObject! as RenderBox;
        expect(
          math.min(caja.size.width, caja.size.height),
          ControlFlotanteCampo.visible,
        );
      }
      // Sin botones de zoom: se pellizca.
      expect(find.byKey(const ValueKey('mapa-acercar')), findsNothing);
      expect(find.byKey(const ValueKey('mapa-alejar')), findsNothing);
      // El chip de filtro se ve chico, pero se toca en todo el alto de 56.
      await verEnHoja(tester, chip('Todos'));
      final toqueChip = find
          .ancestor(of: chip('Todos'), matching: find.byType(GestureDetector))
          .first;
      expect(tester.getSize(toqueChip).height, greaterThanOrEqualTo(56));
    });

    testWidgets('con lector de pantalla, el zoom aparece en la cápsula', (
      tester,
    ) async {
      await abrir(
        tester,
        envoltorios: [
          (hijo) => Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
              child: hijo,
            ),
          ),
        ],
      );
      expect(find.byKey(const ValueKey('mapa-acercar')), findsOneWidget);
      expect(find.byKey(const ValueKey('mapa-alejar')), findsOneWidget);
      expect(find.byType(GrupoBotonesMapaCampo), findsOneWidget);
    });

    testWidgets('la hoja tiene tres alturas: mínima, media y completa', (
      tester,
    ) async {
      await abrir(tester);
      final organismo = tester.widget<MapaConHojaCampo>(
        find.byType(MapaConHojaCampo),
      );
      expect(organismo.conMinima, isTrue);
      expect(organismo.compacto, isTrue);
      expect(organismo.inicial, PosicionHojaCampo.media);
      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-alternar')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ver el mapa'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-alternar')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ver a pantalla completa'), findsOneWidget);
    });

    testWidgets('arrastrar la hoja hacia abajo la deja en la altura mínima', (
      tester,
    ) async {
      await abrir(tester);
      final asa = find.byKey(const ValueKey('mapa-con-hoja-asa'));
      await tester.drag(asa, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(asa).value, 'Contraída');
      // Solo el asa y el título a la vista: el mapa casi entero.
      final alto =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final arriba = tester.getTopLeft(asa).dy;
      expect(alto - arriba, inInclusiveRange(80, 120));
      expect(find.text('6 solicitudes abiertas'), findsOneWidget);
    });

    testWidgets('cada tarjeta lleva cultivo, hectáreas, precio y pastillas', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.textContaining('Bs 121/ha'), findsWidgets);
      for (final f in [
        'Todos',
        'Urgente',
        '-100 ha',
        '-200 ha',
        '+200 ha',
        'Soya',
        'Maíz',
        'Potrero',
        'Vence hoy',
        'Valles',
      ]) {
        await verFiltro(tester, f);
        expect(chip(f), findsOneWidget, reason: f);
      }
      // La de Warnes vence hoy y lo dice con una pastilla.
      expect(
        find.descendant(of: tarjeta(1), matching: find.text('Vence hoy')),
        findsOneWidget,
      );
      expect(find.text('Dónde hay trabajo'), findsNothing);
    });

    testWidgets('antes de adjudicar no aparece nada del cliente', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.byType(TarjetaSolicitudAbierta), findsWidgets);
      expect(find.textContaining('Teléfono'), findsNothing);
      expect(find.textContaining('+591'), findsNothing);
    });

    testWidgets('tocar un pin resalta su tarjeta y muestra «Ver y ofertar» '
        'en ámbar', (tester) async {
      await abrir(tester);
      // Sin solicitud elegida no hay acción principal.
      expect(accion, findsNothing);
      await tocarPin(tester, 6);
      final elegida = tester.widget<TarjetaFotoFilaCampo>(tarjeta(6));
      expect(elegida.seleccionada, isTrue);
      expect(accion, findsOneWidget);
      expect(find.text('Ver y ofertar'), findsOneWidget);
      expect(fondoAccion(tester), paleta(tester).ambar);
      expect(tester.getSize(accion).height, greaterThanOrEqualTo(56));
      await decodificarImagenes(tester);
      await golden(tester, 'mapa_seleccion_412x915_x1');
      await tester.tap(find.text('Ver y ofertar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Precio del cliente', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('con la negociación cerrada, la acción no es ámbar', (
      tester,
    ) async {
      await abrir(tester);
      await tocarPin(tester, 2);
      expect(find.text('Ver la solicitud'), findsOneWidget);
      expect(tester.widget(accion), isA<BotonSecundarioCampo>());
      expect(
        find.descendant(of: accion, matching: find.byType(FilledButton)),
        findsNothing,
      );
    });

    testWidgets('los pines de las solicitudes van todos en ámbar', (
      tester,
    ) async {
      await abrir(tester);
      final mapa = tester.widget<MapaSolicitudes>(find.byType(MapaSolicitudes));
      final ahora = mapa.ahora ?? DateTime.now();
      Color fondo(int id) {
        final s = mapa.solicitudes.firstWhere((s) => s.id == id);
        return PinSolicitudGoogle.de(
          s,
          paleta: paleta(tester),
          activo: false,
          escala: 1,
          hoy: venceHoy(s, ahora),
        ).fondo;
      }

      expect(fondo(1), paleta(tester).ambar);
      expect(fondo(6), paleta(tester).ambar);
    });

    testWidgets('el contador de la campana es ámbar', (tester) async {
      await abrir(tester);
      final tema = Theme.of(
        tester.element(find.byKey(const ValueKey('campana-avisos'))),
      );
      expect(tema.badgeTheme.backgroundColor, paleta(tester).ambar);
    });

    testWidgets('ampliar el mapa baja la hoja al mínimo y reducir la '
        'devuelve; subirla con el dedo reduce el mapa', (tester) async {
      await abrir(tester);
      final lista = find.byKey(const ValueKey('mapa-con-hoja-lista'));
      final antes = tester.getTopLeft(lista).dy;
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-ampliar')));
      await tester.pumpAndSettle();
      final minima = tester.getTopLeft(lista).dy;
      expect(minima, greaterThan(antes + 100));
      expect(find.byTooltip('Reducir mapa'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-ampliar')));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(lista).dy, closeTo(antes, 1));
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-ampliar')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('mapa-con-hoja-asa')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);
    });

    testWidgets('tocar una tarjeta abre el detalle con «Ofertar»', (
      tester,
    ) async {
      await abrir(tester);
      await verEnHoja(tester, tarjeta(6));
      await tester.ensureVisible(tarjeta(6));
      await tester.pump();
      await tester.tap(tarjeta(6));
      await tester.pumpAndSettle();
      expect(
        find.text('Precio del cliente', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Ofertar'), findsOneWidget);
    });

    testWidgets('filtrar por región deja solo las solicitudes de esa región', (
      tester,
    ) async {
      await abrir(tester);
      await tocarFiltro(tester, 'Valles');
      expect(find.textContaining('60 ha'), findsWidgets);
      expect(find.textContaining('250 ha'), findsNothing);
      await decodificarImagenes(tester);
      await golden(tester, 'mapa_filtrado_valles_412x915_x1');
    });

    testWidgets('«+200 ha» deja solo las grandes y «Todos» las devuelve', (
      tester,
    ) async {
      await abrir(tester);
      await tocarFiltro(tester, '+200 ha');
      expect(find.textContaining('250 ha'), findsWidgets);
      expect(find.textContaining('90 ha'), findsNothing);
      // Los tramos se excluyen: «-100 ha» reemplaza a «+200 ha».
      await tocarFiltro(tester, '-100 ha');
      expect(find.textContaining('90 ha'), findsWidgets);
      expect(find.textContaining('250 ha'), findsNothing);
      await tocarFiltro(tester, 'Todos');
      expect(find.text('6 solicitudes abiertas'), findsOneWidget);
    });

    testWidgets('los demás cultivos van entre Maíz y Potrero, con el nombre '
        'del servidor, y filtran por ese cultivo', (tester) async {
      await abrir(tester);
      await verFiltro(tester, 'Maní');
      // El orden de la franja, con los vecinos ya construidos fuera de vista.
      final etiquetas = tester
          .widgetList<ChipCompactoCampo>(
            find.descendant(
              of: find.byKey(const ValueKey('mercado-filtros')),
              matching: find.byType(ChipCompactoCampo, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .map((c) => c.etiqueta)
          .toList();
      printOnFailure('$etiquetas');
      expect(etiquetas.indexOf('Maíz'), greaterThanOrEqualTo(0));
      expect(etiquetas.indexOf('Maní'), greaterThan(etiquetas.indexOf('Maíz')));
      expect(
        etiquetas.indexOf('Potrero'),
        greaterThan(etiquetas.indexOf('Maní')),
      );
      await tocarFiltro(tester, 'Maní');
      expect(find.text('1 solicitud abierta'), findsOneWidget);
      // Elegido, el chip sigue aunque la lista ya no traiga otros cultivos.
      expect(chip('Maní'), findsOneWidget);
    });

    testWidgets('«Potrero» pide las pasturas: ninguna de la demo es pastura', (
      tester,
    ) async {
      await abrir(tester);
      await tocarFiltro(tester, 'Potrero');
      expect(find.textContaining('solicitud abierta'), findsNothing);
    });

    testWidgets('la tarjeta dice cómo están los lotes', (tester) async {
      await abrir(tester);
      expect(
        find.descendant(
          of: tarjeta(1),
          matching: find.text('Lotes: Continuos'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('el cultivo deja solo las de ese cultivo', (tester) async {
      await abrir(tester);
      await tocarFiltro(tester, 'Maíz');
      expect(find.text('1 solicitud abierta'), findsOneWidget);
    });

    testWidgets('«Urgente» lo filtra el servidor y el vacío lo nombra con '
        '«Ver todas»', (tester) async {
      final espia = _MercadoEspia();
      await abrir(
        tester,
        envoltorios: [
          (hijo) => RepositoryProvider<MercadoRepositorio>.value(
            value: espia,
            child: hijo,
          ),
        ],
      );
      await tocarFiltro(tester, 'Urgente');
      expect(MapeoNegociacion.consulta(espia.filtros.last)['urgente'], '1');
      await verEnHoja(tester, find.text('Ninguna solicitud con «Urgente»'));
      expect(find.text('Ninguna solicitud con «Urgente»'), findsOneWidget);
      await verEnHoja(tester, find.text('Ver todas'));
      await tester.tap(find.text('Ver todas'));
      await esperar(tester);
      expect(espia.filtros.last.urgente, isFalse);
      expect(
        MapeoNegociacion.consulta(espia.filtros.last).containsKey('urgente'),
        isFalse,
      );
    });

    testWidgets('los tramos de hectáreas no se pisan: -100, de 100 a 200 y '
        'más de 200', (tester) async {
      final espia = _MercadoEspia();
      await abrir(
        tester,
        envoltorios: [
          (hijo) => RepositoryProvider<MercadoRepositorio>.value(
            value: espia,
            child: hijo,
          ),
        ],
      );
      Map<String, dynamic> enviado() =>
          MapeoNegociacion.consulta(espia.filtros.last)..remove('orden');

      await tocarFiltro(tester, '-100 ha');
      expect(enviado(), {'hectareas_max': '100'});
      await tocarFiltro(tester, '-200 ha');
      expect(enviado(), {'hectareas_min': '100.0001', 'hectareas_max': '200'});
      await tocarFiltro(tester, '+200 ha');
      expect(enviado(), {'hectareas_min': '200.0001'});
      // Tocar el tramo activo lo quita.
      await tocarFiltro(tester, '+200 ha');
      expect(enviado(), isEmpty);
    });

    testWidgets('«Vence hoy» deja solo lo que vence hoy', (tester) async {
      await abrir(tester);
      await tocarFiltro(tester, 'Vence hoy');
      expect(tarjeta(1), findsOneWidget);
      expect(tarjeta(6), findsNothing);
    });

    testWidgets('buscar por texto acota la lista', (tester) async {
      await abrir(tester);
      await tester.enterText(
        find.byKey(const ValueKey('mercado-buscar')),
        'chiquitos',
      );
      await esperar(tester);
      expect(tarjeta(6), findsOneWidget);
      expect(tarjeta(1), findsNothing);
    });

    testWidgets('sin solicitudes en la región, el vacío orienta', (
      tester,
    ) async {
      await abrir(tester, tamano: telefonoChico);
      await tester.dragUntilVisible(
        chip('Chaco'),
        find.byKey(const ValueKey('mercado-filtros')),
        const Offset(-200, 0),
      );
      await tester.pump();
      await tester.tap(chip('Chaco'));
      await esperar(tester);
      // El vacío nombra el filtro que lo deja sin solicitudes y ofrece
      // «Ver todas» para salir de él.
      await verEnHoja(tester, find.text('Ninguna solicitud con «Chaco»'));
      expect(find.text('Ninguna solicitud con «Chaco»'), findsOneWidget);
      // Es el filtro el que las oculta: el encabezado no dice que no hay
      // solicitudes abiertas.
      expect(find.text('0 solicitudes con estos filtros'), findsOneWidget);
      expect(find.text('Sin solicitudes abiertas'), findsNothing);
      await golden(tester, 'mapa_vacio_360x640_x1');
      await verEnHoja(tester, find.text('Ver todas'));
      expect(find.text('Ver todas'), findsOneWidget);
    });

    testWidgets('sin ninguna solicitud abierta, el vacío lleva la foto del '
        'equipo', (tester) async {
      await abrir(
        tester,
        tamano: telefonoChico,
        envoltorios: [
          (hijo) => RepositoryProvider<MercadoRepositorio>.value(
            value: _MercadoVacio(),
            child: hijo,
          ),
        ],
      );
      await verEnHoja(tester, find.byKey(const ValueKey('mercado-vacio')));
      expect(find.byKey(const ValueKey('mercado-vacio')), findsOneWidget);
      expect(find.byType(TarjetaSolicitudAbierta), findsNothing);
      await decodificarImagenes(tester);
      await golden(tester, 'mapa_sin_solicitudes_360x640_x1');
    });

    testWidgets('sin conexión explica por qué y deja reintentar', (
      tester,
    ) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, tamano: telefonoChico);
      await verEnHoja(tester, find.text('Sin conexión'));
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(
        find.textContaining('para mostrar lo que hay disponible'),
        findsOneWidget,
      );
      expect(find.textContaining('Sin señal ·'), findsWidgets);
      await golden(tester, 'mapa_sin_red_360x640_x1');
      entorno.almacenNegociacion.enLinea = true;
      await verEnHoja(tester, find.text('Reintentar ahora'));
      await tester.ensureVisible(find.text('Reintentar ahora'));
      await tester.pump();
      await tester.tap(find.text('Reintentar ahora'));
      await esperar(tester);
      expect(find.text('Sin conexión'), findsNothing);
    });

    testWidgets('el buscador es compacto, con borde de 1 px y sin botón de '
        'filtros', (tester) async {
      await abrir(tester);
      expect(find.byTooltip('Filtros'), findsNothing);
      expect(find.byIcon(Icons.tune_rounded), findsNothing);
      expect(
        find.byKey(const ValueKey('mercado-filtros-aplicados')),
        findsNothing,
      );
      // La caja se dibuja detrás del campo: el campo ocupa todo el alto
      // táctil y la caja conserva su alto visible.
      final caja = find.byKey(const ValueKey('mercado-buscar-caja'));
      final deco =
          tester.widget<DecoratedBox>(caja.first).decoration as BoxDecoration;
      expect(deco.border, Border.all(color: paleta(tester).borde));
      expect(deco.borderRadius, BorderRadius.circular(RadioCampo.cuadro));
      final alto = tester.getSize(caja.first).height;
      // Modo campo (el de esta prueba): 56 dp, el alto táctil del operador.
      expect(alto, 56);
    });

    testWidgets('en claro el buscador mide 44 y el chip lleva su borde', (
      tester,
    ) async {
      tester.view.physicalSize = telefonoGrande * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: entorno.dependencias.proveer(child: child!),
          ),
          home: Scaffold(body: MapaSolicitudesPantalla(reloj: relojFijo)),
        ),
      );
      await esperar(tester);
      final caja = find.byKey(const ValueKey('mercado-buscar-caja'));
      expect(tester.getSize(caja).height, 44);
      // El campo, en cambio, cumple el objetivo táctil de 48 dp.
      expect(
        tester.getSize(find.byKey(const ValueKey('mercado-buscar'))).height,
        greaterThanOrEqualTo(48),
      );
      final deco =
          tester.widget<DecoratedBox>(caja).decoration as BoxDecoration;
      expect(deco.border, Border.all(color: paleta(tester).borde));
      final forma =
          (tester
                          .widget<DecoratedBox>(
                            find
                                .ancestor(
                                  of: chip('Urgente'),
                                  matching: find.byWidgetPredicate(
                                    (w) =>
                                        w is DecoratedBox &&
                                        w.decoration is ShapeDecoration,
                                  ),
                                )
                                .first,
                          )
                          .decoration
                      as ShapeDecoration)
                  .shape
              as StadiumBorder;
      expect(forma.side.color, paleta(tester).borde);
      expect(forma.side.width, 1);
    });

    testWidgets('no hay navegación a una hoja de filtros', (tester) async {
      await abrir(tester);
      expect(find.text('Filtrar solicitudes'), findsNothing);
      expect(find.text('Quitar filtros'), findsNothing);
      expect(find.text('Ordenar por'), findsNothing);
    });

    testWidgets('los chips llevan borde de 1 px y siguen siendo cápsulas', (
      tester,
    ) async {
      await abrir(tester);
      final chipDeco = find.ancestor(
        of: chip('Urgente'),
        matching: find.byWidgetPredicate(
          (w) => w is DecoratedBox && w.decoration is ShapeDecoration,
        ),
      );
      final forma =
          (tester.widget<DecoratedBox>(chipDeco.first).decoration
                      as ShapeDecoration)
                  .shape
              as StadiumBorder;
      expect(forma.side.color, paleta(tester).borde);
      expect(forma.side.width, 1);
      await tester.tap(chip('Urgente'));
      await esperar(tester);
      final activo =
          (tester.widget<DecoratedBox>(chipDeco.first).decoration
                      as ShapeDecoration)
                  .shape
              as StadiumBorder;
      expect(activo.side.color, paleta(tester).acento);
    });

    testWidgets('el buscador no desborda en 360x640 al 200 %', (tester) async {
      await abrir(tester, tamano: telefonoChico, escala: 2.0);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('mercado-buscar')), findsOneWidget);
    });
  });

  group('Detalle de la solicitud y primera oferta', () {
    final desplazable = find.descendant(
      of: find.byKey(const ValueKey('detalle-desplazable')),
      matching: find.byType(Scrollable),
    );

    Future<void> abrir(
      WidgetTester tester, {
      int id = 1,
      Size tamano = telefonoGrande,
      double escala = 1.0,
    }) async {
      final solicitud = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == id,
      );
      await montar(
        tester,
        SolicitudAbiertaPantalla(solicitud: solicitud, reloj: relojFijo),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
        envolverEnScaffold: false,
      );
      await esperar(tester);
    }

    Future<void> bajarHasta(WidgetTester tester, Finder destino) async {
      await tester.scrollUntilVisible(
        destino,
        200,
        scrollable: desplazable.first,
      );
      await tester.pump();
    }

    for (final (tamano, escala) in matriz) {
      testWidgets('se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, id: 3, tamano: tamano, escala: escala);
        expect(find.text('Ofertar'), findsOneWidget);
        await bajarHasta(tester, find.text('Precio del cliente'));
        expect(find.text('Precio del cliente'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Espera a que «Fotos del terreno» termine de decodificar: sin esto
        // la captura sale con las fotos a medio cargar según la máquina.
        await decodificarImagenes(tester);
        await golden(tester, 'detalle_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('resume lo que pide, el terreno y no revela al cliente', (
      tester,
    ) async {
      await abrir(tester, id: 3);
      await bajarHasta(tester, find.text('Qué pide el cliente'));
      expect(find.byKey(const ValueKey('detalle-que-pide')), findsOneWidget);
      await bajarHasta(tester, find.text('Obstáculos'));
      expect(find.text('Muchos'), findsOneWidget);
      await bajarHasta(tester, find.textContaining('no ves su nombre'));
      expect(find.textContaining('no ves su nombre'), findsOneWidget);
    });

    testWidgets('el precio del cliente usa la pieza de la negociación, sin '
        'bloque green-900, con la cifra en mono y la unidad pegada', (
      tester,
    ) async {
      await abrir(tester, id: 1);
      await bajarHasta(tester, find.text('Precio del cliente'));
      expect(find.byType(TarjetaTotalCampo), findsNothing);
      // Superficie neutra: el ámbar queda para la acción principal.
      expect(find.byType(TarjetaPrecioContraparteCampo), findsNothing);
      final precio = tester.widget<CifraCampo>(
        find.byKey(const ValueKey('detalle-precio-cliente')),
      );
      expect(precio.prefijo, 'Bs');
      expect(precio.valor, '121');
      expect(precio.unidad, '/ha');
      expect(find.text('Aceptar Bs 121/ha'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('detalle-ofertas-vigentes')),
        findsOneWidget,
      );
    });

    testWidgets('sin red al abrir, la cabecera lleva el pasto', (tester) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, id: 1);
      final cabecera = tester.widget<CabeceraVerdeCampo>(
        find.byType(CabeceraVerdeCampo),
      );
      expect(cabecera.conPasto, isTrue);
      expect(cabecera.ladoVolver, greaterThanOrEqualTo(56));
    });

    testWidgets('la acción principal es «Ofertar» y mide 56 o más', (
      tester,
    ) async {
      await abrir(tester, id: 1);
      final ofertar = find.byKey(const ValueKey('detalle-ofertar'));
      final aceptar = find.byKey(const ValueKey('detalle-aceptar'));
      expect(tester.getSize(ofertar).height, greaterThanOrEqualTo(56));
      expect(tester.getSize(aceptar).height, greaterThanOrEqualTo(56));
      expect(
        tester.getSize(find.byKey(const ValueKey('detalle-volver'))).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('aceptar el precio propuesto envía la oferta', (tester) async {
      await abrir(tester, id: 1);
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hoja-aceptar-enviar')));
      await esperar(tester);
      expect(find.textContaining('Oferta enviada'), findsOneWidget);
      expect(entorno.almacenNegociacion.ofertas.first.solicitudId, 1);
      await golden(tester, 'detalle_oferta_enviada_412x915_x1');
    });

    testWidgets('«Ofertar» abre la negociación con el precio', (tester) async {
      await abrir(tester, id: 1);
      await tester.tap(find.text('Ofertar'));
      await tester.pumpAndSettle();
      expect(find.text('Negociación'), findsOneWidget);
      expect(find.text('Aceptar Bs 121/ha'), findsOneWidget);
    });

    testWidgets('una solicitud con negociación cerrada no admite ofertar', (
      tester,
    ) async {
      await abrir(tester, id: 2);
      expect(find.textContaining('ya se cerró'), findsOneWidget);
      expect(find.text('Ofertar'), findsNothing);
      expect(find.textContaining('Aceptar Bs'), findsNothing);
    });

    testWidgets('sin conexión al ofertar conserva todo y avisa', (
      tester,
    ) async {
      await abrir(tester, id: 1);
      entorno.almacenNegociacion.enLinea = false;
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hoja-aceptar-enviar')));
      await esperar(tester);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('vuelve a intentarlo cuando tengas señal'),
        findsOneWidget,
      );
      expect(find.textContaining('Aceptar Bs 121'), findsOneWidget);
      entorno.almacenNegociacion.enLinea = true;
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hoja-aceptar-enviar')));
      await esperar(tester);
      expect(find.textContaining('Oferta enviada'), findsOneWidget);
    });

    testWidgets('sin red al abrir, explica y deja volver a intentarlo', (
      tester,
    ) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, id: 1, tamano: telefonoChico);
      expect(find.text('Sin conexión'), findsOneWidget);
      await golden(tester, 'detalle_sin_red_360x640_x1');
      entorno.almacenNegociacion.enLinea = true;
      await tester.tap(find.text('Reintentar ahora'));
      await esperar(tester);
      expect(find.text('Ofertar'), findsOneWidget);
    });

    testWidgets('el mapa del lote se abre a pantalla completa con zoom', (
      tester,
    ) async {
      await abrir(tester, id: 3);
      await tester.tap(find.byKey(const ValueKey('mapa-expandir')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mapa-cerrar')), findsOneWidget);
      expect(find.byKey(const ValueKey('mapa-acercar')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('mapa-cerrar'))).height,
        greaterThanOrEqualTo(56),
      );
      await golden(tester, 'mapa_lote_completo_412x915_x1');
      await tester.tap(find.byKey(const ValueKey('mapa-cerrar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mapa-cerrar')), findsNothing);
    });
  });

  group('Mis ofertas', () {
    Future<void> abrir(
      WidgetTester tester, {
      Size tamano = telefonoGrande,
      double escala = 1.0,
    }) async {
      await montar(
        tester,
        const MisOfertasPantalla(),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
      );
      await esperar(tester);
    }

    for (final (tamano, escala) in matriz) {
      testWidgets('se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, tamano: tamano, escala: escala);
        expect(find.text('Mis ofertas'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'ofertas_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('separa Activas, Ganadas y Cerradas con su cuenta', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.text('Activas 2'), findsOneWidget);
      expect(find.text('Ganadas 0'), findsOneWidget);
      expect(find.text('Tu turno · R4/5'), findsOneWidget);
      expect(find.text('Esperando · R3/5'), findsOneWidget);
      // La fila de filtros se desliza: Cerradas puede quedar fuera.
      await tester.ensureVisible(
        find.byKey(const ValueKey('ofertas-filtro-cerradas')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ofertas-filtro-cerradas')));
      await esperar(tester);
      expect(find.text('Rechazada'), findsOneWidget);
      await tester.tap(find.text('Ganadas 0'));
      await esperar(tester);
      expect(find.text('Aún no ganaste ninguna'), findsOneWidget);
    });

    testWidgets('la tarjeta con tu turno lleva borde ámbar', (tester) async {
      await abrir(tester);
      final tarjetas = tester
          .widgetList<TarjetaFotoEstadoCampo>(
            find.byType(TarjetaFotoEstadoCampo),
          )
          .toList();
      expect(tarjetas.where((t) => t.resaltada), hasLength(1));
    });

    testWidgets('cada negociación se titula con su solicitud y dice el '
        'departamento', (tester) async {
      await abrir(tester);
      expect(find.text('Solicitud 4'), findsOneWidget);
      expect(find.textContaining('Santa Cruz'), findsWidgets);
    });

    testWidgets(
      'aceptar la contraoferta del cliente deja la solicitud ganada',
      (tester) async {
        await abrir(tester);
        await tester.tap(find.text('Solicitud 4'));
        await esperar(tester);
        expect(find.text('Negociación'), findsOneWidget);
        await tester.tap(find.text('Aceptar Bs 122/ha'));
        await esperar(tester);
        expect(find.textContaining('la solicitud es tuya'), findsOneWidget);
        // La negociación entra con la transición de detalle: se espera a
        // que termine para que la captura no mezcle las dos páginas.
        await tester.pump(const Duration(milliseconds: 400));
        await decodificarImagenes(tester);
        await golden(tester, 'ofertas_adjudicada_412x915_x1');
        await tester.tap(find.text('Ver mis ofertas'));
        await esperar(tester);
        expect(find.text('Ganadas 1'), findsOneWidget);
      },
    );

    testWidgets('retirar la oferta propia la cierra', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Solicitud 5'));
      await esperar(tester);
      await tester.tap(find.text('Retirar mi oferta'));
      await esperar(tester);
      expect(find.textContaining('Retiraste tu oferta'), findsOneWidget);
    });

    testWidgets('sin ofertas, el vacío lleva al mapa', (tester) async {
      entorno.almacenNegociacion.vaciarOfertas();
      var fueAlMapa = false;
      await montar(
        tester,
        MisOfertasPantalla(alIrAlMapa: () => fueAlMapa = true),
        dependencias: entorno.dependencias,
      );
      await esperar(tester);
      expect(find.text('Todavía no hiciste ofertas'), findsOneWidget);
      await tester.tap(find.text('Ver lotes en el mapa'));
      expect(fueAlMapa, isTrue);
    });

    testWidgets('sin conexión no deja responder y lo dice', (tester) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, tamano: telefonoChico);
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(find.textContaining('Sin señal ·'), findsWidgets);
      await decodificarImagenes(tester);
      await golden(tester, 'ofertas_sin_red_360x640_x1');
    });
  });

  group('Chat con el cliente', () {
    testWidgets('lee la conversación y envía un mensaje', (tester) async {
      await montar(
        tester,
        const ChatConClientePantalla(solicitudId: 10),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      expect(
        find.text('Gracias por avisar. Mañana paso por el lote.'),
        findsOneWidget,
      );
      await decodificarImagenes(tester);
      await golden(tester, 'chat_412x915_x1');
      await tester.enterText(find.byType(TextField), 'Llego a las 7');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat-enviar')));
      await esperar(tester);
      expect(find.text('Llego a las 7'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
    });

    testWidgets(
      'cabecera compacta de pasto con el lote en la segunda línea y sin AppBar',
      (tester) async {
        await montar(
          tester,
          const ChatConClientePantalla(
            solicitudId: 10,
            subtitulo: 'Lote Norte',
          ),
          dependencias: entorno.dependencias,
          envolverEnScaffold: false,
        );
        await esperar(tester);
        expect(find.byType(AppBar), findsNothing);
        final cabecera = tester.widget<CabeceraVerdeCampo>(
          find.byType(CabeceraVerdeCampo),
        );
        expect(cabecera.conPasto, isTrue);
        expect(cabecera.compacta, isTrue);
        expect(cabecera.subtitulo, 'Lote Norte');
        expect(find.byKey(const ValueKey('chat-cabecera')), findsOneWidget);
      },
    );

    testWidgets('sin mensajes, el vacío orienta', (tester) async {
      await montar(
        tester,
        const ChatConClientePantalla(solicitudId: 9),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        tamano: telefonoChico,
        escala: 2.0,
      );
      await esperar(tester);
      expect(find.text('Todavía no hay mensajes'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await decodificarImagenes(tester);
      await golden(tester, 'chat_vacio_360x640_x2');
    });
  });

  group('Avisos', () {
    for (final (tamano, escala) in matriz) {
      testWidgets('se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await montar(
          tester,
          const PreferenciasAvisosPantalla(),
          dependencias: entorno.dependencias,
          tamano: tamano,
          escala: escala,
          envolverEnScaffold: false,
        );
        await esperar(tester);
        expect(find.text('Recibir notificaciones'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'avisos_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('apagar las nuevas solicitudes se guarda', (tester) async {
      await montar(
        tester,
        const PreferenciasAvisosPantalla(),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      // Lo del operador va debajo de las categorías de la cuenta.
      await irA(tester, find.text('Nuevas solicitudes'));
      await tester.tap(find.text('Nuevas solicitudes'));
      await esperar(tester);
      expect(
        entorno.almacenNegociacion.preferencias.nuevasSolicitudes,
        isFalse,
      );
    });

    testWidgets('elegir una región se guarda', (tester) async {
      await montar(
        tester,
        const PreferenciasAvisosPantalla(),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      await irA(tester, find.widgetWithText(ChipCompactoCampo, 'Valles'));
      await tester.tap(find.widgetWithText(ChipCompactoCampo, 'Valles'));
      await esperar(tester);
      expect(
        entorno.almacenNegociacion.preferencias.macrorregiones.map(
          (m) => m.etiqueta,
        ),
        ['Valles'],
      );
    });
  });

  // La tarjeta «Mapa no disponible» empieza debajo de la cabecera real y
  // nada se encima, también con la letra del sistema grande.
  group('Inicio del operador con la cabecera encima del mapa', () {
    Future<void> montarMapa(
      WidgetTester tester,
      Size tamano,
      double escala,
    ) async {
      await montar(
        tester,
        Scaffold(body: MapaSolicitudesPantalla(reloj: relojFijo)),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
        envolverEnScaffold: false,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets(
      '360x640 x1: ni la pastilla ni «Ampliar mapa» tapan la tarjeta',
      (tester) async {
        await montarMapa(tester, telefonoChico, 1);
        final textos = find.descendant(
          of: find.byType(MapaNoDisponibleCampo),
          matching: find.byType(Text),
        );
        for (final clave in [
          'mercado-disponibilidad',
          'mapa-con-hoja-ampliar',
        ]) {
          final control = tester.getRect(find.byKey(ValueKey(clave)));
          for (var i = 0; i < textos.evaluate().length; i++) {
            expect(tester.getRect(textos.at(i)).overlaps(control), isFalse);
          }
        }
      },
    );

    testWidgets('412x915 x1.3: el detalle se ve si cabe', (tester) async {
      await montarMapa(tester, telefonoGrande, 1.3);
      expect(find.textContaining('No pudimos mostrar'), findsOneWidget);
    });

    for (final escala in [1.0, 2.0]) {
      testWidgets('360x640 x$escala: avatar, pastilla y campana a 16', (
        tester,
      ) async {
        await montarMapa(tester, telefonoChico, escala);
        final avatar = find.byKey(const ValueKey('mercado-avatar'));
        final pastilla = find.descendant(
          of: find.byKey(const ValueKey('mercado-disponibilidad')),
          matching: find.byType(SuperficieFlotanteCampo),
        );
        expect(tester.getRect(avatar).left, moreOrLessEquals(16, epsilon: 0.5));
        expect(
          tester.getRect(pastilla).left,
          moreOrLessEquals(16, epsilon: 0.5),
        );
      });
    }

    for (final tamano in [telefonoChico, telefonoGrande]) {
      for (final escala in [1.3, 1.6, 2.0]) {
        testWidgets(
          '$tamano x$escala: la tarjeta del mapa va bajo la cabecera',
          (tester) async {
            await montarMapa(tester, tamano, escala);
            expect(tester.takeException(), isNull);
            final pastilla = tester.getRect(
              find.byKey(const ValueKey('mercado-disponibilidad')),
            );
            final titulo = find.descendant(
              of: find.byType(MapaNoDisponibleCampo),
              matching: find.text('Mapa no disponible'),
            );
            expect(
              tester.getRect(titulo).top,
              greaterThanOrEqualTo(pastilla.bottom),
            );
            expect(find.byKey(const ValueKey('saludo-hola')), findsOneWidget);
            if (escala == 2.0) {
              await golden(
                tester,
                'mapa_letra_grande_${tamano.width.toInt()}x'
                '${tamano.height.toInt()}_x2',
              );
            }
          },
        );
      }
    }
  });
}

/// Registra los filtros con que se consulta y no devuelve nada.
class _MercadoEspia implements MercadoRepositorio {
  final filtros = <FiltrosMapa>[];

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
    double? lat,
    double? lon,
  }) async {
    this.filtros.add(filtros);
    return const PaginaSolicitudesAbiertas(solicitudes: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Un mercado sin ninguna solicitud abierta.
class _MercadoVacio implements MercadoRepositorio {
  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
    double? lat,
    double? lon,
  }) async => const PaginaSolicitudesAbiertas(solicitudes: []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
