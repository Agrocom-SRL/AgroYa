// «Preguntar por este precio» en el comparador del cliente: el botón solo
// aparece si el servidor dice que la negociación está «En conversación», abre
// el chat de la solicitud con la oferta citada como texto editable, y la
// pantalla se refresca sola cuando llega un aviso de esa solicitud. Sin
// `pumpAndSettle`: la lista tiene temporizadores y esqueletos.

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_demo.dart';
import 'package:agroya/cliente/ofertas/domain/comparador_ofertas.dart';
import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_pantalla.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_preguntar_precio.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';

import '../../ui/ui_negociacion_cliente/ayudas.dart';

/// Las ofertas del demo, con [conversando] marcadas como «En conversación».
class _OfertasConversando implements OfertasRepositorio {
  _OfertasConversando(this._demo, this.conversando);

  final OfertasDemo _demo;
  final Set<String> conversando;
  int lecturas = 0;

  OfertaRecibida _marcar(OfertaRecibida o) => OfertaRecibida(
    id: o.id,
    solicitudId: o.solicitudId,
    numero: o.numero,
    autor: o.autor,
    precioHa: o.precioHa,
    montoEstimado: o.montoEstimado,
    estado: o.estado,
    proveedor: o.proveedor,
    esDefinitiva: o.esDefinitiva,
    aceptaPropuesta: o.aceptaPropuesta,
    puedeConversar: conversando.contains(o.id),
    nota: o.nota,
    justificacionPrecio: o.justificacionPrecio,
    venceEn: o.venceEn,
    creadaEn: o.creadaEn,
    ronda: o.ronda,
  );

  @override
  Future<List<OfertaRecibida>> deLaSolicitud(
    String solicitudId, {
    FiltrosOfertas filtros = const FiltrosOfertas(),
  }) async {
    lecturas++;
    final todas = await _demo.deLaSolicitud(solicitudId, filtros: filtros);
    return [for (final o in todas) _marcar(o)];
  }

  @override
  Future<void> aceptar(String ofertaId) => _demo.aceptar(ofertaId);

  @override
  Future<void> contraofertar(
    String ofertaId, {
    required Decimal precioHa,
    required String claveIdempotencia,
    String? nota,
    String? justificacionPrecio,
  }) => _demo.contraofertar(
    ofertaId,
    precioHa: precioHa,
    claveIdempotencia: claveIdempotencia,
    nota: nota,
    justificacionPrecio: justificacionPrecio,
  );

  @override
  Future<void> rechazar(String ofertaId) => _demo.rechazar(ofertaId);
}

