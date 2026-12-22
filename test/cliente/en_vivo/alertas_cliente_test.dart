// Las alertas en vivo del cliente: el cubit decide qué destacar de lo que el
// servidor ya avisó (alarma si un operador acepta, banner si es una oferta o
// contraoferta, nada si es un chat abierto) y el host lo corre cada 30 s solo
// con la app al frente. Sin servidor ni plataforma: dobles en memoria y reloj
// de `testWidgets`, sin `pumpAndSettle`.

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_host.dart';
import 'package:agroya/cliente/ofertas/domain/comparador_ofertas.dart';
import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

final _creada = DateTime(2026, 12, 8, 10);

Aviso _aviso(
  int id,
  String tipo, {
  String recursoTipo = 'solicitud',
  int recursoId = 40,
}) => Aviso(
  id: id,
  tipo: tipo,
  titulo: 'Aviso $id',
  recursoTipo: recursoTipo,
  recursoId: recursoId,
  leida: false,
  creadaEn: _creada,
);

OfertaRecibida _oferta({
  bool acepta = false,
  DateTime? creada,
  AutorOferta autor = AutorOferta.proveedor,
}) => OfertaRecibida(
  id: '9',
  solicitudId: '40',
  numero: 1,
  autor: autor,
  precioHa: Decimal.parse('100'),
  montoEstimado: Decimal.parse('12000'),
  estado: EstadoOferta.vigente,
  aceptaPropuesta: acepta,
  creadaEn: creada ?? _creada,
  proveedor: const ProveedorOfertante(
    id: 'p1',
    nombre: 'Operador',
    calificacion: 4.5,
    calificaciones: 3,
    tasaCancelacion: 0,
  ),
);

class _Bandeja implements BandejaRepositorio {
  List<Aviso> avisos = [];
  Object? falla;
  int lecturas = 0;

  @override
  Future<Bandeja> leer({Object? desde}) async {
    lecturas++;
    final f = falla;
    if (f != null) throw f;
    return Bandeja(avisos: [...avisos]);
  }

  @override
  Future<void> marcarLeida(int id) async {}
  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

class _Ofertas implements OfertasRepositorio {
  List<OfertaRecibida> lista = [];
  Object? falla;

  @override
  Future<List<OfertaRecibida>> deLaSolicitud(
    String solicitudId, {
    FiltrosOfertas filtros = const FiltrosOfertas(),
  }) async {
    final f = falla;
    if (f != null) throw f;
    return lista;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Solicitudes implements SolicitudesRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notificador implements NotificadorLocal {
  final mostradas = <({int id, CanalAviso canal, String? carga})>[];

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
  }) async => mostradas.add((id: id, canal: canal, carga: carga));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Bandeja bandeja;
  late _Ofertas ofertas;
  late _Notificador notificador;
  late BusDeCambios puente;
  late AlertasClienteCubit cubit;

  setUp(() async {
    bandeja = _Bandeja();
    ofertas = _Ofertas();
    notificador = _Notificador();
    puente = BusDeCambios();
    cubit = AlertasClienteCubit(
      revisor: RevisorAvisos(
        bandeja: bandeja,
        presentador: PresentadorAvisos(
          notificador: notificador,
          preferencias: PreferenciasCanalesMemoria(),
          presentados: AvisosPresentadosMemoria(),
        ),
        bus: puente,
      ),
      ofertas: ofertas,
      solicitudes: _Solicitudes(),
      bus: puente,
    );
    // La primera revisión solo registra lo que ya había.
    await cubit.revisar();
  });

  tearDown(() async {
    await cubit.close();
    puente.cerrar();
  });

