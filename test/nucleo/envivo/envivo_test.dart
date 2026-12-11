import 'dart:async';
import 'dart:convert';

import 'package:agroya/nucleo/entorno/config_reverb.dart';
import 'package:agroya/nucleo/envivo/data/canal_en_vivo_pusher.dart';
import 'package:agroya/nucleo/envivo/data/trama_pusher.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:flutter_test/flutter_test.dart';

class _Conexion implements ConexionSocket {
  final entrada = StreamController<String>();
  final enviados = <String>[];
  @override
  Stream<String> get mensajes => entrada.stream;
  @override
  void enviar(String t) => enviados.add(t);
  @override
  Future<void> cerrar() async => entrada.close();
}

String _conectado() => jsonEncode({
  'event': 'pusher:connection_established',
  'data': jsonEncode({'socket_id': '1.2', 'activity_timeout': 30}),
});

void main() {
  group('PuenteSocket', () {
    late CanalEnVivoMemoria canal;
    late BusDeCambios bus;
    late PuenteSocket puente;
    setUp(() {
      canal = CanalEnVivoMemoria();
      bus = BusDeCambios();
      puente = PuenteSocket(canal: canal, bus: bus, idDeUsuario: () async => 7);
    });

    test('evento solicitud.cambio llega al bus', () async {
      final recibidos = <CambioDeSolicitud>[];
      bus.cambios.listen(recibidos.add);
      await puente.iniciar();
      expect(canal.canalesSuscritos, {'private-usuario.7'});
      canal.emitir(
        const EventoEnVivo(
          canal: 'private-usuario.7',
          evento: 'solicitud.cambio',
          datos: {'solicitud_id': 42, 'estado': 'adjudicada', 'tipo': 'x'},
        ),
      );
      canal.emitir(
        const EventoEnVivo(
          canal: 'private-usuario.7',
          evento: 'solicitud.cambio',
          datos: {'solicitud_id': 42, 'tipo': 'mensaje_nuevo'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(recibidos[0].fuente, FuenteDeCambio.socket);
      expect(recibidos[0].estado, 'adjudicada');
      expect(recibidos[1].esMensaje, isTrue);
    });

    test('evento avisos.retirados llega al bus y avisa a la bandeja', () async {
      final retirados = <int>[];
      var bandejas = 0;
      bus.avisosRetirados.listen(retirados.add);
      bus.bandejaCambio.listen((_) => bandejas++);
      await puente.iniciar();
      canal.emitir(
        const EventoEnVivo(
          canal: 'private-usuario.7',
          evento: 'avisos.retirados',
          datos: {'solicitud_id': 42, 'ocurrido_en': '2026-12-08T15:04:05Z'},
        ),
      );
      canal.emitir(
        const EventoEnVivo(
          canal: 'private-usuario.7',
          evento: 'avisos.retirados',
          datos: {'ocurrido_en': 'x'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(retirados, [42]);
      expect(bandejas, 1);
    });

    test(
      'si el id falló al iniciar, se reintenta al volver a primer plano',
      () async {
        var llamadas = 0;
        final p = PuenteSocket(
          canal: canal,
          bus: bus,
          idDeUsuario: () async {
            llamadas++;
            if (llamadas == 1) throw Exception('sin red');
            return 7;
          },
        );
        await p.iniciar();
        expect(canal.canalesSuscritos, isEmpty);
        expect(canal.estado, EstadoCanal.apagado);
        await p.alVolverAPrimerPlano();
        expect(canal.canalesSuscritos, {'private-usuario.7'});
        expect(canal.estado, EstadoCanal.conectado);
      },
    );

    test('reconexión publica la relectura', () async {
      var relecturas = 0;
      bus.alVolverAPrimerPlano.listen((_) => relecturas++);
      await puente.iniciar();
      canal.caer();
      await Future<void>.delayed(Duration.zero);
      expect(puente.conectado.value, isFalse);
      await puente.alVolverAPrimerPlano();
      await Future<void>.delayed(Duration.zero);
      expect(relecturas, 1);
      expect(puente.conectado.value, isTrue);
    });

    test('sin configuración queda apagado y sin errores', () async {
      final apagado = CanalEnVivoMemoria(habilitado: false);
      final p = PuenteSocket(
        canal: apagado,
        bus: bus,
        idDeUsuario: () async => 7,
      );
      await p.iniciar();
      expect(apagado.conexiones, 0);
      expect(
        const ConfigReverb(
          clave: '',
          host: 'x.com',
          puerto: 443,
          esquema: 'wss',
          origen: 'https://x.com',
        ).habilitado,
        isFalse,
      );
      expect(
        const ConfigReverb(
          clave: 'k',
          host: 'x.com',
          puerto: 80,
          esquema: 'ws',
          origen: 'https://x.com',
        ).habilitado,
        isFalse,
      );
    });

    test('cerrar sesión desuscribe y cierra', () async {
      await puente.iniciar();
      await puente.detener();
      expect(canal.canalesSuscritos, isEmpty);
      expect(canal.cerrado, isTrue);
    });
  });

  group('CanalEnVivoPusher', () {
    test('firma, suscribe, entrega eventos y responde ping', () async {
      final c = _Conexion();
      Map<String, String>? cabeceras;
      final canal = CanalEnVivoPusher(
        uri: Uri.parse('ws://localhost:8080/app/k'),
        origen: 'http://localhost:8000',
        autorizar: (s, ch) async => 'k:firma-$s',
        conector: (u, h) async {
          cabeceras = h;
          return c;
        },
      );
      final eventos = <EventoEnVivo>[];
      canal.eventos.listen(eventos.add);
      await canal.suscribir('private-usuario.1');
      await canal.conectar();
      c.entrada.add(_conectado());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cabeceras, {'Origin': 'http://localhost:8000'});
      expect(canal.estado, EstadoCanal.conectado);
      final sub = jsonDecode(c.enviados.single) as Map<String, dynamic>;
      expect(sub['event'], 'pusher:subscribe');
      expect(sub['data'], {
        'channel': 'private-usuario.1',
        'auth': 'k:firma-1.2',
      });
      c.entrada.add(jsonEncode({'event': 'pusher:ping', 'data': {}}));
      c.entrada.add(
        jsonEncode({
          'event': 'solicitud.cambio',
          'channel': 'private-usuario.1',
          'data': jsonEncode({'solicitud_id': 3}),
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.enviados.last, TramaPusher.pong());
      expect(eventos.single.datos['solicitud_id'], 3);
      await canal.cerrar();
    });

    test('pusher:error 4009 y cierre del servidor reconectan', () async {
      final conexiones = <_Conexion>[];
      final canal = CanalEnVivoPusher(
        uri: Uri.parse('ws://localhost:8080/app/k'),
        origen: 'http://localhost',
        autorizar: (s, ch) async => 'a',
        espera: (_) => const Duration(milliseconds: 5),
        conector: (u, h) async {
          final c = _Conexion();
          conexiones.add(c);
          return c;
        },
      );
      await canal.conectar();
      conexiones.first.entrada.add(
        jsonEncode({
          'event': 'pusher:error',
          'data': jsonEncode({'code': 4009, 'message': 'x'}),
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(canal.estado, EstadoCanal.conectando);
      unawaited(conexiones.first.entrada.close());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(conexiones.length, 2);
      await canal.cerrar();
    });

    test('403 al autorizar no reintenta en bucle', () async {
      final c = _Conexion();
      var llamadas = 0;
      final canal = CanalEnVivoPusher(
        uri: Uri.parse('ws://localhost:8080/app/k'),
        origen: 'http://localhost',
        autorizar: (s, ch) async {
          llamadas++;
          throw const AutorizacionDenegada();
        },
        conector: (u, h) async => c,
      );
      await canal.suscribir('private-solicitud.9');
      await canal.conectar();
      c.entrada.add(_conectado());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(llamadas, 1);
      expect(c.enviados, isEmpty);
      await canal.cerrar();
    });

    test('caída reconecta con espera', () async {
      final conexiones = <_Conexion>[];
      final canal = CanalEnVivoPusher(
        uri: Uri.parse('ws://localhost:8080/app/k'),
        origen: 'http://localhost',
        autorizar: (s, ch) async => 'a',
        espera: (_) => const Duration(milliseconds: 5),
        conector: (u, h) async {
          final c = _Conexion();
          conexiones.add(c);
          return c;
        },
      );
      await canal.conectar();
      unawaited(conexiones.first.entrada.close());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(conexiones.length, 2);
      await canal.cerrar();
    });
  });

  test('esperaCreciente tiene tope', () {
    expect(CanalEnVivoPusher.esperaCreciente(0), const Duration(seconds: 1));
    expect(CanalEnVivoPusher.esperaCreciente(20), const Duration(seconds: 60));
  });
}
