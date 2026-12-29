// El aviso «Trabajo terminado / rescindido, Calificar» del operador: sale una
// vez por trabajo cuando el bus avisa de un cambio con la app abierta y el
// servidor deja calificar al cliente; no sale si no puede, si se está mirando
// ese trabajo ni en el arranque. Sin servidor: dobles en memoria.

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_host.dart';

class _Contratos implements ContratosRepositorio {
  Contrato? trabajo;
  int lecturas = 0;

  @override
  Future<void> finalizar(int solicitudId) async {}

  @override
  Future<List<Contrato>> listar() async => [?trabajo];

  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async {
    lecturas++;
    return trabajo;
  }
}

class _Avisos implements AvisosRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Mercado implements MercadoRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bandeja implements BandejaRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Vistas implements SolicitudesVistasStore {
  @override
  Future<Set<int>?> leer() async => null;
  @override
  Future<void> guardar(Set<int> ids) async {}
}

Contrato _contrato({
  EstadoContrato estado = EstadoContrato.finalizado,
  bool puede = true,
}) => Contrato(
  id: 7,
  estado: estado,
  hectareas: Decimal.parse('10'),
  contactoNombre: 'Lote El Trigal',
  puedeCalificarCliente: puede,
);

void main() {
  late BusDeCambios bus;
  late _Contratos contratos;
  late AlertasEnVivoCubit cubit;

  Future<void> iniciar({bool revisar = true}) async {
    cubit = AlertasEnVivoCubit(
      cuenta: CuentaProveedorDemo(
        estado: const EstadoCuentaProveedor(
          proveedorId: 1,
          aprobacion: EstadoAprobacion.aprobado,
          documentosFaltantes: [],
          aptoParaOfertas: true,
          // Ocupado: no mira solicitudes nuevas, que aquí no importan.
          disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.ocupado),
          disponibilidadProveedor: EstadoDisponibilidad(
            valor: Disponibilidad.disponible,
          ),
        ),
      ),
      preferencias: _Avisos(),
      mercado: _Mercado(),
      bandeja: _Bandeja(),
      vistas: _Vistas(),
      puente: bus,
      contratos: contratos,
    );
    if (revisar) await cubit.revisar();
  }

  Future<void> cambio(FuenteDeCambio fuente) async {
    bus.publicarCambio(7, fuente: fuente);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    bus = BusDeCambios();
    contratos = _Contratos()..trabajo = _contrato();
  });

  tearDown(() async {
    await cubit.close();
    bus.cerrar();
  });

  group('cuándo avisa', () {
    test(
      'socket avisa; push y consulta del mismo trabajo no repiten',
      () async {
        await iniciar();
        await cambio(FuenteDeCambio.socket);
        final aviso = cubit.state.porCalificar!;
        expect(aviso.solicitudId, 7);
        expect(aviso.rescindido, isFalse);
        expect(aviso.nombre, 'Lote El Trigal');

        await cambio(FuenteDeCambio.push);
        await cambio(FuenteDeCambio.consulta);
        expect(contratos.lecturas, 1);
        cubit.descartarPorCalificar();
        await cambio(FuenteDeCambio.consulta);
        expect(cubit.state.porCalificar, isNull);
      },
    );

    test('un trabajo rescindido lo dice', () async {
      contratos.trabajo = _contrato(estado: EstadoContrato.rescindido);
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar?.rescindido, isTrue);
    });

    test('no avisa si el servidor no deja calificar', () async {
      contratos.trabajo = _contrato(puede: false);
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
    });

    test('no avisa si el trabajo sigue en marcha', () async {
      contratos.trabajo = _contrato(estado: EstadoContrato.enCurso);
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
    });

    test('no avisa si se está mirando ese trabajo', () async {
      await iniciar();
      bus.abrirTrabajo(7);
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
      expect(contratos.lecturas, 0);
    });

    test('no avisa en el arranque en frío', () async {
      await iniciar(revisar: false);
      await cambio(FuenteDeCambio.consulta);
      expect(cubit.state.porCalificar, isNull);
    });
  });

  group('el aviso en pantalla', () {
    Future<void> montar(
      WidgetTester tester, {
      double escala = 1,
      List<PorCalificar>? abiertos,
    }) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(escala)),
            child: child!,
          ),
          home: Scaffold(
            body: AlertasEnVivoHost(
              cubit: cubit,
              alVerSolicitud: (_) {},
              alVerLista: () {},
              alVerAviso: (_) {},
              alCalificar: (a) => abiertos?.add(a),
              child: const Center(child: Text('mapa')),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> publicar(WidgetTester tester) async {
      bus.publicarCambio(7, fuente: FuenteDeCambio.socket);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('«Calificar» abre la calificación de ese trabajo', (
      tester,
    ) async {
      final abiertos = <PorCalificar>[];
      await iniciar();
      await montar(tester, abiertos: abiertos);
      await publicar(tester);

      expect(find.text('Trabajo terminado'), findsOneWidget);
      final boton = find.byKey(const ValueKey('aviso-calificar'));
      expect(tester.getSize(boton).height, greaterThanOrEqualTo(56));
      await tester.tap(boton);
      await tester.pump();
      expect(abiertos.single.solicitudId, 7);
      expect(find.byKey(const ValueKey('aviso-calificar')), findsNothing);
    });

    testWidgets('con el texto al doble en 360 x 640 no se corta', (
      tester,
    ) async {
      await iniciar();
      await montar(tester, escala: 2);
      await publicar(tester);
      expect(find.byKey(const ValueKey('aviso-calificar')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 10));
    });
  });
}