  group('AlertasClienteCubit', () {
    test('la primera revisión no alerta de lo que ya estaba', () async {
      final c = AlertasClienteCubit(
        revisor: RevisorAvisos(
          bandeja: bandeja..avisos = [_aviso(1, 'oferta_recibida')],
          presentador: PresentadorAvisos(
            notificador: notificador,
            preferencias: PreferenciasCanalesMemoria(),
            presentados: AvisosPresentadosMemoria(),
          ),
          bus: puente,
        ),
        ofertas: ofertas,
        solicitudes: _Solicitudes(),
        bus: puente,
      );
      await c.revisar();
      expect(c.state.actual, isNull);
      await c.close();
    });

    test('una contraoferta o una oferta nueva sale como banner', () async {
      ofertas.lista = [_oferta()];
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await cubit.revisar();

      final alerta = cubit.state.actual!;
      expect(alerta.aviso.titulo, 'Aviso 1');
      expect(alerta.pantallaCompleta, isFalse);
      final n = notificador.mostradas.single;
      expect(n.canal, CanalAviso.ofertas);
      final destino40 = DestinoAviso.deCarga(n.carga);
      expect(destino40?.tipo, 'solicitud');
      expect(destino40?.id, 40);
    });

    test('un operador que acepta la solicitud abre la alarma', () async {
      ofertas.lista = [_oferta(acepta: true)];
      bandeja.avisos = [_aviso(2, 'oferta_recibida')];
      await cubit.revisar();
      expect(cubit.state.actual!.pantallaCompleta, isTrue);
    });

    test('una aceptación vieja de la misma solicitud no la dispara', () async {
      ofertas.lista = [
        _oferta(
          acepta: true,
          creada: _creada.subtract(const Duration(days: 1)),
        ),
      ];
      bandeja.avisos = [_aviso(2, 'oferta_recibida')];
      await cubit.revisar();
      expect(cubit.state.actual!.pantallaCompleta, isFalse);
    });

    test('la contraoferta del cliente no cuenta como aceptación', () async {
      ofertas.lista = [_oferta(acepta: true, autor: AutorOferta.cliente)];
      bandeja.avisos = [_aviso(2, 'oferta_recibida')];
      await cubit.revisar();
      expect(cubit.state.actual!.pantallaCompleta, isFalse);
    });

    test('si no se pueden leer las ofertas, igual sale el banner', () async {
      ofertas.falla = const SinConexion();
      bandeja.avisos = [_aviso(2, 'oferta_recibida')];
      await cubit.revisar();
      expect(cubit.state.actual, isNotNull);
      expect(cubit.state.actual!.pantallaCompleta, isFalse);
    });

    test('la adjudicación pide la pantalla de alarma', () async {
      bandeja.avisos = [_aviso(3, 'solicitud_adjudicada')];
      await cubit.revisar();
      expect(cubit.state.actual!.pantallaCompleta, isTrue);
    });

    test('no repite un aviso ya avisado, ni con más revisiones', () async {
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await cubit.revisar();
      cubit.descartar();
      await cubit.revisar();
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, hasLength(1));
    });

    test('lo que presentó antes la campana no se repite aquí', () async {
      final presentador = PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesMemoria(),
        presentados: AvisosPresentadosMemoria(),
      );
      final c = AlertasClienteCubit(
        revisor: RevisorAvisos(
          bandeja: bandeja,
          presentador: presentador,
          bus: puente,
        ),
        ofertas: ofertas,
        solicitudes: _Solicitudes(),
        bus: puente,
      );
      await c.revisar();
      bandeja.avisos = [_aviso(5, 'oferta_recibida')];
      await presentador.presentar(Bandeja(avisos: bandeja.avisos));
      await c.revisar();
      expect(c.state.actual, isNull);
      await c.close();
    });

    test('varios avisos esperan en cola y salen de a uno', () async {
      bandeja.avisos = [
        _aviso(1, 'oferta_recibida'),
        _aviso(2, 'oferta_recibida', recursoId: 41),
      ];
      await cubit.revisar();
      expect(cubit.state.cola, hasLength(2));
      expect(cubit.state.actual!.aviso.id, 1);
      cubit.descartar();
      expect(cubit.state.actual!.aviso.id, 2);
    });

    test(
      'un mensaje nuevo notifica y refresca la insignia, sin alerta',
      () async {
        var cambios = 0;
        final sub = puente.bandejaCambio.listen((_) => cambios++);
        bandeja.avisos = [_aviso(3, 'mensaje_nuevo')];
        await cubit.revisar();
        await pumpEventQueue();

        expect(cubit.state.actual, isNull);
        expect(notificador.mostradas.single.canal, CanalAviso.mensajes);
        expect(cambios, 1);
        await sub.cancel();
      },
    );

    test('con ese chat abierto el mensaje no suena', () async {
      puente.chatAbierto.value = 40;
      bandeja.avisos = [_aviso(3, 'mensaje_nuevo')];
      await cubit.revisar();
      expect(notificador.mostradas, isEmpty);
      expect(cubit.state.actual, isNull);

      // El de otra solicitud sí suena.
      bandeja.avisos = [
        _aviso(3, 'mensaje_nuevo'),
        _aviso(4, 'mensaje_nuevo', recursoId: 41),
      ];
      await cubit.revisar();
      final destino41 = DestinoAviso.deCarga(
        notificador.mostradas.single.carga,
      );
      expect(destino41?.tipo, 'solicitud');
      expect(destino41?.id, 41);
    });

