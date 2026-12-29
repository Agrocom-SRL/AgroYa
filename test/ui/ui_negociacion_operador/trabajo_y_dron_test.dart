// Un trabajo a la vez y el dron de la oferta (ADR 0070): la fila «Dron para
// este trabajo», el detalle bloqueado, el 409 `operador_con_trabajo` y la
// oferta que se retiró sola.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/fila_dato_solicitud.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/dron/data/drones_demo.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/data/negociacion_red.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/ofertar_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';
import 'ayudas.dart';

const _conTrabajo = OperacionRechazada(
  'x',
  codigo: 409,
  motivo: 'operador_con_trabajo',
);

/// Guarda el `dronId` con el que se ofertó y puede rechazar.
class _Mercado extends MercadoDemo {
  _Mercado(super.a, {this.falla});

  FallaMarketplace? falla;
  final drones = <String?>[];

  @override
  Future<OfertaNegociada> ofertar({
    required int solicitudId,
    required String uuidCliente,
    required TipoOferta tipo,
    Decimal? precioHa,
    String? nota,
    String? justificacionPrecio,
    String? dronId,
  }) {
    drones.add(dronId);
    if (falla != null) throw falla!;
    return super.ofertar(
      solicitudId: solicitudId,
      uuidCliente: uuidCliente,
      tipo: tipo,
      precioHa: precioHa,
      nota: nota,
      justificacionPrecio: justificacionPrecio,
      dronId: dronId,
    );
  }
}

class _Negociacion extends NegociacionDemo {
  _Negociacion(super.a);

  @override
  Future<OfertaNegociada> aceptar(int ofertaId) async => throw _conTrabajo;

  @override
  Future<OfertaNegociada> contraofertar(
    int ofertaId, {
    required Decimal precioHa,
    required String uuidCliente,
    String? nota,
    String? justificacionPrecio,
  }) async => throw _conTrabajo;
}

/// Solo el primer dron, o un fallo al leer.
class _Drones extends DronesDemo {
  _Drones(super.almacen, {this.falla = false});

  final bool falla;

  @override
  Stream<List<Dron>> observar() => falla
      ? Stream.error(const SinConexion())
      : super.observar().map((d) => d.take(1).toList());
}

class _ContratosSinRed extends ContratosDemo {
  _ContratosSinRed() : super(reloj: relojFijo);

  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async =>
      throw const SinConexion();
}

