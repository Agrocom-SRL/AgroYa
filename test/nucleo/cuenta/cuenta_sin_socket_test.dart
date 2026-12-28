// La cuenta se pone al día sin el socket (ADR 0041): con un push, con la
// consulta de la bandeja, al reconectar y, sin ningún aviso, con la consulta
// periódica mientras no está aprobada. Las lecturas cercanas se juntan y una
// respuesta vieja no pisa a una nueva.

import 'dart:async';

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/manejador_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:flutter_test/flutter_test.dart';

const _pendiente = EstadoCuenta(
  aprobacion: EstadoAprobacion.pendiente,
  puedePublicar: false,
  puedeOfertar: false,
);
const _aprobada = EstadoCuenta(aprobacion: EstadoAprobacion.aprobado);

class _Repo implements EstadoCuentaRepositorio {
  EstadoCuenta valor = _pendiente;
  int lecturas = 0;

  /// Con ella, cada lectura espera a que la prueba la responda.
  List<Completer<EstadoCuenta>>? enEspera;

  @override
  Future<EstadoCuenta> cargar() {
    lecturas++;
    final cola = enEspera;
    if (cola == null) return Future.value(valor);
    final c = Completer<EstadoCuenta>();
    cola.add(c);
    return c.future;
  }
}

class _Bandeja implements BandejaRepositorio {
  List<Aviso> avisos = [];
  bool sinRed = false;

  @override
  Future<Bandeja> leer({Object? desde}) async {
    if (sinRed) throw const SinConexion();
    return Bandeja(avisos: avisos);
  }

  @override
  Future<void> marcarLeida(int id) async {}
  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

class _Notificador implements NotificadorLocal {
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
}

Aviso _aviso(int id, String tipo, String recurso, {bool leida = false}) =>
    Aviso(
      id: id,
      tipo: tipo,
      titulo: 'x',
      recursoTipo: recurso,
      recursoId: 3,
      leida: leida,
      creadaEn: DateTime(2026, 12, 28),
    );

MensajePush _push(String tipo, String recurso, {String? categoria}) =>
    MensajePush.deDatos({
      'tipo': tipo,
      'recurso_tipo': recurso,
      'recurso_id': '3',
      'aviso_id': '71',
      'canal': 'cuenta',
      'categoria': categoria ?? 'cuenta',
    })!;

void main() {
  group('qué avisos cambian la cuenta', () {
    for (final (tipo, recurso) in const [
      ('sujeto_aprobado', 'cliente'),
      ('sujeto_rechazado', 'operador'),
      ('sujeto_suspendido', 'proveedor'),
      ('sujeto_rehabilitado', 'cliente'),
      ('sujeto_dado_de_baja', 'operador'),
      ('sujeto_aprobado', 'dron'),
      ('cuenta_en_espera', 'cliente'),
      ('cuenta_fuera_de_espera', 'operador'),
      ('documentos_pendientes', 'cliente'),
      ('verificacion_rechazada', 'documento'),
      ('documento_por_vencer', 'documento'),
      ('documento_vencido', 'documento'),
      ('dron_principal_cambiado', 'dron'),
      ('cambio_de_datos_aprobado', 'solicitud_cambio_datos'),
      ('cambio_de_datos_rechazado', 'solicitud_cambio_datos'),
      ('restriccion_aplicada', 'solicitud'),
      ('restriccion_levantada', 'solicitud'),
      ('tipo_que_todavia_no_existe', 'recurso_nuevo'),
    ]) {
      test('$tipo de $recurso, por push y en la bandeja', () {
        expect(_push(tipo, recurso).cambiaLaCuenta, isTrue);
        expect(_aviso(1, tipo, recurso).cambiaLaCuenta, isTrue);
      });
    }

    for (final (tipo, recurso, categoria) in const [
      ('oferta_recibida', 'solicitud', 'ofertas_recibidas'),
      ('mensaje_nuevo', 'solicitud', 'mensajes'),
      ('nueva_solicitud_abierta', 'solicitud', 'nuevas_solicitudes'),
      ('ticket_respondido', 'ticket', 'soporte'),
      ('calificacion_registrada', 'solicitud', 'trabajo'),
    ]) {
      test('$tipo no', () {
        expect(
          _push(tipo, recurso, categoria: categoria).cambiaLaCuenta,
          isFalse,
        );
        expect(_aviso(1, tipo, recurso).cambiaLaCuenta, isFalse);
      });
    }
  });

  group('con el socket caído', () {
    late BusDeCambios bus;
    late _Repo repo;
    late EstadoCuentaCubit cubit;

    Future<void> montar(WidgetTester tester) async {
      bus = BusDeCambios();
      repo = _Repo();
      cubit = EstadoCuentaCubit.deLaSesion(repo, bus);
      addTearDown(() {
        unawaited(cubit.close());
        bus.cerrar();
      });
      await cubit.cargar();
      expect(cubit.state.aprobada, isFalse);
      expect(repo.lecturas, 1);
    }

    testWidgets('el push de la aprobación relee la cuenta', (tester) async {
      await montar(tester);
      final fuente = FuenteDePushMemoria();
      final manejador = ManejadorDePush(fuente: fuente, bus: bus);
      await manejador.iniciar();
      repo.valor = _aprobada;
      fuente.recibir(_push('sujeto_aprobado', 'cliente'));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
      expect(repo.lecturas, 2);

      // Tocar uno desde la bandeja del sistema también.
      repo.valor = _pendiente;
      fuente.tocar(_push('sujeto_suspendido', 'cliente'));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isFalse);
      unawaited(manejador.detener());
    });

    testWidgets('la consulta relee con un aviso nuevo, aunque ya esté leído '
        'y presentado, y una sola vez', (tester) async {
      await montar(tester);
      final bandeja = _Bandeja()
        ..avisos = [_aviso(5, 'documentos_pendientes', 'cliente')];
      final presentados = AvisosPresentadosMemoria();
      final revisor = RevisorAvisos(
        bandeja: bandeja,
        presentador: PresentadorAvisos(
          notificador: _Notificador(),
          preferencias: PreferenciasCanalesMemoria(),
          presentados: presentados,
        ),
        bus: bus,
      );
      await revisor.revisar();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, 1, reason: 'lo que ya estaba no relee');

      await presentados.guardar({5, 9});
      bandeja.avisos = [
        _aviso(9, 'sujeto_aprobado', 'cliente', leida: true),
        ...bandeja.avisos,
      ];
      repo.valor = _aprobada;
      await revisor.revisar();
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
      expect(repo.lecturas, 2);

      await revisor.revisar();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, 2);
    });

