// «Preguntar por este precio» en la negociación del operador y su refresco en
// vivo: el botón solo aparece si el servidor dice «En conversación» (nunca
// muestra posición en la cola ni datos de otros), abre el chat con el precio
// del cliente citado como texto editable, y la pantalla se vuelve a leer sola
// cuando llega un aviso de esa solicitud sin volver a la carga ni perder el
// precio que el operador estaba escribiendo.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/estado_cola_oferta.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_preguntar_precio.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

/// La fila del demo con el estado de la cola que diga el servidor.
SolicitudAbierta _con(SolicitudAbierta s, EstadoColaOferta? cola) =>
    SolicitudAbierta(
      id: s.id,
      centro: s.centro,
      hectareas: s.hectareas,
      precioHaPropuesto: s.precioHaPropuesto,
      ofertasVigentes: s.ofertasVigentes,
      lugar: s.lugar,
      macrorregion: s.macrorregion,
      cultivo: s.cultivo,
      tipoAplicacion: s.tipoAplicacion,
      ventanaDesde: s.ventanaDesde,
      ventanaHasta: s.ventanaHasta,
      miNegociacion: s.miNegociacion,
      estadoCola: cola,
      venceEn: s.venceEn,
      productoIndicado: s.productoIndicado,
      aportaProducto: s.aportaProducto,
      terreno: s.terreno,
    );

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('lo que dice el servidor', () {
    Map<String, dynamic> json(Object? miNegociacion) => {
      'id': 4,
      'hectareas_solicitadas': '100',
      'precio_ha_propuesto': '125',
      'mi_negociacion': ?miNegociacion,
    };

    test('mi_negociacion llega como código o como objeto con estado', () {
      for (final dato in <Object>[
        'en_conversacion',
        {'estado': 'en_conversacion'},
      ]) {
        final s = MapeoNegociacion.solicitud(json(dato));
        expect(s.estadoCola, EstadoColaOferta.enConversacion);
        expect(s.estadoCola!.permiteConversar, isTrue);
        // Una negociación en conversación es una oferta mía vigente.
        expect(s.miNegociacion, MiNegociacion.vigente);
      }
    });

    test('solo «en_conversacion» permite conversar', () {
      bool permite(Object? dato) =>
          MapeoNegociacion.solicitud(json(dato)).estadoCola?.permiteConversar ??
          false;

      expect(permite('en_cola'), isFalse);
      expect(permite('en_bandeja'), isFalse);
      expect(permite('cerrada'), isFalse);
      expect(permite(null), isFalse);
      expect(
        MapeoNegociacion.solicitud(json('en_cola')).estadoCola,
        EstadoColaOferta.enCola,
      );
      expect(
        MapeoNegociacion.solicitud(json('en_bandeja')).miNegociacion,
        MiNegociacion.vigente,
      );
    });
  });

  group('el botón', () {
    Future<void> abrir(
      WidgetTester tester,
      EstadoColaOferta? cola, {
      BusDeCambios? puente,
      Size tamano = telefonoGrande,
    }) async {
      final fila = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 4,
      );
      await montar(
        tester,
        NegociacionPantalla(solicitudId: 4, solicitud: _con(fila, cola)),
        dependencias: entorno.dependencias,
        tamano: tamano,
        envolverEnScaffold: false,
        envoltorios: [
          if (puente != null)
            (home) => RepositoryProvider<BusDeCambios>.value(
              value: puente,
              child: home,
            ),
        ],
      );
      await esperar(tester);
    }

    testWidgets('no aparece si el servidor no dice «En conversación»', (
      tester,
    ) async {
      for (final cola in <EstadoColaOferta?>[
        null,
        EstadoColaOferta.enCola,
        EstadoColaOferta.laEstaViendo,
      ]) {
        await abrir(tester, cola);
        expect(
          find.byType(BotonPreguntarPrecio),
          findsNothing,
          reason: '$cola',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    for (final (tamano, nombre) in [
      (telefonoChico, '360x640'),
      (telefonoGrande, '412x915'),
    ]) {
      testWidgets('aparece con «En conversación» · $nombre', (tester) async {
        await abrir(tester, EstadoColaOferta.enConversacion, tamano: tamano);
        expect(
          find.byKey(const ValueKey('negociacion-preguntar-precio')),
          findsOneWidget,
        );
        expect(find.text('Preguntar por este precio'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(tester, 'negociacion_preguntar_precio_$nombre');
      });
    }

    testWidgets('abre el chat con el precio del cliente citado', (
      tester,
    ) async {
      await abrir(tester, EstadoColaOferta.enConversacion);
      await tester.tap(
        find.byKey(const ValueKey('negociacion-preguntar-precio')),
      );
      await esperar(tester);

      final campo = tester.widget<TextField>(
        find.descendant(
          of: find.byType(ChatConClientePantalla),
          matching: find.byType(TextField),
        ),
      );
      // La última oferta del cliente en la solicitud 4 es de Bs 122.
      expect(
        campo.controller!.text,
        startsWith('Sobre el precio de Bs 122 por hectárea:'),
      );
    });
  });

  group('refresco en vivo', () {
    testWidgets('un aviso de esta solicitud relee sin volver a la carga', (
      tester,
    ) async {
      final puente = BusDeCambios();
      addTearDown(puente.cerrar);
      final fila = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 4,
      );
      await montar(
        tester,
        NegociacionPantalla(solicitudId: 4, solicitud: fila),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        envoltorios: [
          (home) => RepositoryProvider<BusDeCambios>.value(
            value: puente,
            child: home,
          ),
        ],
      );
      await esperar(tester);
      expect(puente.negociacionAbierta.value, 4);
      expect(
        find.byKey(const ValueKey('negociacion-desplazable')),
        findsOneWidget,
      );

      puente.publicarCambio(4, fuente: FuenteDeCambio.consulta);
      await tester.pump();
      // Sin parpadeo: la lista sigue en pantalla mientras relee.
      expect(
        find.byKey(const ValueKey('negociacion-desplazable')),
        findsOneWidget,
      );
      await esperar(tester);
      expect(
        find.byKey(const ValueKey('negociacion-desplazable')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      expect(puente.negociacionAbierta.value, isNull);
    });
  });

  group('NegociacionCubit.refrescar', () {
    late _MercadoCambiante mercado;
    late NegociacionCubit cubit;
    late List<FaseNegociacion> fases;

    setUp(() async {
      final fila = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 4,
      );
      mercado = _MercadoCambiante(fila);
      cubit = NegociacionCubit(
        mercado,
        NegociacionDemo(entorno.almacenNegociacion),
        AppLocalizationsEs(),
        solicitudId: 4,
      );
      await cubit.cargar();
      fases = [];
      cubit.stream.listen((e) => fases.add(e.fase));
    });

    tearDown(() => cubit.close());

    test('relee la solicitud y toma lo nuevo del servidor', () async {
      expect(cubit.state.solicitud!.estadoCola, isNull);
      mercado.actual = _con(mercado.actual, EstadoColaOferta.enConversacion);
      await cubit.refrescar();
      expect(
        cubit.state.solicitud!.estadoCola,
        EstadoColaOferta.enConversacion,
      );
      expect(fases, isNot(contains(FaseNegociacion.cargando)));
    });

    test(
      'sigue el precio del cliente mientras el operador no lo movió',
      () async {
        final antes = cubit.state.precio;
        await cubit.refrescar();
        expect(cubit.state.precio, antes);

        cubit.cambiarPrecio(antes + 7);
        await cubit.refrescar();
        expect(cubit.state.precio, antes + 7);
      },
    );

    test('sin red conserva la pantalla como estaba', () async {
      mercado.falla = const SinConexion();
      await cubit.refrescar();
      expect(cubit.state.fase, FaseNegociacion.lista);
      expect(fases, isNot(contains(FaseNegociacion.sinRed)));
    });
  });
}

/// El mercado con la fila que el servidor entrega hoy; `falla` simula perder
/// la red.
class _MercadoCambiante implements MercadoRepositorio {
  _MercadoCambiante(this.actual);

  SolicitudAbierta actual;
  Object? falla;

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async {
    final f = falla;
    if (f != null) throw f;
    return actual;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
