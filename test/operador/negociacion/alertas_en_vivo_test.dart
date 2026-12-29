// La alarma de solicitudes nuevas y los avisos en vivo del operador: el
// revisor (cubit) decide qué alertar y el host lo corre cada 30 s solo con la
// app al frente. Sin servidor ni plataforma: dobles en memoria y reloj de
// `testWidgets`.

import 'dart:async';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/domain/sonido_alerta.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_host.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

SolicitudAbierta _solicitud(
  int id, {
  bool urgente = false,
  String tipo = 'insecticida',
}) => SolicitudAbierta(
  id: id,
  hectareas: Decimal.parse('120'),
  precioHaPropuesto: Decimal.parse('85'),
  ofertasVigentes: 0,
  lugar: 'Ñuflo de Chávez, Santa Cruz',
  cultivo: 'Soya',
  tipoAplicacion: tipo,
  urgente: urgente,
  ventanaDesde: DateTime(2026, 12, 15),
  ventanaHasta: DateTime(2026, 12, 20),
);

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
  creadaEn: DateTime(2026, 12, 8, 10),
);

class _Mercado implements MercadoRepositorio {
  List<SolicitudAbierta> lista = [];
  Object? falla;
  int consultas = 0;

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
    double? lat,
    double? lon,
  }) async {
    consultas++;
    final f = falla;
    if (f != null) throw f;
    return PaginaSolicitudesAbiertas(solicitudes: [...lista]);
  }

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async =>
      lista.firstWhere((s) => s.id == solicitudId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Avisos implements AvisosRepositorio {
  PreferenciasAviso preferencias = const PreferenciasAviso();

  @override
  Future<PreferenciasAviso> leer() async => preferencias;

  @override
  Future<PreferenciasAviso> guardar(PreferenciasAviso p) async =>
      preferencias = p;
}

class _Bandeja implements BandejaRepositorio {
  List<Aviso> avisos = [];

  @override
  Future<Bandeja> leer({Object? desde}) async => Bandeja(avisos: [...avisos]);

  @override
  Future<void> marcarLeida(int id) async {}
  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

class _Notificador
    implements NotificadorLocal, ControlNotificaciones, ControlAlarma {
  final mostradas =
      <
        ({
          int id,
          String titulo,
          CanalAviso canal,
          CategoriaAviso? categoria,
          String? carga,
          bool silencioso,
          bool vibrar,
        })
      >[];
  final canceladas = <int>[];
  final omitidas = <({int id, String? carga})>[];
  final _omisiones = StreamController<int>.broadcast();

  @override
  Stream<int> get omisiones => _omisiones.stream;

  /// El operador toca «Omitir» en la notificación del sistema.
  void omitirDesdeLaNotificacion(int id) => _omisiones.add(id);

  @override
  Future<void> omitir(int id, {String? carga}) async =>
      omitidas.add((id: id, carga: carga));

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
  }) async => mostradas.add((
    id: id,
    titulo: titulo,
    canal: canal,
    categoria: categoria,
    carga: carga,
    silencioso: silencioso,
    vibrar: vibrar,
  ));

  @override
  Future<void> cancelar(int id) async => canceladas.add(id);

  @override
  Future<void> iniciar() async {}

  @override
  Stream<String> get toques => const Stream.empty();

  @override
  Future<String?> cargaDeLanzamiento() async => null;
}

/// Cuenta cuántas veces sonó, sin tocar la plataforma.
class _Sonido implements SonidoAlerta {
  int sonidos = 0;

  @override
  Future<void> sonar() async => sonidos++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Mercado mercado;
  late _Avisos avisos;
  late _Bandeja bandeja;
  late _Notificador notificador;
  late _Sonido sonido;
  late CuentaProveedorDemo cuenta;
  late BusDeCambios puente;
  late AlertasEnVivoCubit cubit;

  EstadoCuentaProveedor estado({
    Disponibilidad propia = Disponibilidad.disponible,
    Disponibilidad proveedor = Disponibilidad.disponible,
    EstadoAprobacion aprobacion = EstadoAprobacion.aprobado,
  }) => EstadoCuentaProveedor(
    proveedorId: 1,
    aprobacion: aprobacion,
    documentosFaltantes: const [],
    aptoParaOfertas: true,
    disponibilidad: EstadoDisponibilidad(valor: propia),
    disponibilidadProveedor: EstadoDisponibilidad(valor: proveedor),
  );