    testWidgets('si la primera consulta falló, la siguiente no da por visto '
        'lo que llegó mientras tanto', (tester) async {
      await montar(tester);
      final bandeja = _Bandeja()..sinRed = true;
      final revisor = RevisorAvisos(
        bandeja: bandeja,
        presentador: PresentadorAvisos(
          notificador: _Notificador(),
          preferencias: PreferenciasCanalesMemoria(),
          presentados: AvisosPresentadosMemoria(),
        ),
        bus: bus,
      );
      await expectLater(revisor.revisar(), throwsA(isA<SinConexion>()));
      bandeja
        ..sinRed = false
        ..avisos = [_aviso(9, 'sujeto_aprobado', 'cliente')];
      repo.valor = _aprobada;
      await revisor.revisar();
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
    });

    testWidgets('sin ningún aviso, la consulta periódica relee solo mientras '
        'no está aprobada y avisa a las demás pantallas', (tester) async {
      await montar(tester);
      var avisos = 0;
      final sub = bus.cuentaActualizada.listen((_) => avisos++);
      bus.publicarConsultaPeriodica();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, 2);
      expect(avisos, 0);

      repo.valor = _aprobada;
      bus.publicarConsultaPeriodica();
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
      expect(avisos, 1);

      final antes = repo.lecturas;
      bus.publicarConsultaPeriodica();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, antes);
      unawaited(sub.cancel());
    });

    testWidgets('socket, push y consulta casi a la vez son una lectura', (
      tester,
    ) async {
      await montar(tester);
      repo.valor = _aprobada;
      bus.publicarCuentaActualizada();
      await tester.pump(const Duration(milliseconds: 100));
      bus
        ..publicarCuentaActualizada()
        ..publicarPrimerPlano()
        ..publicarConsultaPeriodica();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, 2);
      expect(cubit.state.aprobada, isTrue);
    });

    testWidgets('una respuesta vieja no pisa a una más nueva', (tester) async {
      await montar(tester);
      final cola = repo.enEspera = [];
      unawaited(cubit.cargar());
      unawaited(cubit.cargar());
      cola[1].complete(_aprobada);
      await tester.pump();
      expect(cubit.state.aprobada, isTrue);
      cola[0].complete(_pendiente);
      await tester.pump();
      expect(cubit.state.aprobada, isTrue);
    });

    testWidgets('al reconectar tras una caída relee la cuenta', (tester) async {
      await montar(tester);
      final canal = CanalEnVivoMemoria();
      final puente = PuenteSocket(
        canal: canal,
        bus: bus,
        idDeUsuario: () async => 7,
      );
      await puente.iniciar();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.lecturas, 1, reason: 'conectó a tiempo: nada que reponer');
      canal.caer();
      await tester.pump();
      repo.valor = _aprobada;
      await canal.conectar();
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
      expect(repo.lecturas, 2);
      unawaited(puente.detener());
    });

    testWidgets('la primera conexión tardía relee la cuenta', (tester) async {
      await montar(tester);
      var ahora = DateTime(2026, 12, 28, 12);
      final id = Completer<int?>();
      final puente = PuenteSocket(
        canal: CanalEnVivoMemoria(),
        bus: bus,
        idDeUsuario: () => id.future,
        reloj: () => ahora,
      );
      unawaited(puente.iniciar());
      ahora = ahora.add(const Duration(seconds: 40));
      repo.valor = _aprobada;
      id.complete(7);
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.aprobada, isTrue);
      unawaited(puente.detener());
    });
  });
}