Widget _ofertas({BusDeCambios? puente}) {
  final pantalla = OfertasPantalla(
    solicitudId: '4101',
    reloj: () => ahoraDePrueba,
  );
  return puente == null
      ? pantalla
      : RepositoryProvider<BusDeCambios>.value(value: puente, child: pantalla);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentes);

  group('lo que dice el servidor', () {
    Map<String, dynamic> json({Object? negociacion}) => {
      'id': 9,
      'solicitud_id': 4101,
      'numero': 1,
      'autor': 'proveedor',
      'tipo': 'contraoferta',
      'precio_ha': '100',
      'monto_estimado': '12000',
      'estado': 'vigente',
      'proveedor': {'nombre': 'Operador'},
      'negociacion': ?negociacion,
    };

    test('solo «en_conversacion» permite conversar', () {
      bool lee(Object? n) =>
          MapeoSolicitud.oferta(json(negociacion: n)).puedeConversar;

      expect(lee({'estado': 'en_conversacion'}), isTrue);
      expect(lee({'estado': 'en_bandeja'}), isFalse);
      expect(lee({'estado': 'en_cola'}), isFalse);
      expect(lee({'estado': 'rechazada'}), isFalse);
      expect(lee(null), isFalse);
      expect(lee('en_conversacion'), isFalse);
    });
  });

  group('la cita', () {
    final l10n = AppLocalizationsEs();

    test('lleva el precio por hectárea y deja lugar para escribir', () {
      final texto = CitaDeOferta.texto(l10n, precioHa: Decimal.parse('118'));
      expect(texto, 'Sobre el precio de Bs 118 por hectárea:\n\n');
    });

    test('suma el «¿Por qué este precio?» si lo hay', () {
      final texto = CitaDeOferta.texto(
        l10n,
        precioHa: Decimal.parse('118.50'),
        justificacion: '  Incluye el traslado.  ',
      );
      expect(
        texto,
        'Sobre el precio de Bs 118,50 por hectárea:\n«Incluye el traslado.»\n\n',
      );
    });

    test('una nota en blanco no se cita', () {
      final texto = CitaDeOferta.texto(
        l10n,
        precioHa: Decimal.parse('90'),
        justificacion: '   ',
      );
      expect(texto, isNot(contains('«')));
    });
  });

  group('el botón en la tarjeta', () {
    late _OfertasConversando repo;
    late AlmacenDemoCliente almacen;

    Future<void> abrir(
      WidgetTester tester,
      Set<String> conversando, {
      BusDeCambios? puente,
    }) async {
      almacen = almacenDePrueba();
      repo = _OfertasConversando(
        OfertasDemo(almacen, latencia: Duration.zero),
        conversando,
      );
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: _ofertas(puente: puente),
        dependencias: dependenciasDePrueba(almacen, ofertas: repo),
        variante: Variante.base,
      );
      await asentar(tester);
    }

    Future<void> desplegar(WidgetTester tester, String id) async {
      final ver = find.byKey(ValueKey('ver-oferta-$id'));
      if (ver.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          ver,
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(ver);
      await tester.tap(ver);
      await asentar(tester);
    }

    testWidgets('no aparece si el servidor no dice «En conversación»', (
      tester,
    ) async {
      await abrir(tester, {});
      await desplegar(tester, 'of-4101-c');
      expect(find.text('Preguntar por este precio'), findsNothing);
      expect(find.byType(BotonPreguntarPrecio), findsNothing);
    });

    testWidgets('aparece solo en la oferta que está en conversación', (
      tester,
    ) async {
      await abrir(tester, {'of-4101-c'});
      await desplegar(tester, 'of-4101-c');
      expect(
        find.byKey(const ValueKey('preguntar-precio-of-4101-c')),
        findsOneWidget,
      );
      expect(find.byType(BotonPreguntarPrecio), findsOneWidget);
    });

    testWidgets(
      'abre el chat con la oferta citada, sin enviar nada y con el alias',
      (tester) async {
        await abrir(tester, {'of-4101-c'});
        final mensajes = almacen.mensajesDe('4101').length;
        await desplegar(tester, 'of-4101-c');
        final boton = find.byKey(const ValueKey('preguntar-precio-of-4101-c'));
        await tester.ensureVisible(boton);
        await tester.tap(boton);
        await asentar(tester);

        final campo = tester.widget<TextField>(find.byType(TextField));
        expect(campo.controller!.text, startsWith('Sobre el precio de Bs '));
        expect(campo.controller!.text, contains('por hectárea:'));
        // El operador sigue anónimo: la cabecera usa el alias, no su nombre.
        expect(find.textContaining('Operador '), findsWidgets);
        // No se envió nada: la cita es solo un borrador.
        expect(almacen.mensajesDe('4101'), hasLength(mensajes));
      },
    );
  });

  group('goldens', () {
    for (final (nombre, tamano) in [
      // Ancho de teléfono chico con el alto suficiente para ver la tarjeta.
      ('360x800', Size(360, 800)),
      ('412x915', Variante.amplio),
    ]) {
      testWidgets(
        'tarjeta en conversación con «Preguntar por este precio» · $nombre',
        skip: saltarGolden,
        (tester) async {
          final almacen = almacenDePrueba();
          final repo = _OfertasConversando(
            OfertasDemo(almacen, latencia: Duration.zero),
            {'of-4101-c'},
          );
          await montar(
            tester,
            flavor: Flavor.cliente,
            pantalla: _ofertas(),
            dependencias: dependenciasDePrueba(almacen, ofertas: repo),
            variante: Variante(ModoVisualCampo.claro, tamano, 1),
          );
          await asentar(tester, veces: 4);
          // El desplazable de la lista, no uno de los que van dentro de las
          // tarjetas.
          final lista = find
              .descendant(
                of: find.byType(RefreshIndicator),
                matching: find.byType(Scrollable),
              )
              .first;
          final ver = find.byKey(const ValueKey('ver-oferta-of-4101-c'));
          final preguntar = find.byKey(
            const ValueKey('preguntar-precio-of-4101-c'),
          );
          // La lista arma sus tarjetas a medida que se ven.
          if (ver.evaluate().isEmpty) {
            await tester.scrollUntilVisible(ver, 200, scrollable: lista);
          }
          await tester.ensureVisible(ver);
          // Baja un poco la lista para que la cabecera no tape el botón.
          await tester.drag(lista, const Offset(0, 150));
          await asentar(tester);
          await tester.tap(ver);
          await asentar(tester);
          for (var i = 0; i < 8 && preguntar.evaluate().isEmpty; i++) {
            await tester.drag(lista, const Offset(0, -200));
            await asentar(tester);
          }
          expect(preguntar, findsOneWidget);
          await tester.ensureVisible(preguntar);
          await asentar(tester, veces: 2);
          await esperarGolden(tester, 'preguntar_precio_claro_$nombre.png');
        },
      );
    }
  });

  group('en vivo', () {
    testWidgets(
      'un aviso de esta solicitud vuelve a leer las ofertas, y de otra no',
      (tester) async {
        final puente = BusDeCambios();
        addTearDown(puente.cerrar);
        final almacen = almacenDePrueba();
        final repo = _OfertasConversando(
          OfertasDemo(almacen, latencia: Duration.zero),
          {},
        );
        await montar(
          tester,
          flavor: Flavor.cliente,
          pantalla: _ofertas(puente: puente),
          dependencias: dependenciasDePrueba(almacen, ofertas: repo),
          variante: Variante.base,
        );
        await asentar(tester);

        expect(puente.negociacionAbierta.value, 4101);
        final antes = repo.lecturas;

        puente.publicarCambio(999, fuente: FuenteDeCambio.consulta);
        await asentar(tester, veces: 2);
        expect(repo.lecturas, antes);

        puente.publicarCambio(4101, fuente: FuenteDeCambio.consulta);
        // Pasa el antirrebote de 300 ms de la suscripción.
        await asentar(tester, veces: 5);
        expect(repo.lecturas, antes + 1);

        // Al salir de la pantalla ya no está marcada como abierta.
        await tester.pumpWidget(const SizedBox());
        expect(puente.negociacionAbierta.value, isNull);
      },
    );
  });
}
