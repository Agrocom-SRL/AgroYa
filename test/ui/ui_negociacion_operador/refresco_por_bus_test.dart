// El operador se refresca por el bus de cambios: Mis ofertas, Mis trabajos y
// las solicitudes abiertas recargan ante un cambio (sin bus no falla); el
// detalle para ofertar pasa al trabajo o a «ya no disponible» si la
// solicitud deja de estar abierta; y el estado «ya no disponible» se lee
// completo en los dos anchos de teléfono.

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/estado_ya_no_disponible.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _OfertasContadas extends NegociacionDemo {
  _OfertasContadas(super.almacen);
  int lecturas = 0;

  @override
  Future<PaginaDe<OfertaNegociada>> misOfertasPagina({Object? desde}) {
    lecturas++;
    return super.misOfertasPagina(desde: desde);
  }
}

class _TrabajosContados extends ContratosDemo {
  _TrabajosContados() : super(reloj: relojFijo);
  int lecturas = 0;

  @override
  Future<List<Contrato>> listar() {
    lecturas++;
    return super.listar();
  }
}

class _MercadoContado extends MercadoDemo {
  _MercadoContado(super.almacen);
  int lecturas = 0;
  bool ausente = false;

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
  }) {
    lecturas++;
    return super.solicitudes(filtros, cursor: cursor);
  }

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) {
    if (ausente) {
      throw const OperacionRechazada('No encontrada', codigo: 404);
    }
    return super.detalle(solicitudId);
  }
}

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  late BusDeCambios bus;
  setUp(() {
    entorno = EntornoNegociacion();
    bus = BusDeCambios();
  });
  tearDown(() => bus.cerrar());

  List<Widget Function(Widget)> conBus() => [
    (w) => RepositoryProvider<BusDeCambios>.value(value: bus, child: w),
  ];

  Future<void> cambio(WidgetTester tester) async {
    bus.publicarCambio(7, fuente: FuenteDeCambio.consulta);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('Mis ofertas recarga ante un cambio del bus y sin bus no falla', (
    tester,
  ) async {
    final repo = _OfertasContadas(entorno.almacenNegociacion);
    Widget con(Widget w) =>
        RepositoryProvider<NegociacionRepositorio>.value(value: repo, child: w);
    await montar(
      tester,
      const MisOfertasPantalla(),
      dependencias: entorno.dependencias,
      envoltorios: [con, ...conBus()],
    );
    final antes = repo.lecturas;
    await cambio(tester);
    expect(repo.lecturas, greaterThan(antes));
    expect(tester.takeException(), isNull);

    await montar(
      tester,
      const MisOfertasPantalla(),
      dependencias: entorno.dependencias,
      envoltorios: [con],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Mis trabajos recarga ante un cambio del bus y sin bus no falla',
    (tester) async {
      final repo = _TrabajosContados();
      final propio = EntornoNegociacion(contratos: repo);
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: propio.dependencias,
        envoltorios: conBus(),
      );
      final antes = repo.lecturas;
      await cambio(tester);
      expect(repo.lecturas, greaterThan(antes));

      final sin = _TrabajosContados();
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: EntornoNegociacion(contratos: sin).dependencias,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Solicitudes abiertas recarga ante un cambio del bus', (
    tester,
  ) async {
    final repo = _MercadoContado(entorno.almacenNegociacion);
    await montar(
      tester,
      MapaSolicitudesPantalla(reloj: relojFijo),
      dependencias: entorno.dependencias,
      envoltorios: [
        (w) =>
            RepositoryProvider<MercadoRepositorio>.value(value: repo, child: w),
        ...conBus(),
      ],
    );
    final antes = repo.lecturas;
    await cambio(tester);
    expect(repo.lecturas, greaterThan(antes));
    expect(tester.takeException(), isNull);
  });

  group('Detalle para ofertar', () {
    Future<_MercadoContado> abrir(WidgetTester tester, int id) async {
      final repo = _MercadoContado(entorno.almacenNegociacion);
      final solicitud = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == id,
      );
      await montar(
        tester,
        SolicitudAbiertaPantalla(solicitud: solicitud, reloj: relojFijo),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        envoltorios: [
          (w) => RepositoryProvider<MercadoRepositorio>.value(
            value: repo,
            child: w,
          ),
          ...conBus(),
        ],
      );
      return repo;
    }

    testWidgets('404 y no es un trabajo suyo: ya no disponible', (
      tester,
    ) async {
      final repo = await abrir(tester, 1);
      repo.ausente = true;
      bus.publicarCambio(1, fuente: FuenteDeCambio.socket);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(EstadoYaNoDisponible), findsOneWidget);
    });

    testWidgets('sin bus no falla', (tester) async {
      final solicitud = entorno.almacenNegociacion.solicitudes.first;
      await montar(
        tester,
        SolicitudAbiertaPantalla(solicitud: solicitud, reloj: relojFijo),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Estado «ya no disponible»', () {
    for (final (tamano, escala) in matriz) {
      testWidgets('se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await montar(
          tester,
          const EstadoYaNoDisponible(),
          dependencias: entorno.dependencias,
          tamano: tamano,
          escala: escala,
        );
        expect(find.text('Esta solicitud ya no está disponible'), findsOne);
        expect(find.text('Volver'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(
          tester,
          'negociacion-ya-no-disponible_${sufijo(tamano, escala)}',
        );
      });
    }
  });
}
