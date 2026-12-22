import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/operador/acceso/presentation/contenido_acceso_operador.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/campana_avisos.dart';
import 'package:agroya/nucleo/notificaciones/presentation/canales_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agroya/nucleo/ui/componentes/contador_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final _ahora = DateTime.utc(2026, 11, 27, 12);

Aviso _aviso(int id, String tipo, {bool leida = false}) => Aviso(
  id: id,
  tipo: tipo,
  titulo: 'Aviso número $id',
  recursoTipo: 'solicitud',
  recursoId: id,
  leida: leida,
  creadaEn: _ahora.subtract(const Duration(minutes: 5)),
);

class _Falla implements BandejaRepositorio {
  _Falla(this.falla);

  Object falla;
  var lecturas = 0;
  final leidas = <int>[];

  @override
  Future<Bandeja> leer({Object? desde}) async {
    lecturas++;
    throw falla;
  }

  @override
  Future<void> marcarLeida(int id) async => leidas.add(id);
  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

class _Intermitente extends BandejaDemo {
  _Intermitente(super.avisos);

  bool cae = false;

  @override
  Future<Bandeja> leer({Object? desde}) =>
      cae ? throw const SinConexion() : super.leer(desde: desde);
}

/// Pantalla amplia: las listas construyen solo lo visible y los chips de
/// grupo y las tarjetas de canal quedarían fuera del viewport por defecto.
void _pantallaAmplia(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(2400, 1800);
  addTearDown(tester.view.reset);
}

/// Los grupos van en una fila que se desplaza de lado: trae a la vista el
/// chip de [codigo].
Future<void> _verGrupo(WidgetTester tester, String codigo) async {
  await tester.dragUntilVisible(
    find.byKey(ValueKey('grupo-$codigo')),
    find.byKey(const ValueKey('bandeja-grupos')),
    const Offset(-200, 0),
  );
  await tester.pumpAndSettle();
}

Widget _app(Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
  home: hijo,
);

Widget _bandeja(BandejaRepositorio repo, {void Function(Aviso)? alAbrir}) =>
    _app(
      BlocProvider(
        create: (_) => BandejaCubit(repo)..cargar(),
        child: BandejaAvisosPantalla(
          alAbrir: alAbrir,
          reloj: () => DateTime.now(),
        ),
      ),
    );

void main() {
  group('BandejaCubit', () {
    test('sin red y sin avisos previos queda en error con sinRed', () async {
      final cubit = BandejaCubit(_Falla(const SinConexion()));
      await cubit.cargar();
      expect(cubit.state.fase, FaseBandeja.error);
      expect(cubit.state.sinRed, isTrue);
      await cubit.close();
    });

    test('con avisos ya a la vista, un fallo los conserva', () async {
      final repo = _Intermitente([_aviso(1, 'mensaje_nuevo')]);
      final cubit = BandejaCubit(repo);
      await cubit.cargar();
      repo.cae = true;
      await cubit.cargar();
      expect(cubit.state.fase, FaseBandeja.lista);
      expect(cubit.state.sinRed, isTrue);
      expect(cubit.state.visibles, hasLength(1));
      await cubit.close();
    });

    test(
      'marcar como leída actualiza al instante y avisa al servidor',
      () async {
        final demo = BandejaDemo([_aviso(1, 'mensaje_nuevo')]);
        final cubit = BandejaCubit(demo);
        await cubit.cargar();
        expect(cubit.state.noLeidas, 1);
        await cubit.marcarLeida(cubit.state.visibles.single);
        expect(cubit.state.noLeidas, 0);
        expect((await demo.leer()).noLeidas, 0);
        await cubit.close();
      },
    );
  });

  testWidgets('muestra los avisos, los grupos y el contador', (tester) async {
    _pantallaAmplia(tester);
    final demo = BandejaDemo([
      _aviso(1, 'mensaje_nuevo'),
      _aviso(2, 'oferta_recibida'),
      _aviso(3, 'sujeto_aprobado', leida: true),
    ]);
    await tester.pumpWidget(_bandeja(demo));
    await tester.pumpAndSettle();
    expect(find.text('Mis notificaciones'), findsOneWidget);
    expect(find.text('Aviso número 1'), findsOneWidget);
    expect(find.text('Aviso número 3'), findsOneWidget);
    await _verGrupo(tester, 'mensajes');
    // El grupo dice cuántos esperan en una cifra ámbar, y el lector lo lee.
    expect(find.bySemanticsLabel('Mensajes, 1 sin leer'), findsOneWidget);
  });

  testWidgets('cabecera de pasto, grupos compactos de 56 y lo sin leer en '
      'ámbar', (tester) async {
    _pantallaAmplia(tester);
    final demo = BandejaDemo([
      _aviso(1, 'mensaje_nuevo'),
      _aviso(2, 'sujeto_aprobado', leida: true),
    ]);
    await tester.pumpWidget(_bandeja(demo));
    await tester.pumpAndSettle();
    final cabecera = tester.widget<CabeceraVerdeCampo>(
      find.byType(CabeceraVerdeCampo),
    );
    expect(cabecera.conPasto, isTrue);
    expect(find.byType(AppBar), findsNothing);
    await _verGrupo(tester, 'mensajes');
    final grupo = find.byKey(const ValueKey('grupo-mensajes'));
    expect(tester.getSize(grupo).height, greaterThanOrEqualTo(56));
    final contador = tester.widget<ContadorCampo>(
      find.descendant(of: grupo, matching: find.byType(ContadorCampo)),
    );
    expect(contador.tono, TonoContador.aviso);
    // Solo el aviso sin leer lo dice, al inicio («Sin leer. <título>...»).
    expect(find.bySemanticsLabel(RegExp(r'^Sin leer\. ')), findsOneWidget);
  });

  testWidgets('un grupo filtra por canal', (tester) async {
    _pantallaAmplia(tester);
    final demo = BandejaDemo([
      _aviso(1, 'mensaje_nuevo'),
      _aviso(2, 'oferta_recibida'),
    ]);
    await tester.pumpWidget(_bandeja(demo));
    await tester.pumpAndSettle();
    await _verGrupo(tester, 'mensajes');
    await tester.tap(find.byKey(const ValueKey('grupo-mensajes')));
    await tester.pumpAndSettle();
    expect(find.text('Aviso número 1'), findsOneWidget);
    expect(find.text('Aviso número 2'), findsNothing);
  });

  testWidgets('tocar un aviso lo marca como leído y lo abre', (tester) async {
    final demo = BandejaDemo([_aviso(7, 'oferta_recibida')]);
    Aviso? abierto;
    await tester.pumpWidget(_bandeja(demo, alAbrir: (a) => abierto = a));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('aviso-7')));
    await tester.pumpAndSettle();
    expect(abierto?.id, 7);
    expect((await demo.leer()).noLeidas, 0);
  });

  testWidgets('sin avisos muestra el estado vacío orientador', (tester) async {
    await tester.pumpWidget(_bandeja(BandejaDemo(const [])));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no tienes notificaciones'), findsOneWidget);
  });

  testWidgets('sin red muestra el error con salida', (tester) async {
    final falla = _Falla(const SinConexion());
    await tester.pumpWidget(_bandeja(falla));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar tus notificaciones'), findsOneWidget);
    expect(falla.lecturas, 1);
  });

  testWidgets('la campana muestra los no leídos', (tester) async {
    final demo = BandejaDemo([
      _aviso(1, 'mensaje_nuevo'),
      _aviso(2, 'mensaje_nuevo'),
    ]);
    await tester.pumpWidget(
      _app(
        Scaffold(
          appBar: AppBar(actions: [CampanaAvisos(repositorio: demo)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    final boton = tester.widget<IconButton>(
      find.byKey(const ValueKey('campana-avisos')),
    );
    expect(boton.tooltip, 'Notificaciones, 2 sin leer');
  });

  group('CanalesPantalla', () {
    testWidgets('silenciar un canal lo guarda; el de cuenta no se muestra', (
      tester,
    ) async {
      _pantallaAmplia(tester);
      final store = PreferenciasCanalesMemoria();
      await tester.pumpWidget(
        _app(
          CanalesPantalla(
            store: store,
            copiaCanalesDelAviso: CanalesDelAvisoMemoria(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('canal-mensajes')));
      await tester.pumpAndSettle();
      final guardadas = await store.leer();
      expect(guardadas.de(CanalAviso.mensajes).activo, isFalse);
      // El canal obligatorio no se muestra (sin control muerto) y una línea
      // dice que los avisos de seguridad siempre llegan.
      expect(find.byKey(const ValueKey('canal-cuenta')), findsNothing);
      expect(
        find.byKey(const Key('canales-seguridad-siempre')),
        findsOneWidget,
      );
    });
  });

  for (final (nombre, configuracion, conAlarma) in [
    ('cliente', configuracionCliente, false),
    ('operador', configuracionOperador, true),
  ]) {
    testWidgets('el $nombre ${conAlarma ? 'sí' : 'no'} lee la frase de la '
        'alarma de solicitudes nuevas', (tester) async {
      _pantallaAmplia(tester);
      await tester.pumpWidget(
        RepositoryProvider<ConfiguracionDeApp>.value(
          value: configuracion,
          child: _app(
            CanalesPantalla(
              store: PreferenciasCanalesMemoria(),
              copiaCanalesDelAviso: CanalesDelAvisoMemoria(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('La alarma de solicitudes nuevas'),
        conAlarma ? findsOneWidget : findsNothing,
      );
      // «Solicitudes nuevas» es un canal del proveedor: el cliente no lo ve.
      expect(
        find.byKey(const ValueKey('canal-nuevas_solicitudes')),
        conAlarma ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('apagar el sonido de la cuenta lo guarda en la copia local', (
    tester,
  ) async {
    _pantallaAmplia(tester);
    final copia = CanalesDelAvisoMemoria();
    await tester.pumpWidget(
      _app(
        CanalesPantalla(
          store: PreferenciasCanalesMemoria(),
          copiaCanalesDelAviso: copia,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('canal-cuenta-sonido')));
    await tester.pumpAndSettle();
    expect(copia.valor, const CanalesDelAviso(sonido: false));
  });

  testWidgets('al desplazar hasta el final pide la página que sigue', (
    tester,
  ) async {
    final demo = BandejaDemo([
      for (var i = 1; i <= 45; i++) _aviso(i, 'mensaje_nuevo', leida: true),
    ]);
    final cubit = BandejaCubit(demo);
    await tester.pumpWidget(
      _app(
        BlocProvider.value(
          value: cubit..cargar(),
          child: BandejaAvisosPantalla(reloj: () => DateTime.now()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(cubit.state.visibles, hasLength(20));
    expect(cubit.state.hayMas, isTrue);

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -6000));
    await tester.pumpAndSettle();
    expect(cubit.state.visibles.length, greaterThan(20));
    await cubit.close();
  });
}
