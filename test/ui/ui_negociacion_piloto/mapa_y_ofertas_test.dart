// Mapa de solicitudes abiertas, detalle, primera oferta, mis ofertas, chat y
// avisos del piloto, en modo campo: comportamiento, estados (carga, vacío,
// error, sin red, éxito), texto al 200 % y goldens.

import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/domain/negociacion.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/domain/negociacion_repositorios.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/avisos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/chat_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/piezas_mercado.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/superficie_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_fila_campo.dart';
import 'package:flutter/material.dart';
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

  group('Inicio del piloto: mercado de solicitudes', () {
    Finder chip(String texto) => find.descendant(
      of: find.byKey(const ValueKey('mercado-filtros')),
      matching: find.text(texto),
    );
    Finder tarjeta(int id) => find.byKey(ValueKey('solicitud-$id'));
    final lista = find.descendant(
      of: find.byKey(const ValueKey('mercado-lista-desplazable')),
      matching: find.byType(Scrollable),
    );

    Future<void> abrir(
      WidgetTester tester, {
      Size tamano = telefonoGrande,
      double escala = 1.0,
    }) async {
      await montar(
        tester,
        MapaSolicitudesPantalla(reloj: relojFijo),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
      );
      await esperar(tester);
    }

    Future<void> verMapa(WidgetTester tester) async {
      await tester.tap(
        find.byKey(const ValueKey('segmento-VistaMercado.mapa')),
      );
      await esperar(tester);
    }

    for (final (tamano, escala) in matriz) {
      testWidgets('la lista se lee completa en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, tamano: tamano, escala: escala);
        expect(find.text('Buenos días'), findsOneWidget);
        expect(
          find.text('Buscar zona o lote', skipOffstage: false),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byType(TarjetaSolicitudAbierta).first,
          200,
          scrollable: lista.first,
        );
        expect(find.byType(TarjetaSolicitudAbierta), findsWidgets);
        // El golden, con la cabecera arriba.
        final desplazable = tester.state<ScrollableState>(lista.first);
        desplazable.position.jumpTo(0);
        await tester.pump();
        expect(tester.takeException(), isNull);
        await golden(tester, 'mapa_${sufijo(tamano, escala)}');
      });

      testWidgets('el mapa con su hoja se lee en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, tamano: tamano, escala: escala);
        await verMapa(tester);
        expect(find.byType(MapaSolicitudes), findsOneWidget);
        expect(find.byType(MapaConHojaCampo), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(tester, 'mapa_vista_mapa_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('la cabecera muestra cuántas hay, la disponibilidad y la '
        'campana', (tester) async {
      await abrir(tester);
      expect(find.textContaining('solicitudes abiertas'), findsWidgets);
      expect(
        find.byKey(const ValueKey('mercado-disponibilidad')),
        findsOneWidget,
      );
      expect(find.text('Disponible'), findsOneWidget);
      expect(find.byKey(const ValueKey('campana-avisos')), findsOneWidget);
    });

    testWidgets('los controles miden al menos 56 (guantes)', (tester) async {
      await abrir(tester);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('mercado-disponibilidad')))
            .height,
        greaterThanOrEqualTo(56),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('campana-avisos'))).height,
        greaterThanOrEqualTo(56),
      );
      expect(
        tester.getSize(find.byKey(const Key('mercado-vista'))).height,
        greaterThanOrEqualTo(56),
      );
      await verMapa(tester);
      expect(
        tester.getSize(find.byKey(const ValueKey('mapa-acercar'))).height,
        greaterThanOrEqualTo(56),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('mapa-mi-ubicacion'))).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('cada tarjeta lleva cultivo, hectáreas, precio y pastillas', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.textContaining('Bs 121/ha'), findsWidgets);
      expect(chip('Cerca de mí'), findsOneWidget);
      expect(chip('+50 ha'), findsOneWidget);
      expect(chip('Vence hoy'), findsOneWidget);
      expect(chip('Valles'), findsOneWidget);
      // La de Warnes vence hoy y lo dice con una pastilla.
      expect(
        find.descendant(of: tarjeta(1), matching: find.text('Vence hoy')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Dónde hay trabajo'),
        200,
        scrollable: lista.first,
      );
      expect(find.text('Dónde hay trabajo'), findsOneWidget);
    });

    testWidgets('antes de adjudicar no aparece nada del cliente', (
      tester,
    ) async {
      await abrir(tester);
      final tarjetas = tester.widgetList<TarjetaSolicitudAbierta>(
        find.byType(TarjetaSolicitudAbierta),
      );
      expect(tarjetas, isNotEmpty);
      expect(find.textContaining('Teléfono'), findsNothing);
      expect(find.textContaining('+591'), findsNothing);
    });

    testWidgets('en el mapa, tocar un pin resalta su tarjeta en la hoja', (
      tester,
    ) async {
      await abrir(tester);
      await verMapa(tester);
      expect(find.text('Bs 121 · hoy'), findsOneWidget);
      expect(find.text('Bs 118'), findsOneWidget);
      await tester.tap(find.text('Bs 118'));
      await esperar(tester);
      final elegida = tester.widget<TarjetaFotoFilaCampo>(tarjeta(6));
      expect(elegida.seleccionada, isTrue);
      await golden(tester, 'mapa_seleccion_412x915_x1');
    });

    testWidgets('el mapa se abre a pantalla completa y se cierra', (
      tester,
    ) async {
      await abrir(tester);
      await verMapa(tester);
      await tester.tap(find.byKey(const ValueKey('mercado-pantalla-completa')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('mercado-mapa-completo')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-cerrar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mercado-mapa-completo')), findsNothing);
    });

    testWidgets('tocar una tarjeta abre el detalle con «Ofertar»', (
      tester,
    ) async {
      await abrir(tester);
      await tester.ensureVisible(tarjeta(6));
      await tester.pump();
      await tester.tap(tarjeta(6));
      await tester.pumpAndSettle();
      expect(
        find.text('El cliente propone', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Ofertar'), findsOneWidget);
    });

    testWidgets('filtrar por zona deja solo las solicitudes de esa zona', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(chip('Valles'));
      await esperar(tester);
      expect(find.textContaining('60 ha'), findsWidgets);
      expect(find.textContaining('250 ha'), findsNothing);
      await golden(tester, 'mapa_filtrado_valles_412x915_x1');
    });

    testWidgets('«Vence hoy» deja solo lo que vence hoy', (tester) async {
      await abrir(tester);
      await tester.tap(chip('Vence hoy'));
      await esperar(tester);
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

    testWidgets('sin solicitudes en la zona, el vacío orienta', (tester) async {
      await abrir(tester, tamano: telefonoChico);
      await tester.dragUntilVisible(
        chip('Chaco'),
        find.byKey(const ValueKey('mercado-filtros')),
        const Offset(-200, 0),
      );
      await tester.pump();
      await tester.tap(chip('Chaco'));
      await esperar(tester);
      await tester.scrollUntilVisible(
        find.text('Ninguna solicitud con estos filtros'),
        200,
        scrollable: lista.first,
      );
      expect(find.text('Ninguna solicitud con estos filtros'), findsOneWidget);
      await golden(tester, 'mapa_vacio_360x640_x1');
    });

    testWidgets('sin ninguna solicitud abierta, el vacío lleva la foto del '
        'equipo', (tester) async {
      await montar(
        tester,
        MapaSolicitudesPantalla(reloj: relojFijo),
        dependencias: entorno.dependencias,
        tamano: telefonoChico,
        envoltorios: [
          (hijo) => RepositoryProvider<MercadoRepositorio>.value(
            value: _MercadoVacio(),
            child: hijo,
          ),
        ],
      );
      await esperar(tester);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('mercado-vacio')),
        200,
        scrollable: lista.first,
      );
      expect(find.byKey(const ValueKey('mercado-vacio')), findsOneWidget);
      expect(find.byType(TarjetaSolicitudAbierta), findsNothing);
      await golden(tester, 'mapa_sin_solicitudes_360x640_x1');
    });

    testWidgets('sin conexión explica por qué y deja reintentar', (
      tester,
    ) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, tamano: telefonoChico);
      await tester.scrollUntilVisible(
        find.text('Sin conexión'),
        200,
        scrollable: lista.first,
      );
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(
        find.textContaining('para mostrar lo que hay disponible'),
        findsOneWidget,
      );
      expect(find.textContaining('Sin señal ·'), findsWidgets);
      await golden(tester, 'mapa_sin_red_360x640_x1');
      entorno.almacenNegociacion.enLinea = true;
      await tester.ensureVisible(find.text('Reintentar ahora'));
      await tester.pump();
      await tester.tap(find.text('Reintentar ahora'));
      await esperar(tester);
      expect(find.text('Sin conexión'), findsNothing);
    });

    testWidgets('el panel de filtros pide hectáreas, precio, cultivo y orden', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Filtros'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrar solicitudes'), findsOneWidget);
      expect(find.text('Ordenar por'), findsOneWidget);
      await golden(tester, 'mapa_filtros_412x915_x1');
      await tester.enterText(find.byType(TextFormField).first, '100');
      await tester.tap(find.text('Ver solicitudes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('250 ha'), findsWidgets);
      expect(find.textContaining('40 ha'), findsNothing);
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
        SolicitudDetallePantalla(solicitud: solicitud, reloj: relojFijo),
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
        await bajarHasta(tester, find.text('El cliente propone'));
        expect(find.text('El cliente propone'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(tester, 'detalle_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('resume lo que pide, el terreno y no revela al cliente', (
      tester,
    ) async {
      await abrir(tester, id: 3);
      await bajarHasta(tester, find.text('Qué pide el cliente'));
      expect(find.byKey(const ValueKey('detalle-que-pide')), findsOneWidget);
      await bajarHasta(tester, find.text('Estado del terreno'));
      expect(find.text('Acceso difícil'), findsOneWidget);
      await bajarHasta(tester, find.textContaining('no ves su nombre'));
      expect(find.textContaining('no ves su nombre'), findsOneWidget);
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
      await tester.tap(find.textContaining('Aceptar Bs 121'));
      await esperar(tester);
      expect(find.textContaining('Oferta enviada'), findsOneWidget);
      expect(entorno.almacenNegociacion.ofertas.first.solicitudId, 1);
      await golden(tester, 'detalle_oferta_enviada_412x915_x1');
    });

    testWidgets('«Ofertar» abre la negociación con el precio', (tester) async {
      await abrir(tester, id: 1);
      await tester.tap(find.text('Ofertar'));
      await tester.pumpAndSettle();
      expect(find.text('Negociación con el cliente'), findsOneWidget);
      expect(find.text('Enviar 121'), findsOneWidget);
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
      await tester.tap(find.textContaining('Aceptar Bs 121'));
      await esperar(tester);
      expect(
        find.textContaining('vuelve a intentarlo cuando tengas señal'),
        findsOneWidget,
      );
      expect(find.textContaining('Aceptar Bs 121'), findsOneWidget);
      entorno.almacenNegociacion.enLinea = true;
      await tester.tap(find.textContaining('Aceptar Bs 121'));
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
      await tester.tap(find.text('Cerradas'));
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

    testWidgets('cada negociación se titula con la zona de su solicitud', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.text('Santa Cruz de la Sierra'), findsOneWidget);
      expect(find.text('Solicitud 4'), findsNothing);
    });

    testWidgets(
      'aceptar la contraoferta del cliente deja la solicitud ganada',
      (tester) async {
        await abrir(tester);
        await tester.tap(find.text('Santa Cruz de la Sierra'));
        await esperar(tester);
        expect(find.text('Negociación con el cliente'), findsOneWidget);
        await tester.tap(find.text('Aceptar 122'));
        await esperar(tester);
        expect(find.textContaining('la solicitud es tuya'), findsOneWidget);
        await decodificarImagenes(tester);
        await golden(tester, 'ofertas_adjudicada_412x915_x1');
        await tester.tap(find.text('Ver mis ofertas'));
        await esperar(tester);
        expect(find.text('Ganadas 1'), findsOneWidget);
      },
    );

    testWidgets('retirar la oferta propia la cierra', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('San Ignacio de Velasco'));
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
        const ChatPantalla(solicitudId: 10),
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
      await tester.tap(find.byTooltip('Enviar mensaje'));
      await esperar(tester);
      expect(find.text('Llego a las 7'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
    });

    testWidgets('sin mensajes, el vacío orienta', (tester) async {
      await montar(
        tester,
        const ChatPantalla(solicitudId: 9),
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
          const AvisosPantalla(),
          dependencias: entorno.dependencias,
          tamano: tamano,
          escala: escala,
          envolverEnScaffold: false,
        );
        await esperar(tester);
        expect(find.text('Nuevas solicitudes'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'avisos_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('apagar las nuevas solicitudes se guarda', (tester) async {
      await montar(
        tester,
        const AvisosPantalla(),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      await tester.tap(find.byType(Switch).first);
      await esperar(tester);
      expect(
        entorno.almacenNegociacion.preferencias.nuevasSolicitudes,
        isFalse,
      );
    });

    testWidgets('elegir una zona se guarda', (tester) async {
      await montar(
        tester,
        const AvisosPantalla(),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      await tester.tap(find.widgetWithText(FilterChip, 'Valles'));
      await esperar(tester);
      expect(
        entorno.almacenNegociacion.preferencias.macrorregiones.map(
          (m) => m.etiqueta,
        ),
        ['Valles'],
      );
    });
  });
}

/// Un mercado sin ninguna solicitud abierta.
class _MercadoVacio implements MercadoRepositorio {
  @override
  Future<PaginaSolicitudes> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
    double? lat,
    double? lon,
  }) async => const PaginaSolicitudes(solicitudes: []);

  @override
  Future<List<ResumenZona>> resumenZonas(FiltrosMapa filtros) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