  setUp(() {
    mercado = _Mercado();
    avisos = _Avisos();
    bandeja = _Bandeja();
    notificador = _Notificador();
    sonido = _Sonido();
    cuenta = CuentaProveedorDemo(estado: estado());
    puente = BusDeCambios();
    cubit = AlertasEnVivoCubit(
      cuenta: cuenta,
      preferencias: avisos,
      mercado: mercado,
      bandeja: bandeja,
      vistas: SolicitudesVistasMemoria(),
      puente: puente,
      presentador: PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesMemoria(),
        presentados: AvisosPresentadosMemoria(),
      ),
      notificador: notificador,
      control: notificador,
      sonido: sonido,
    );
  });

  tearDown(() async {
    await cubit.close();
    puente.cerrar();
  });

  group('solicitudes nuevas', () {
    test('la primera revisión solo registra lo que ya hay', () async {
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, isEmpty);
    });

    test(
      'una solicitud nueva abre la alarma y notifica en su canal alto',
      () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2, urgente: true)];
        await cubit.revisar();

        final alerta = cubit.state.actual as AlertaSolicitudes;
        expect(alerta.solicitudes.single.id, 2);
        final n = notificador.mostradas.single;
        expect(n.canal, CanalAviso.nuevasSolicitudes);
        final destino2 = DestinoAviso.deCarga(n.carga);
        expect(destino2?.tipo, 'solicitud');
        expect(destino2?.id, 2);
      },
    );

    test('con el sonido y la vibración de la cuenta apagados la alarma sigue '
        'sonando, vibrando y en pantalla completa (ADR 0068)', () async {
      final c = AlertasEnVivoCubit(
        cuenta: cuenta,
        preferencias: avisos,
        mercado: mercado,
        bandeja: bandeja,
        vistas: SolicitudesVistasMemoria(),
        puente: puente,
        presentador: PresentadorAvisos(
          notificador: notificador,
          preferencias: PreferenciasCanalesMemoria(),
          presentados: AvisosPresentadosMemoria(),
          canalesDelAviso: CanalesDelAvisoMemoria(
            const CanalesDelAviso(sonido: false, vibracion: false),
          ),
        ),
        notificador: notificador,
        control: notificador,
        sonido: sonido,
      );
      addTearDown(c.close);
      mercado.lista = [_solicitud(1)];
      await c.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await c.revisar();

      expect(c.state.actual, isA<AlertaSolicitudes>());
      final n = notificador.mostradas.single;
      expect(n.categoria, CategoriaAviso.nuevasSolicitudes);
      expect(n.silencioso, isFalse);
      expect(n.vibrar, isTrue);
      final d = DetallesDeAviso.android(
        n.categoria!,
        AppLocalizationsEs(),
        silencioso: n.silencioso,
        vibrar: n.vibrar,
      );
      expect(d.playSound, isTrue);
      expect(d.enableVibration, isTrue);
      expect(d.fullScreenIntent, isTrue);
    });

    test(
      'con notificador el sonido es el de la alarma y no el tono corto',
      () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await cubit.revisar();
        expect(sonido.sonidos, 0);
        expect(notificador.mostradas, hasLength(1));
      },
    );

    test(
      'sin notificador (demo) el tono suena una sola vez por alerta',
      () async {
        final demo = AlertasEnVivoCubit(
          cuenta: cuenta,
          preferencias: avisos,
          mercado: mercado,
          bandeja: bandeja,
          vistas: SolicitudesVistasMemoria(),
          puente: puente,
          sonido: sonido,
        );
        addTearDown(demo.close);
        mercado.lista = [_solicitud(1)];
        await demo.revisar();
        expect(sonido.sonidos, 0);
        mercado.lista = [_solicitud(1), _solicitud(2)];
        await demo.revisar();
        expect(sonido.sonidos, 1);
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await demo.revisar();
        expect(sonido.sonidos, 1);
      },
    );

    test('con los avisos apagados o sin estar disponible no suena', () async {
      avisos.preferencias = const PreferenciasAviso(nuevasSolicitudes: false);
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      expect(sonido.sonidos, 0);
    });

    test('lo ya visto no vuelve a sonar', () async {
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      cubit.descartar();
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, hasLength(1));
    });

    test(
      'una alarma a la vez: las que llegan se suman y no suenan otra vez',
      () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await cubit.revisar();

        expect(cubit.state.cola, hasLength(1));
        final alerta = cubit.state.actual as AlertaSolicitudes;
        expect(alerta.solicitudes.map((s) => s.id), [2, 3]);
        expect(notificador.mostradas, hasLength(1));
      },
    );

    test('descartar retira la notificación del sistema', () async {
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      cubit.descartar();
      expect(cubit.state.actual, isNull);
      expect(notificador.canceladas, [
        AlertasEnVivoCubit.idNotificacionSolicitudes,
      ]);
    });

    group('alarma de nueva solicitud', () {
      Future<void> conUnaAlarma([int id = 2]) async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(id)];
        await cubit.revisar();
      }

      test(
        'la notificación es de la categoría alarma y abre la solicitud',
        () async {
          await conUnaAlarma(7);
          final n = notificador.mostradas.single;
          expect(n.categoria, CategoriaAviso.nuevasSolicitudes);
          expect(n.categoria!.alarma, isTrue);
          // Tocarla lleva directo al detalle de esa solicitud.
          final destino = DestinoAviso.deCarga(n.carga);
          expect((destino?.tipo, destino?.id), ('solicitud', 7));
        },
      );

      test('varias solicitudes abren la lista, no una sola', () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await cubit.revisar();
        expect(notificador.mostradas.single.carga, 'solicitudes:0');
      });

      test(
        '«Omitir» deja la notificación en la bandeja, muda, y cierra la alarma',
        () async {
          await conUnaAlarma(7);
          cubit.omitir();
          await Future<void>.delayed(Duration.zero);

          expect(cubit.state.actual, isNull);
          expect(notificador.omitidas, [
            (
              id: AlertasEnVivoCubit.idNotificacionSolicitudes,
              carga: 'solicitud:7',
            ),
          ]);
          // No se retira: sigue en la bandeja del sistema, sin sonido.
          expect(notificador.canceladas, isEmpty);
        },
      );

      test('«Ver» sí retira la notificación', () async {
        await conUnaAlarma();
        cubit.descartar();
        expect(notificador.canceladas, [
          AlertasEnVivoCubit.idNotificacionSolicitudes,
        ]);
        expect(notificador.omitidas, isEmpty);
      });

      test(
        '«Omitir» en la notificación del sistema cierra la pantalla de alarma',
        () async {
          await conUnaAlarma();
          notificador.omitirDesdeLaNotificacion(
            AlertasEnVivoCubit.idNotificacionSolicitudes,
          );
          await Future<void>.delayed(Duration.zero);
          expect(cubit.state.actual, isNull);
          // El notificador ya cortó el sonido: no se vuelve a omitir.
          expect(notificador.omitidas, isEmpty);
        },
      );

      test(
        'pasado el tope el sonido se corta y la notificación queda muda',
        () async {
          final corto = AlertasEnVivoCubit(
            cuenta: cuenta,
            preferencias: avisos,
            mercado: mercado,
            bandeja: bandeja,
            vistas: SolicitudesVistasMemoria(),
            puente: puente,
            notificador: notificador,
            control: notificador,
            topeDeLaAlarma: const Duration(milliseconds: 20),
          );
          addTearDown(corto.close);
          mercado.lista = [_solicitud(1)];
          await corto.revisar();
          mercado.lista = [_solicitud(1), _solicitud(4)];
          await corto.revisar();
          expect(notificador.omitidas, isEmpty);

          await Future<void>.delayed(const Duration(milliseconds: 60));

          expect(notificador.omitidas.single.carga, 'solicitud:4');
          // La alarma no atendida sale de la cola.
          expect(corto.state.actual, isNull);
        },
      );

      AlertasEnVivoCubit conTope() {
        final c = AlertasEnVivoCubit(
          cuenta: cuenta,
          preferencias: avisos,
          mercado: mercado,
          bandeja: bandeja,
          vistas: SolicitudesVistasMemoria(),
          puente: puente,
          notificador: notificador,
          control: notificador,
          topeDeLaAlarma: const Duration(milliseconds: 20),
        );
        addTearDown(c.close);
        return c;
      }

      test('una alarma silenciada por el tope sale de la cola y la siguiente '
          'solicitud vuelve a sonar', () async {
        final c = conTope();
        mercado.lista = [_solicitud(1)];
        await c.revisar();
        mercado.lista = [_solicitud(1), _solicitud(4)];
        await c.revisar();
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(c.state.actual, isNull);
        final antes = notificador.mostradas.length;

        mercado.lista = [_solicitud(1), _solicitud(4), _solicitud(5)];
        await c.revisar();

        expect(notificador.mostradas.length, antes + 1);
        final alerta = c.state.actual as AlertaSolicitudes;
        expect(alerta.solicitudes.map((s) => s.id), [5]);
      });

      test('una solicitud republicada (id nuevo) suena', () async {
        final c = conTope();
        mercado.lista = [_solicitud(1)];
        await c.revisar();
        mercado.lista = [_solicitud(1), _solicitud(4)];
        await c.revisar();
        await Future<void>.delayed(const Duration(milliseconds: 60));
        // El cliente cancela la 4 y la republica con otro id.
        mercado.lista = [_solicitud(1)];
        await c.revisar();
        final antes = notificador.mostradas.length;
        mercado.lista = [_solicitud(1), _solicitud(9)];
        await c.revisar();

        expect(notificador.mostradas.length, antes + 1);
        expect((c.state.actual as AlertaSolicitudes).solicitudes.single.id, 9);
      });

      test('el tope por defecto es de 60 s', () {
        expect(topeSonidoAlarma, const Duration(seconds: 60));
      });
    });

    test(
      'avisos retirados: se quita la solicitud de la alarma y no las demás',
      () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await cubit.revisar();

        puente.publicarAvisosRetirados(2);
        await Future<void>.delayed(Duration.zero);
        final alerta = cubit.state.actual as AlertaSolicitudes;
        expect(alerta.solicitudes.map((s) => s.id), [3]);
        expect(notificador.canceladas, isEmpty);

        puente.publicarAvisosRetirados(3);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.actual, isNull);
        expect(notificador.canceladas, [
          AlertasEnVivoCubit.idNotificacionSolicitudes,
        ]);
      },
    );

    test('avisos retirados de otra solicitud no tocan la cola', () async {
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      puente.publicarAvisosRetirados(99);
      await Future<void>.delayed(Duration.zero);
      expect(
        (cubit.state.actual as AlertaSolicitudes).solicitudes.single.id,
        2,
      );
    });

    test(
      'al releer, lo que el servidor ya no devuelve sale de la cola',
      () async {
        mercado.lista = [_solicitud(1)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await cubit.revisar();
        mercado.lista = [_solicitud(1), _solicitud(3)];
        await cubit.revisar();
        final alerta = cubit.state.actual as AlertaSolicitudes;
        expect(alerta.solicitudes.map((s) => s.id), [3]);
      },
    );

    test('ocupado, en trabajo o con el proveedor ocupado no suena', () async {
      for (final (propia, proveedor) in [
        (Disponibilidad.ocupado, Disponibilidad.disponible),
        (Disponibilidad.enTrabajo, Disponibilidad.disponible),
        (Disponibilidad.disponible, Disponibilidad.ocupado),
      ]) {
        cuenta = CuentaProveedorDemo(
          estado: estado(propia: propia, proveedor: proveedor),
        );
        final c = AlertasEnVivoCubit(
          cuenta: cuenta,
          preferencias: avisos,
          mercado: mercado,
          bandeja: bandeja,
          vistas: SolicitudesVistasMemoria(),
          puente: puente,
        );
        mercado.consultas = 0;
        mercado.lista = [_solicitud(1)];
        await c.revisar();
        mercado.lista = [_solicitud(1), _solicitud(2)];
        await c.revisar();
        expect(c.state.actual, isNull, reason: '$propia / $proveedor');
        expect(mercado.consultas, 0);
        await c.close();
      }
    });

    test('con los avisos apagados no suena', () async {
      avisos.preferencias = const PreferenciasAviso(nuevasSolicitudes: false);
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, isEmpty);
    });

    test('respeta hectáreas mínimas y tipos de aplicación excluidos', () async {
      avisos.preferencias = PreferenciasAviso(
        hectareasMinimas: Decimal.parse('200'),
        tiposAplicacionExcluidos: const ['herbicida'],
      );
      mercado.lista = [];
      await cubit.revisar();
      mercado.lista = [_solicitud(1), _solicitud(2, tipo: 'herbicida')];
      await cubit.revisar();
      expect(cubit.state.actual, isNull);

      avisos.preferencias = PreferenciasAviso(
        tiposAplicacionExcluidos: const ['herbicida'],
      );
      await cubit.revisar();
      mercado.lista = [
        _solicitud(1),
        _solicitud(2, tipo: 'herbicida'),
        _solicitud(3),
      ];
      await cubit.revisar();
      expect(
        (cubit.state.actual as AlertaSolicitudes).solicitudes.map((s) => s.id),
        [3],
      );
    });

    test('sin red no hace nada ni encola', () async {
      mercado.lista = [_solicitud(1)];
      await cubit.revisar();
      mercado.falla = const SinConexion();
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      mercado.falla = null;
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await cubit.revisar();
      expect(
        (cubit.state.actual as AlertaSolicitudes).solicitudes,
        hasLength(1),
      );
    });

    test('una cuenta no aprobada no revisa nada', () async {
      cuenta = CuentaProveedorDemo(
        estado: estado(aprobacion: EstadoAprobacion.pendiente),
      );
      final c = AlertasEnVivoCubit(
        cuenta: cuenta,
        preferencias: avisos,
        mercado: mercado,
        bandeja: bandeja,
        vistas: SolicitudesVistasMemoria(),
        puente: puente,
      );
      await c.revisar();
      expect(mercado.consultas, 0);
      await c.close();
    });
  });

  group('avisos de la negociación', () {
    setUp(() async {
      bandeja.avisos = [];
      await cubit.revisar(); // registra la bandeja vacía
    });

    test(
      'una contraoferta nueva sale como alerta con su texto y su notificación',
      () async {
        bandeja.avisos = [_aviso(1, 'oferta_recibida')];
        await cubit.revisar();

        final alerta = cubit.state.actual as AlertaAviso;
        expect(alerta.aviso.titulo, 'Aviso 1');
        expect(alerta.pantallaCompleta, isFalse);
        final n = notificador.mostradas.single;
        expect(n.canal, CanalAviso.ofertas);
        final destino40 = DestinoAviso.deCarga(n.carga);
        expect(destino40?.tipo, 'solicitud');
        expect(destino40?.id, 40);
      },
    );

    test('la adjudicación pide la pantalla de alarma', () async {
      bandeja.avisos = [_aviso(2, 'solicitud_adjudicada')];
      await cubit.revisar();
      expect((cubit.state.actual as AlertaAviso).pantallaCompleta, isTrue);
    });

    test('no repite un aviso ya avisado, ni con otra revisión', () async {
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await cubit.revisar();
      cubit.descartar();
      await cubit.revisar();
      await cubit.revisar();
      expect(cubit.state.actual, isNull);
      expect(notificador.mostradas, hasLength(1));
    });

    test('lo que presentó la campana antes no se repite aquí', () async {
      final presentador = PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesMemoria(),
        presentados: AvisosPresentadosMemoria(),
      );
      final c = AlertasEnVivoCubit(
        cuenta: cuenta,
        preferencias: avisos,
        mercado: mercado,
        bandeja: bandeja,
        vistas: SolicitudesVistasMemoria(),
        puente: puente,
        presentador: presentador,
      );
      await c.revisar();
      bandeja.avisos = [_aviso(5, 'oferta_recibida')];
      // La campana lo presenta primero (misma tienda de presentados).
      await presentador.presentar(Bandeja(avisos: bandeja.avisos));
      await c.revisar();
      expect(c.state.actual, isNull);
      await c.close();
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

      // Otro chat sí suena.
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

    test('con esa negociación abierta se refresca en vez de avisar', () async {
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

    test('ocupado igual recibe los avisos de sus negociaciones', () async {
      cuenta = CuentaProveedorDemo(
        estado: estado(propia: Disponibilidad.ocupado),
      );
      final c = AlertasEnVivoCubit(
        cuenta: cuenta,
        preferencias: avisos,
        mercado: mercado,
        bandeja: bandeja,
        vistas: SolicitudesVistasMemoria(),
        puente: puente,
        presentador: PresentadorAvisos(
          notificador: notificador,
          preferencias: PreferenciasCanalesMemoria(),
          presentados: AvisosPresentadosMemoria(),
        ),
      );
      await c.revisar();
      bandeja.avisos = [_aviso(9, 'oferta_recibida')];
      await c.revisar();
      expect(c.state.actual, isA<AlertaAviso>());
      await c.close();
    });
  });

  group('AlertasEnVivoHost', () {
    late int vistas;
    late int listas;
    late List<int> abiertas;
    late List<MethodCall> vibraciones;

    setUp(() {
      vistas = 0;
      listas = 0;
      abiertas = [];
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
        theme: AgrocomThemeCampo.construir(),
        home: Scaffold(
          body: AlertasEnVivoHost(
            cubit: cubit,
            alVerSolicitud: (s) => abiertas.add(s.id),
            alVerLista: () => listas++,
            alVerAviso: (_) => vistas++,
            alCalificar: (_) {},
            child: const Center(child: Text('mapa')),
          ),
        ),
      ),
    );

    testWidgets('revisa al montarse y cada 30 s solo con la app al frente', (
      tester,
    ) async {
      await montar(tester);
      await tester.pump();
      expect(mercado.consultas, 1);

      await tester.pump(const Duration(seconds: 29));
      expect(mercado.consultas, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(mercado.consultas, 2);
      await tester.pump(const Duration(seconds: 30));
      expect(mercado.consultas, 3);

      // Segundo plano: el temporizador se detiene.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 5));
      expect(mercado.consultas, 3);

      // Vuelve al frente: revisa enseguida y retoma el ritmo.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(mercado.consultas, 4);
      await tester.pump(const Duration(seconds: 30));
      expect(mercado.consultas, 5);

      // Al cerrar sesión (se desmonta) ya no revisa.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 5));
      expect(mercado.consultas, 5);
    });

    testWidgets(
      'una solicitud nueva abre la alarma; «Ver solicitud» abre el detalle',
      (tester) async {
        mercado.lista = [_solicitud(1)];
        await montar(tester);
        await tester.pump();
        mercado.lista = [_solicitud(1), _solicitud(2, urgente: true)];
        await tester.pump(const Duration(seconds: 30));
        await tester.pumpAndSettle();

        expect(find.text('Nueva solicitud'), findsOneWidget);
        expect(find.text('Urgente'), findsOneWidget);
        expect(find.textContaining('Soya'), findsOneWidget);
        expect(find.text('Ver solicitud'), findsOneWidget);
        expect(find.text('Omitir'), findsOneWidget);
        expect(
          vibraciones.where((c) => c.method == 'HapticFeedback.vibrate'),
          isNotEmpty,
        );

        await tester.tap(find.text('Ver solicitud'));
        await tester.pumpAndSettle();
        expect(abiertas, [2]);
        expect(find.text('Nueva solicitud'), findsNothing);
        expect(cubit.state.actual, isNull);
      },
    );

    testWidgets('«Omitir» cierra la alarma sin abrir nada', (tester) async {
      mercado.lista = [_solicitud(1)];
      await montar(tester);
      await tester.pump();
      mercado.lista = [_solicitud(1), _solicitud(2)];
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(abiertas, isEmpty);
      expect(find.text('Nueva solicitud'), findsNothing);
    });

    testWidgets(
      'varias solicitudes: «N solicitudes nuevas» y lleva a la lista',
      (tester) async {
        mercado.lista = [_solicitud(1)];
        await montar(tester);
        await tester.pump();
        mercado.lista = [_solicitud(1), _solicitud(2), _solicitud(3)];
        await tester.pump(const Duration(seconds: 30));
        await tester.pumpAndSettle();

        expect(find.text('2 solicitudes nuevas'), findsOneWidget);
        await tester.tap(find.text('Ver solicitudes'));
        await tester.pumpAndSettle();
        expect(listas, 1);
        expect(abiertas, isEmpty);
      },
    );

    testWidgets('un aviso de la negociación sale como banner con «Ver»', (
      tester,
    ) async {
      await montar(tester);
      await tester.pump();
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();

      expect(find.text('Aviso 1'), findsOneWidget);
      await tester.tap(find.text('Ver'));
      await tester.pump();
      expect(vistas, 1);
      expect(find.text('Aviso 1'), findsNothing);
    });

    testWidgets('el banner se cierra solo', (tester) async {
      await montar(tester);
      await tester.pump();
      bandeja.avisos = [_aviso(1, 'oferta_recibida')];
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(find.text('Aviso 1'), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('Aviso 1'), findsNothing);
    });
  });
}