    test('con las ofertas de esa solicitud abiertas se refresca', () async {
      puente.negociacionAbierta.value = 40;
      final refrescos = <int>[];
      final sub = puente.cambios
          .map((c) => c.solicitudId)
          .listen(refrescos.add);
      bandeja.avisos = [_aviso(6, 'oferta_recibida')];
      await cubit.revisar();
      await pumpEventQueue();

      expect(refrescos, [40]);
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, isEmpty);
      await sub.cancel();
    });

    test('sin red no hace nada ni encola, y la próxima lo intenta', () async {
      bandeja.falla = const SinConexion();
      await cubit.revisar();
      expect(cubit.state.actual, isNull);

      bandeja
        ..falla = null
        ..avisos = [_aviso(1, 'oferta_recibida')];
      await cubit.revisar();
      expect(cubit.state.cola, hasLength(1));
    });
  });

  group('AlertasClienteHost', () {
    late List<Aviso> vistos;
    late List<MethodCall> vibraciones;

    setUp(() {
      vistos = [];
      vibraciones = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
            vibraciones.add(llamada);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Future<void> montar(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        home: Scaffold(
          body: AlertasClienteHost(
            cubit: cubit,
            alVerAviso: vistos.add,
            alCalificar: (_) {},
            child: const Center(child: Text('inicio')),
          ),
        ),
      ),
    );

    Future<void> avanzar(WidgetTester tester, Duration d) async {
      await tester.pump(d);
      // Deja pasar la revisión asíncrona y la transición de la ruta.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('revisa al montarse y cada 30 s solo con la app al frente', (
      tester,
    ) async {
      final antes = bandeja.lecturas;
      await montar(tester);
      await tester.pump();
      expect(bandeja.lecturas, antes + 1);

      await tester.pump(const Duration(seconds: 29));
      expect(bandeja.lecturas, antes + 1);
      await tester.pump(const Duration(seconds: 1));
      expect(bandeja.lecturas, antes + 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 5));
      expect(bandeja.lecturas, antes + 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(bandeja.lecturas, antes + 3);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 5));
      expect(bandeja.lecturas, antes + 3);
    });

    testWidgets('una oferta nueva sale como banner con «Ver»', (tester) async {
      await montar(tester);
      await tester.pump();
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await avanzar(tester, const Duration(seconds: 30));

      expect(find.text('Aviso 1'), findsOneWidget);
      expect(find.text('Ver oferta'), findsNothing);
      await tester.tap(find.text('Ver'));
      await tester.pump();
      expect(vistos.single.id, 1);
      expect(find.text('Aviso 1'), findsNothing);
    });

    testWidgets('el banner se cierra solo a los 10 s', (tester) async {
      await montar(tester);
      await tester.pump();
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await avanzar(tester, const Duration(seconds: 30));
      expect(find.text('Aviso 1'), findsOneWidget);

      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(find.text('Aviso 1'), findsNothing);
      expect(vistos, isEmpty);
    });

    testWidgets(
      'si un operador acepta, abre la alarma con vibración; «Ver oferta» '
      'lleva a la oferta',
      (tester) async {
        ofertas.lista = [_oferta(acepta: true)];
        await montar(tester);
        await tester.pump();
        bandeja.avisos = [_aviso(2, 'oferta_recibida')];
        await avanzar(tester, const Duration(seconds: 30));

        expect(find.text('Operador aceptó tu precio'), findsOneWidget);
        expect(find.text('Ver oferta'), findsOneWidget);
        expect(find.text('Ahora no'), findsOneWidget);
        expect(
          vibraciones.where((c) => c.method == 'HapticFeedback.vibrate'),
          isNotEmpty,
        );

        await tester.tap(find.text('Ver oferta'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(vistos.single.id, 2);
        expect(find.text('Ver oferta'), findsNothing);
        expect(cubit.state.actual, isNull);
      },
    );

    testWidgets('«Ahora no» cierra la alarma sin abrir nada', (tester) async {
      bandeja.avisos = [];
      await montar(tester);
      await tester.pump();
      bandeja.avisos = [_aviso(3, 'solicitud_adjudicada')];
      await avanzar(tester, const Duration(seconds: 30));
      expect(find.text('Ver oferta'), findsOneWidget);

      await tester.tap(find.text('Ahora no'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(vistos, isEmpty);
      expect(find.text('Ver oferta'), findsNothing);
    });
  });
}
