// «Volver a publicar» (ADR 0037, ADR 0064 de la API): la app muestra el botón
// solo si el servidor lo dice (`acciones.puede_republicar`), llama a
// `POST /api/solicitudes/{id}/republicar` y traduce cada error a un mensaje.

import 'package:agroya/cliente/calificar/data/calificacion_demo.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/problema/data/problema_demo.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_red.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/republicar_solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_cubit.dart';
import 'package:agroya/cliente/solicitudes/presentation/tarjeta_solicitud.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

Solicitud _cancelada({bool puede = true, Object? enId}) =>
    MapeoSolicitud.solicitud({
      ...solicitudJson(id: 7, estado: 'cancelada'),
      'acciones': {
        'puede_republicar': puede,
        'puede_editar': false,
        'campos_editables': <String>[],
      },
      'republicada_en_id': enId,
    });

void main() {
  group('mapeo', () {
    test('lee acciones y los enlaces de republicación', () {
      final s = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 9, estado: 'abierta'),
        'acciones': {'puede_republicar': true},
        'republicada_de_id': 7,
      });
      expect(s.acciones.puedeRepublicar, isTrue);
      expect(s.republicadaDeId, '7');
      expect(s.republicadaEnId, isNull);
    });

    test('sin el bloque (servidor viejo) no se ofrece nada', () {
      final s = MapeoSolicitud.solicitud(
        solicitudJson(id: 7, estado: 'cancelada'),
      );
      expect(s.acciones.puedeRepublicar, isFalse);
    });
  });

  group('SolicitudesRed.republicar', () {
    test('POST sin cuerpo y devuelve la solicitud nueva', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/republicar',
        codigo: 201,
        cuerpo: {
          'solicitud': {
            ...solicitudJson(id: 12, estado: 'abierta'),
            'republicada_de_id': 7,
          },
        },
      );
      red.servidor.responder(
        'GET',
        '/api/solicitudes',
        cuerpo: {'solicitudes': <Object>[], 'paginas': 1},
      );
      final nueva = await SolicitudesRed(red.http, red.fuente).republicar('7');
      expect(nueva.id, '12');
      expect(nueva.estado, EstadoSolicitud.abierta);
      expect(nueva.republicadaDeId, '7');
      expect(
        red.servidor.de('POST', '/api/solicitudes/7/republicar').single.cuerpo,
        isNull,
      );
    });

    test('con publicar en falso lo envía', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/republicar',
        codigo: 201,
        cuerpo: {'solicitud': solicitudJson(id: 12, estado: 'borrador')},
      );
      red.servidor.responder(
        'GET',
        '/api/solicitudes',
        cuerpo: {'solicitudes': <Object>[], 'paginas': 1},
      );
      await SolicitudesRed(
        red.http,
        red.fuente,
      ).republicar('7', publicar: false);
      expect(
        red.servidor.de('POST', '/api/solicitudes/7/republicar').single.cuerpo,
        {'publicar': false},
      );
    });

    for (final (codigo, cuerpo, esperado) in [
      (
        409,
        {'codigo': 'estado_no_permite_republicar'},
        'republicarNoPermitido',
      ),
      (404, <String, Object>{}, 'republicarNoEncontrada'),
      (422, {'message': 'El terreno ya no existe.'}, 'republicarRegla'),
      (403, {'codigo': 'cuenta_no_aprobada'}, 'cuentaNoAprobada'),
    ]) {
      test('el $codigo se traduce a $esperado', () async {
        final red = EntornoRed();
        red.servidor.responder(
          'POST',
          '/api/solicitudes/7/republicar',
          codigo: codigo,
          cuerpo: cuerpo,
        );
        await expectLater(
          SolicitudesRed(red.http, red.fuente).republicar('7'),
          throwsA(
            isA<OperacionRechazada>().having(
              (e) => falloDeRepublicar(e).name,
              'fallo',
              esperado,
            ),
          ),
        );
      });
    }

    test('sin red es SinConexion', () {
      expect(falloDeRepublicar(const SinConexion()), FalloAccion.sinConexion);
    });
  });

  group('SolicitudDetalleCubit.republicar (demo)', () {
    late AlmacenDemoCliente almacen;
    late SolicitudDetalleCubit cubit;
    final ahora = DateTime(2026, 11, 23, 9);

    setUp(() {
      almacen = AlmacenDemoCliente(datos: DatosDemo(reloj: () => ahora));
      cubit = SolicitudDetalleCubit(
        solicitudes: SolicitudesDemo(almacen, latencia: Duration.zero),
        problemas: ProblemaDemo(almacen, latencia: Duration.zero),
        calificaciones: CalificacionDemo(almacen, latencia: Duration.zero),
        solicitudId: '4101',
      );
    });
    tearDown(() => cubit.close());

    Future<void> vaciar() => Future<void>.delayed(Duration.zero);

    test('una cancelada crea la copia y queda enlazada', () async {
      await vaciar();
      await cubit.cancelar('Cambió la fecha');
      await vaciar();
      expect(cubit.state.solicitud!.acciones.puedeRepublicar, isTrue);
      final nueva = await cubit.republicar();
      await vaciar();
      expect(nueva, isNotNull);
      expect(nueva!.estado, EstadoSolicitud.abierta);
      expect(nueva.republicadaDeId, '4101');
      expect(cubit.state.solicitud!.republicadaEnId, nueva.id);
      expect(cubit.state.solicitud!.acciones.puedeRepublicar, isFalse);
      expect(cubit.state.fallo, isNull);
    });

    test('una solicitud viva no se puede republicar (409)', () async {
      await vaciar();
      expect(cubit.state.solicitud!.acciones.puedeRepublicar, isFalse);
      expect(await cubit.republicar(), isNull);
      expect(cubit.state.fallo, FalloAccion.republicarNoPermitido);
      expect(cubit.state.enCurso, isFalse);
    });

    test('sin red falla y se puede reintentar', () async {
      await vaciar();
      await cubit.cancelar('x');
      await vaciar();
      almacen.sinRed = true;
      expect(await cubit.republicar(), isNull);
      expect(cubit.state.fallo, FalloAccion.sinConexion);
      almacen.sinRed = false;
      expect(await cubit.republicar(), isNotNull);
    });
  });

  group('TarjetaSolicitud', () {
    Future<int> abrir(WidgetTester tester, Solicitud s) async {
      var toques = 0;
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: TarjetaSolicitud(
                solicitud: s,
                onRepublicar: () => toques++,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final boton = find.byKey(const ValueKey('tarjeta-republicar'));
      if (boton.evaluate().isNotEmpty) await tester.tap(boton);
      return toques;
    }

    testWidgets('con puede_republicar muestra el botón y lo dispara', (
      tester,
    ) async {
      expect(await abrir(tester, _cancelada()), 1);
      expect(find.text('Volver a publicar'), findsOneWidget);
    });

    testWidgets('sin puede_republicar no hay botón', (tester) async {
      expect(await abrir(tester, _cancelada(puede: false)), 0);
      expect(find.text('Volver a publicar'), findsNothing);
    });
  });
}
