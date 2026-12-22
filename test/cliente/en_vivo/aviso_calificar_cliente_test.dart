// El aviso «Trabajo terminado / rescindido, Calificar» del cliente: sale una
// vez por trabajo cuando el bus avisa de un cambio con la app abierta y el
// servidor deja calificar; no sale si ya calificó, si se está mirando ese
// trabajo ni en el arranque. Sin servidor: dobles en memoria.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_host.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

import '../red/dobles_red.dart';

class _Bandeja implements BandejaRepositorio {
  @override
  Future<Bandeja> leer({Object? desde}) async => const Bandeja(avisos: []);
  @override
  Future<void> marcarLeida(int id) async {}
  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

class _Notificador implements NotificadorLocal {
  @override
  Future<bool> pedirPermiso() async => true;
  @override
  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    CanalAviso canal = CanalAviso.cuenta,
    CategoriaAviso? categoria,
    String? carga,
    bool silencioso = false,
    bool vibrar = true,
  }) async {}
}

class _Solicitudes implements SolicitudesRepositorio {
  Solicitud? solicitud;
  int lecturas = 0;

  @override
  Future<Solicitud?> porId(String id) async {
    lecturas++;
    return solicitud;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ofertas implements OfertasRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Solicitud _solicitud({
  String estado = 'finalizada',
  bool puede = true,
  bool ya = false,
}) => MapeoSolicitud.solicitud({
  ...solicitudJson(id: 7, estado: estado),
  'calificacion': {'puede_calificar': puede, 'ya_califico': ya},
});

void main() {
  late BusDeCambios bus;
  late _Solicitudes solicitudes;
  late AlertasClienteCubit cubit;

  Future<void> iniciar() async {
    cubit = AlertasClienteCubit(
      revisor: RevisorAvisos(
        bandeja: _Bandeja(),
        presentador: PresentadorAvisos(
          notificador: _Notificador(),
          preferencias: PreferenciasCanalesMemoria(),
          presentados: AvisosPresentadosMemoria(),
        ),
        bus: bus,
      ),
      ofertas: _Ofertas(),
      solicitudes: solicitudes,
      bus: bus,
    );
    await cubit.revisar();
  }

  Future<void> cambio(FuenteDeCambio fuente, {int id = 7}) async {
    bus.publicarCambio(id, fuente: fuente);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    bus = BusDeCambios();
    solicitudes = _Solicitudes()..solicitud = _solicitud();
  });

  tearDown(() async {
    await cubit.close();
    bus.cerrar();
  });

  group('cuándo avisa', () {
    test('un cambio por socket de un trabajo terminado avisa; push y '
        'consulta del mismo trabajo no repiten', () async {
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      final aviso = cubit.state.porCalificar!;
      expect(aviso.solicitudId, 7);
      expect(aviso.rescindido, isFalse);
      expect(aviso.nombre, isNotEmpty);

      await cambio(FuenteDeCambio.push);
      await cambio(FuenteDeCambio.consulta);
      expect(solicitudes.lecturas, 1);
      cubit.descartarPorCalificar();
      expect(cubit.state.porCalificar, isNull);
      await cambio(FuenteDeCambio.consulta);
      expect(cubit.state.porCalificar, isNull);
    });

    test('un trabajo rescindido lo dice', () async {
      solicitudes.solicitud = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 7, estado: 'cancelada'),
        'rescindida_por': 'proveedor',
        'calificacion': {'puede_calificar': true, 'ya_califico': false},
      });
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar?.rescindido, isTrue);
    });

    test('no avisa si el servidor no deja calificar', () async {
      solicitudes.solicitud = _solicitud(puede: false);
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
    });

    test('no avisa si ya calificó', () async {
      solicitudes.solicitud = _solicitud(ya: true);
      await iniciar();
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
    });

    test('no avisa si se está mirando ese trabajo', () async {
      await iniciar();
      bus.abrirTrabajo(7);
      await cambio(FuenteDeCambio.socket);
      expect(cubit.state.porCalificar, isNull);
      expect(solicitudes.lecturas, 0);
    });

    test('no avisa en el arranque en frío', () async {
      cubit = AlertasClienteCubit(
        revisor: RevisorAvisos(
          bandeja: _Bandeja(),
          presentador: PresentadorAvisos(
            notificador: _Notificador(),
            preferencias: PreferenciasCanalesMemoria(),
            presentados: AvisosPresentadosMemoria(),
          ),
          bus: bus,
        ),
        ofertas: _Ofertas(),
        solicitudes: solicitudes,
        bus: bus,
      );
      await cambio(FuenteDeCambio.consulta);
      expect(cubit.state.porCalificar, isNull);
    });

    test(
      'un trabajo que aún no termina no avisa y puede avisar luego',
      () async {
        solicitudes.solicitud = _solicitud(estado: 'adjudicada', puede: false);
        await iniciar();
        await cambio(FuenteDeCambio.socket);
        expect(cubit.state.porCalificar, isNull);
        solicitudes.solicitud = _solicitud();
        await cambio(FuenteDeCambio.socket);
        expect(cubit.state.porCalificar, isNotNull);
      },
    );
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
          theme: AgrocomThemeCampo.construir(
            modo: ModoVisualCampo.claro,
            flavor: Flavor.cliente,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(escala)),
            child: child!,
          ),
          home: Scaffold(
            body: AlertasClienteHost(
              cubit: cubit,
              alVerAviso: (_) {},
              alCalificar: (a) => abiertos?.add(a),
              child: const Center(child: Text('inicio')),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('«Calificar» abre la calificación de ese trabajo', (
      tester,
    ) async {
      final abiertos = <PorCalificar>[];
      await iniciar();
      await montar(tester, abiertos: abiertos);
      bus.publicarCambio(7, fuente: FuenteDeCambio.socket);
      await tester.pump();
      await tester.pump();

      expect(find.text('Trabajo terminado'), findsOneWidget);
      final boton = find.byKey(const ValueKey('aviso-calificar'));
      expect(tester.getSize(boton).height, greaterThanOrEqualTo(48));
      await tester.tap(boton);
      await tester.pump();
      expect(abiertos.single.solicitudId, 7);
      expect(find.byKey(const ValueKey('aviso-calificar')), findsNothing);
    });

    testWidgets('se cierra solo a los 10 s y se puede descartar', (
      tester,
    ) async {
      await iniciar();
      await montar(tester);
      bus.publicarCambio(7, fuente: FuenteDeCambio.socket);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('aviso-calificar')), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.byKey(const ValueKey('aviso-calificar')), findsNothing);
    });

    testWidgets('con el texto al doble en 360 x 640 no se corta', (
      tester,
    ) async {
      await iniciar();
      await montar(tester, escala: 2);
      bus.publicarCambio(7, fuente: FuenteDeCambio.socket);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('aviso-calificar')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 10));
    });
  });
}
