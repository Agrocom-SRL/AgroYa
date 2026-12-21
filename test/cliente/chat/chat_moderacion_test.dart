// Moderación en el chat del cliente: el mapeo de los campos nuevos (con y sin
// ellos), el estado del cubit (flags del servidor, cerrado por bloqueo,
// reportado por mí, 409 chat_cerrado) y el evento en vivo.

import 'package:agroya/cliente/chat/data/chat_red.dart';
import 'package:agroya/nucleo/chat/presentation/chat_cubit.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

const _ruta = '/api/solicitudes/42/mensajes';

Map<String, dynamic> _m(int id, {bool propio = false, Map? extra}) => {
  'id': id,
  'uuid_cliente': 'u-$id',
  'solicitud_id': 42,
  'autor_rol': propio ? 'cliente' : 'proveedor',
  'propio': propio,
  'tipo': 'texto',
  'texto': 'm$id',
  'creado_en': '2026-12-08T10:0$id:00-04:00',
  ...?extra,
};

void main() {
  late EntornoRed e;
  late ChatRed repo;

  setUp(() {
    e = EntornoRed();
    repo = ChatRed(e.http);
  });

  test('un JSON sin los campos nuevos queda con valores seguros', () async {
    e.servidor.responder(
      'GET',
      _ruta,
      cuerpo: {
        'mensajes': [_m(1)],
        'cursor': 1,
        'solo_lectura': false,
      },
    );
    final p = await repo.mensajes('42');
    final m = p.mensajes.single;
    expect(m.oculto, isFalse);
    expect(m.puedeReportar, isFalse);
    expect(m.reportadoPorMi, isFalse);
    expect(p.moderacion.puedeBloquear, isFalse);
    expect(p.moderacion.puedeReportar, isFalse);
    expect(p.moderacion.cerradoPorBloqueo, isFalse);
    expect(p.moderacion.bloqueoId, isNull);
  });

  test('lee los campos nuevos del mensaje y de la conversación', () async {
    e.servidor.responder(
      'GET',
      _ruta,
      cuerpo: {
        'mensajes': [
          _m(
            1,
            extra: {
              'puede_reportar': true,
              'reportado_por_mi': true,
              'oculto': false,
            },
          ),
          _m(
            2,
            extra: {
              'oculto': true,
              'texto': 'Mensaje oculto por moderación.',
              'tipo': 'foto',
            },
          ),
        ],
        'cursor': 2,
        'solo_lectura': true,
        'cerrado_por_bloqueo': true,
        'bloqueaste': true,
        'bloqueo_id': 4,
        'puede_bloquear': false,
        'puede_reportar': true,
      },
    );
    final p = await repo.mensajes('42');
    expect(p.soloLectura, isTrue);
    expect(p.mensajes[0].puedeReportar, isTrue);
    expect(p.mensajes[0].reportadoPorMi, isTrue);
    expect(p.mensajes[1].oculto, isTrue);
    expect(p.moderacion.cerradoPorBloqueo, isTrue);
    expect(p.moderacion.bloqueaste, isTrue);
    expect(p.moderacion.bloqueoId, 4);
    expect(p.moderacion.puedeDesbloquear, isTrue);
    expect(p.moderacion.puedeReportar, isTrue);
  });

  group('ChatCubit', () {
    test('toma los flags del servidor y marca lo reportado', () async {
      e.servidor.responder(
        'GET',
        _ruta,
        cuerpo: {
          'mensajes': [
            _m(1, extra: {'puede_reportar': true}),
          ],
          'cursor': 1,
          'solo_lectura': false,
          'puede_bloquear': true,
          'puede_reportar': true,
        },
      );
      final cubit = ChatCubit(
        lado: LadoChat.cliente,
        repositorio: repo,
        solicitudId: '42',
      );
      await cubit.cargar();
      expect(cubit.state.moderacion.puedeBloquear, isTrue);
      expect(cubit.state.moderacion.puedeReportar, isTrue);
      expect(cubit.state.mensajes.single.reportadoPorMi, isFalse);
      cubit.marcarReportado('1');
      expect(cubit.state.mensajes.single.reportadoPorMi, isTrue);
      await cubit.close();
    });

    test('cerrado por bloqueo: solo lectura y se puede desbloquear', () async {
      e.servidor.responder(
        'GET',
        _ruta,
        cuerpo: {
          'mensajes': [_m(1)],
          'cursor': 1,
          'solo_lectura': true,
          'cerrado_por_bloqueo': true,
          'bloqueaste': true,
          'bloqueo_id': 9,
          'puede_bloquear': false,
        },
      );
      final cubit = ChatCubit(
        lado: LadoChat.cliente,
        repositorio: repo,
        solicitudId: '42',
      );
      await cubit.cargar();
      expect(cubit.state.soloLectura, isTrue);
      expect(cubit.state.moderacion.cerradoPorBloqueo, isTrue);
      expect(cubit.state.moderacion.bloqueoId, 9);
      expect(cubit.state.moderacion.puedeDesbloquear, isTrue);
      await cubit.close();
    });

    test('un 409 chat_cerrado al enviar vuelve a leer el estado', () async {
      e.servidor.responder(
        'GET',
        _ruta,
        secuencia: [
          {
            'mensajes': [_m(1)],
            'cursor': 1,
            'solo_lectura': false,
            'puede_bloquear': true,
          },
          {
            'mensajes': <Object>[],
            'cursor': 1,
            'solo_lectura': true,
            'cerrado_por_bloqueo': true,
            'puede_bloquear': false,
          },
        ],
      );
      e.servidor.responder(
        'POST',
        _ruta,
        codigo: 409,
        cuerpo: {'message': 'Chat cerrado', 'codigo': 'chat_cerrado'},
      );
      final cubit = ChatCubit(
        lado: LadoChat.cliente,
        repositorio: repo,
        solicitudId: '42',
      );
      await cubit.cargar();
      expect(cubit.state.soloLectura, isFalse);
      expect(await cubit.enviar('hola'), isFalse);
      // La relectura corre sola: se espera a que el estado la refleje.
      for (
        var i = 0;
        i < 50 && !cubit.state.moderacion.cerradoPorBloqueo;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(cubit.state.fallo, FalloMensaje.cerrado);
      expect(cubit.state.soloLectura, isTrue);
      expect(cubit.state.moderacion.cerradoPorBloqueo, isTrue);
      expect(cubit.state.moderacion.puedeBloquear, isFalse);
      await cubit.close();
    });
  });

  test('en vivo, puede_reportar no vale para el autor', () async {
    e.servidor.responder(
      'GET',
      _ruta,
      cuerpo: {'mensajes': <Object>[], 'cursor': null, 'solo_lectura': false},
    );
    final canal = CanalEnVivoMemoria();
    final puente = PuenteSocket(
      canal: canal,
      bus: BusDeCambios(),
      idDeUsuario: () async => 7,
    );
    await puente.iniciar();
    final cubit = ChatCubit(
      lado: LadoChat.cliente,
      repositorio: repo,
      solicitudId: '42',
      puente: puente,
      proveedorId: () async => 9,
    );
    await cubit.cargar();
    await cubit.seguirEnVivo();
    Future<void> emitir(int id, String rol) async {
      canal.emitir(
        EventoEnVivo(
          canal: 'private-conversacion.42.9',
          evento: 'mensaje.nuevo',
          datos: {
            'solicitud_id': 42,
            'mensaje': _m(id, extra: {'puede_reportar': true, 'propio': false})
              ..['autor_rol'] = rol,
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);
    }

    await emitir(3, 'cliente');
    await emitir(4, 'proveedor');
    final propio = cubit.state.mensajes.firstWhere((m) => m.id == '3');
    final ajeno = cubit.state.mensajes.firstWhere((m) => m.id == '4');
    expect(propio.propio, isTrue);
    expect(propio.puedeReportar, isFalse);
    expect(ajeno.propio, isFalse);
    expect(ajeno.puedeReportar, isTrue);
    await cubit.close();
    await puente.detener();
  });
}