const _claveDron = ValueKey('oferta-dron');
const _claveAviso = ValueKey('aviso-trabajo-en-marcha');

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  late AlmacenNegociacionDemo almacen;
  setUp(() {
    almacen = AlmacenNegociacionDemo(
      reloj: relojFijo,
      latencia: Duration.zero,
      conTrabajoEnMarcha: true,
    );
    entorno = EntornoNegociacion();
  });

  Future<void> avanzar(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> abrir(
    WidgetTester tester,
    Widget pantalla, {
    ModoVisualCampo modo = ModoVisualCampo.claro,
    Size tamano = telefonoGrande,
    double escala = 1,
    MercadoRepositorio? mercado,
    NegociacionRepositorio? negociacion,
    DronesRepositorio? drones,
    ContratosRepositorio? contratos,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: entorno.dependencias.proveer(
            child: MultiRepositoryProvider(
              providers: [
                RepositoryProvider<MercadoRepositorio>.value(
                  value: mercado ?? MercadoDemo(almacen),
                ),
                RepositoryProvider<NegociacionRepositorio>.value(
                  value: negociacion ?? NegociacionDemo(almacen),
                ),
                RepositoryProvider<TrabajoEnMarchaRepositorio>.value(
                  value: TrabajoEnMarchaDemo(almacen),
                ),
                if (drones != null)
                  RepositoryProvider<DronesRepositorio>.value(value: drones),
                if (contratos != null)
                  RepositoryProvider<ContratosRepositorio>.value(
                    value: contratos,
                  ),
              ],
              child: child!,
            ),
          ),
        ),
        home: pantalla,
      ),
    );
    await avanzar(tester);
  }

  SolicitudAbierta solicitud(int id) =>
      almacen.solicitudes.firstWhere((s) => s.id == id);

  Widget detalle(int id) =>
      SolicitudAbiertaPantalla(solicitud: solicitud(id), reloj: relojFijo);

  AppLocalizations textos(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
    await tester.pump();
    await tester.tap(f);
    await avanzar(tester);
  }

  /// Baja por la negociación hasta la fila del dron.
  Future<void> hastaElDron(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byKey(_claveDron),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('negociacion-desplazable')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.byKey(_claveDron)),
      alignment: 0.5,
    );
    await avanzar(tester);
  }

  /// Baja hasta las filas «Superficie», «Obstáculos»...
  Future<void> hastaLosDatos(WidgetTester tester) async {
    // El detalle tiene dos listas; la negociación, una.
    final filas = find.byWidgetPredicate(
      (w) =>
          w is ListaDatosSolicitud &&
          (w.key == const ValueKey('detalle-que-pide') || w.key == null) &&
          w.filas.any((f) => f.etiqueta != 'Cómo llegar') &&
          w.filas.every((f) => !f.largo),
    );
    await tester.scrollUntilVisible(
      filas,
      200,
      scrollable: find
          .descendant(
            of: find.byWidgetPredicate(
              (w) =>
                  w.key == const ValueKey('detalle-desplazable') ||
                  w.key == const ValueKey('negociacion-desplazable'),
            ),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(tester.element(filas), alignment: 0.1);
    await avanzar(tester);
  }

  Future<void> abrirHojaAceptar(WidgetTester tester) =>
      tocar(tester, find.byKey(const ValueKey('detalle-aceptar')));

  group('contrato', () {
    Map<String, dynamic> j([Map<String, dynamic> extra = const {}]) => {
      'id': 1,
      'solicitud_id': 2,
      'uuid_cliente': 'u',
      ...extra,
    };

    test('sin los campos nuevos todo sigue como antes', () {
      expect(MapeoNegociacion.solicitud(j()).permitidaPorTrabajo, isTrue);
      expect(MapeoNegociacion.oferta(j()).noDisponible, isFalse);
      expect(MapeoNegociacion.trabajoEnMarcha(null), isNull);
    });

    test('lee puede_ofertar, no_disponible y trabajo_en_marcha', () {
      expect(
        MapeoNegociacion.solicitud(
          j({'puede_ofertar': false}),
        ).permitidaPorTrabajo,
        isFalse,
      );
      expect(
        MapeoNegociacion.oferta(j({'no_disponible': true})).noDisponible,
        isTrue,
      );
      final t = MapeoNegociacion.trabajoEnMarcha({
        'solicitud_id': 7,
        'inicio': '2026-01-20',
        'puede_ofertar_hasta': null,
      })!;
      expect(t.solicitudId, 7);
      expect(t.inicio, DateTime(2026, 1, 20));
      expect(t.puedeOfertarHasta, isNull);
    });

    test('la red envía dron_id solo si lo hay', () async {
      final e = EntornoRed();
      e.servidor.responder(
        'POST',
        '/api/solicitudes/2/ofertas',
        cuerpo: {'oferta': j()},
      );
      final mercado = MercadoRed(MarketplaceHttp(e.api));
      for (final dron in ['9', null]) {
        await mercado.ofertar(
          solicitudId: 2,
          uuidCliente: 'u',
          tipo: TipoOferta.aceptaPropuesta,
          dronId: dron,
        );
      }
      final enviados = e.servidor.de('POST', '/api/solicitudes/2/ofertas');
      expect((enviados.first.cuerpo! as Map)['dron_id'], 9);
      expect((enviados.last.cuerpo! as Map).containsKey('dron_id'), isFalse);
    });
  });

  group('409 operador_con_trabajo', () {
    test('al ofertar, contraofertar y aceptar dice lo mismo', () async {
      final l10n = lookupAppLocalizations(const Locale('es'));
      final ofertar = OfertarCubit(_Mercado(almacen, falla: _conTrabajo), l10n);
      await ofertar.ofertar(solicitudId: 3, tipo: TipoOferta.aceptaPropuesta);
      expect(ofertar.state.mensaje, l10n.operadorTrabajoEnMarchaAviso);

      final repo = _Negociacion(almacen);
      final mis = MisOfertasCubit(repo, l10n);
      await mis.cargar();
      final pendiente = mis.state.ofertas.firstWhere((o) => o.id == 501);
      await mis.aceptar(pendiente);
      expect(mis.state.aviso, l10n.operadorTrabajoEnMarchaAviso);
      await mis.contraofertar(pendiente, precioHa: Decimal.fromInt(123));
      expect(mis.state.aviso, l10n.operadorTrabajoEnMarchaAviso);

      for (final accion in <Future<void> Function(NegociacionCubit)>[
        (c) => c.aceptar(),
        (c) => c.enviar(),
      ]) {
        final negociacion = NegociacionCubit(
          MercadoDemo(almacen),
          repo,
          l10n,
          solicitudId: 4,
        );
        await negociacion.cargar();
        await accion(negociacion);
        expect(negociacion.state.mensaje, l10n.operadorTrabajoEnMarchaAviso);
      }
    });

    testWidgets('en el detalle se relee y queda el aviso', (tester) async {
      final mercado = _Mercado(almacen, falla: _conTrabajo);
      await abrir(tester, detalle(3), mercado: mercado);
      await abrirHojaAceptar(tester);
      await tocar(tester, find.byKey(const ValueKey('hoja-aceptar-enviar')));
      expect(
        find.text(textos(tester).operadorTrabajoEnMarchaAviso),
        findsOneWidget,
      );
    });
  });

  group('dron para este trabajo', () {
    testWidgets('el principal por defecto; se cambia en la hoja y se envía', (
      tester,
    ) async {
      final mercado = _Mercado(almacen);
      await abrir(tester, detalle(3), mercado: mercado);
      await abrirHojaAceptar(tester);
      final l10n = textos(tester);
      expect(find.text(l10n.operadorDronTrabajoTitulo), findsOneWidget);
      expect(find.text('DJI Agras T50'), findsOneWidget);
      await tocar(tester, find.byKey(_claveDron));
      expect(find.text(l10n.operadorDronTrabajoAyuda), findsOneWidget);
      await tocar(tester, find.text('DJI Agras T40').last);
      await tocar(tester, find.byKey(const ValueKey('hoja-aceptar-enviar')));
      expect(mercado.drones, ['dron-agras-t40']);
    });

    testWidgets('con un solo dron la fila informa y no se toca', (
      tester,
    ) async {
      await abrir(tester, detalle(3), drones: _Drones(AlmacenDemoProveedor()));
      await abrirHojaAceptar(tester);
      final l10n = textos(tester);
      expect(find.text('DJI Agras T50'), findsOneWidget);
      expect(find.text(l10n.operadorDronTrabajoCambiar), findsNothing);
      await tocar(tester, find.byKey(_claveDron));
      expect(find.text(l10n.operadorDronTrabajoAyuda), findsNothing);
    });

    testWidgets('sin red para leer los drones se oferta como antes', (
      tester,
    ) async {
      final mercado = _Mercado(almacen);
      await abrir(
        tester,
        detalle(3),
        mercado: mercado,
        drones: _Drones(AlmacenDemoProveedor(), falla: true),
      );
      await abrirHojaAceptar(tester);
      expect(find.byKey(_claveDron), findsNothing);
      await tocar(tester, find.byKey(const ValueKey('hoja-aceptar-enviar')));
      expect(mercado.drones, [null]);
    });

    testWidgets('en la negociación, la oferta nueva lleva el dron', (
      tester,
    ) async {
      final mercado = _Mercado(almacen);
      await abrir(
        tester,
        NegociacionPantalla(solicitudId: 3, solicitud: solicitud(3)),
        mercado: mercado,
      );
      await hastaElDron(tester);
      await tocar(tester, find.byKey(const ValueKey('negociacion-aceptar')));
      expect(mercado.drones, ['dron-agras-t50']);
    });
  });

  group('trabajo en marcha', () {
    testWidgets('reemplaza las dos acciones y da la fecha del servidor', (
      tester,
    ) async {
      await abrir(tester, detalle(6));
      final l10n = textos(tester);
      expect(find.byKey(const ValueKey('detalle-ofertar')), findsNothing);
      expect(find.byKey(const ValueKey('detalle-aceptar')), findsNothing);
      expect(
        find.text(
          '${l10n.operadorTrabajoEnMarchaAviso} '
          '${l10n.operadorTrabajoEnMarchaHasta('24 nov 2026')}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('sin fecha no la inventa', (tester) async {
      almacen.trabajoEnMarcha = const TrabajoEnMarcha(solicitudId: 10);
      await abrir(tester, detalle(6));
      expect(
        find.text(textos(tester).operadorTrabajoEnMarchaAviso),
        findsOneWidget,
      );
    });

    testWidgets('sin red el aviso queda y «Ver mi trabajo» lo dice', (
      tester,
    ) async {
      await abrir(tester, detalle(6), contratos: _ContratosSinRed());
      await tocar(tester, find.byKey(const ValueKey('ver-mi-trabajo')));
      expect(
        find.text(textos(tester).operadorTrabajoEnMarchaNoAbre),
        findsOneWidget,
      );
      expect(find.byKey(_claveAviso), findsOneWidget);
    });

    testWidgets('«Ver mi trabajo» abre el trabajo', (tester) async {
      await abrir(tester, detalle(6));
      await tocar(tester, find.byKey(const ValueKey('ver-mi-trabajo')));
      expect(find.byType(ContratoPantalla), findsOneWidget);
    });

    testWidgets('una negociación nueva tampoco deja ofertar', (tester) async {
      await abrir(tester, const NegociacionPantalla(solicitudId: 6));
      expect(find.byKey(_claveAviso), findsOneWidget);
      expect(find.byKey(const ValueKey('negociacion-enviar')), findsNothing);
      expect(find.byKey(const ValueKey('negociacion-aceptar')), findsNothing);
    });
  });

  testWidgets('Mis ofertas dice que se retiró al cerrar otro trato', (
    tester,
  ) async {
    await abrir(tester, const Scaffold(body: MisOfertasPantalla()));
    await tocar(tester, find.byKey(const ValueKey('ofertas-filtro-cerradas')));
    expect(
      find.text(textos(tester).operadorOfertaRetiradaPorOtroTrato),
      findsOneWidget,
    );
  });

  group('goldens y letra grande', () {
    final pantallas =
        <String, (Widget Function(), Future<void> Function(WidgetTester))>{
          'trabajo_bloqueado': (() => detalle(6), (_) async {}),
          'trabajo_dron_aceptar': (() => detalle(3), abrirHojaAceptar),
          'trabajo_dron_hoja': (
            () => detalle(3),
            (t) async {
              await abrirHojaAceptar(t);
              await tocar(t, find.byKey(_claveDron));
            },
          ),
          'trabajo_dron_negociacion': (
            () => NegociacionPantalla(solicitudId: 3, solicitud: solicitud(3)),
            hastaElDron,
          ),
          'trabajo_datos_detalle': (() => detalle(3), hastaLosDatos),
          'trabajo_datos_negociacion': (
            () => NegociacionPantalla(solicitudId: 3, solicitud: solicitud(3)),
            hastaLosDatos,
          ),
          'trabajo_retirada': (
            () => const Scaffold(body: MisOfertasPantalla()),
            (t) =>
                tocar(t, find.byKey(const ValueKey('ofertas-filtro-cerradas'))),
          ),
        };
    for (final MapEntry(key: nombre, value: (crear, preparar))
        in pantallas.entries) {
      for (final (modo, tamano, escala) in [
        (ModoVisualCampo.claro, telefonoChico, 1.0),
        (ModoVisualCampo.claro, telefonoGrande, 1.0),
        (ModoVisualCampo.oscuro, telefonoChico, 1.0),
        (ModoVisualCampo.oscuro, telefonoGrande, 1.0),
        (ModoVisualCampo.claro, telefonoChico, 2.0),
      ]) {
        final archivo = '${nombre}_${modo.name}_${sufijo(tamano, escala)}';
        testWidgets(archivo, (tester) async {
          await abrir(
            tester,
            crear(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await preparar(tester);
          expect(tester.takeException(), isNull);
          await decodificarImagenes(tester);
          await golden(tester, archivo);
        });
      }
    }
  });
}
