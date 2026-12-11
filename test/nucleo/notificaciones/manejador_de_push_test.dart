import 'package:agroya/nucleo/entorno/config_firebase.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_por_estado.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/manejador_de_push.dart';
import 'package:agroya/nucleo/notificaciones/presentation/escucha_toques_notificacion.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_de_push_firebase.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

MensajePush _push(
  String tipo, {
  int id = 7,
  String? estado,
  int? aviso,
  String recurso = 'solicitud',
}) => MensajePush(
  tipo: tipo,
  recursoTipo: recurso,
  recursoId: id,
  estado: estado,
  avisoId: aviso,
);

Future<void> _bombear() => Future<void>.delayed(Duration.zero);

void main() {
  late BusDeCambios bus;
  late FuenteDePushMemoria fuente;
  late ManejadorDePush manejador;
  late List<CambioDeSolicitud> cambios;
  late int bandejas;

  setUp(() async {
    bus = BusDeCambios();
    fuente = FuenteDePushMemoria();
    manejador = ManejadorDePush(fuente: fuente, bus: bus);
    cambios = [];
    bandejas = 0;
    bus.cambios.listen(cambios.add);
    bus.bandejaCambio.listen((_) => bandejas++);
    await manejador.iniciar();
  });

  tearDown(() async {
    await manejador.detener();
    bus.cerrar();
  });

  test(
    'primer plano publica el cambio en el bus y avisa a la campana',
    () async {
      fuente.recibir(_push('solicitud_adjudicada', estado: 'adjudicada'));
      await _bombear();
      expect(cambios, hasLength(1));
      expect(cambios.single.fuente, FuenteDeCambio.push);
      expect(cambios.single.estado, 'adjudicada');
      expect(cambios.single.tipoDeAviso, 'solicitud_adjudicada');
      expect(bandejas, 1);
      expect(fuente.preparaciones, 1);
    },
  );

  test('un mensaje nuevo se publica como mensaje', () async {
    fuente.recibir(_push('mensaje_nuevo'));
    await _bombear();
    expect(cambios.single.esMensaje, isTrue);
  });

  test('no repite lo que ya llegó por el socket', () async {
    bus.publicarCambio(
      7,
      fuente: FuenteDeCambio.socket,
      tipoDeAviso: 'oferta_recibida',
    );
    await _bombear();
    fuente.recibir(_push('oferta_recibida'));
    await _bombear();
    expect(cambios, hasLength(1));
    expect(cambios.single.fuente, FuenteDeCambio.socket);
  });

  test('no repite el mismo aviso por id', () async {
    fuente
      ..recibir(_push('oferta_recibida', aviso: 5))
      ..recibir(_push('oferta_recibida', aviso: 5));
    await _bombear();
    expect(cambios, hasLength(1));
  });

  test('un push de oferta o ticket solo avisa a la campana', () async {
    fuente.recibir(_push('oferta_recibida', recurso: 'oferta'));
    await _bombear();
    expect(cambios, isEmpty);
    expect(bandejas, 1);
  });

  test('el toque emite el destino con tipo y estado', () async {
    final destinos = <DestinoAviso>[];
    manejador.toques.listen(destinos.add);
    fuente.tocar(_push('solicitud_finalizada', estado: 'finalizada'));
    fuente.tocar(_push('solicitud_adjudicada', estado: 'adjudicada'));
    fuente.tocar(_push('oferta_recibida', estado: 'con_ofertas'));
    fuente.tocar(_push('mensaje_nuevo'));
    await _bombear();
    expect(destinos.map((d) => destinoPorEstado(d.estado)), [
      DestinoDeSolicitud.trabajoParaCalificar,
      DestinoDeSolicitud.trabajo,
      DestinoDeSolicitud.negociacion,
      DestinoDeSolicitud.detalle,
    ]);
    expect(destinos.last.esMensaje, isTrue);
  });

  test('el push inicial se atiende una sola vez', () async {
    final b = BusDeCambios();
    final f = FuenteDePushMemoria(
      mensajeInicial: _push('solicitud_finalizada', estado: 'finalizada'),
    );
    final m = ManejadorDePush(fuente: f, bus: b);
    final destinos = <DestinoAviso>[];
    m.toques.listen(destinos.add);
    await m.iniciar();
    await m.iniciar();
    await _bombear();
    expect(destinos, hasLength(1));
    expect(destinos.single.estado, 'finalizada');
    await m.detener();
    b.cerrar();
  });

  test('sin Firebase configurado la fuente es nula y no falla', () async {
    const sin = ConfigFirebase(
      apiKey: '',
      appId: '',
      messagingSenderId: '',
      projectId: '',
    );
    final f = FuenteDePushFirebase.segun(sin);
    expect(f, isA<FuenteDePushNula>());
    await f.preparar();
    expect(await f.inicial(), isNull);
    expect(await f.enPrimerPlano.isEmpty, isTrue);
  });

  test('deDatos lee el data del servidor y descarta lo incompleto', () {
    final m = MensajePush.deDatos({
      'tipo': 'solicitud_finalizada',
      'recurso_tipo': 'solicitud',
      'recurso_id': '12',
      'aviso_id': '3',
      'estado_solicitud': 'finalizada',
    });
    expect(m?.recursoId, 12);
    expect(m?.avisoId, 3);
    expect(m?.estado, 'finalizada');
    expect(MensajePush.deDatos({'tipo': 'x'}), isNull);
  });

  testWidgets('el widget abre el destino del toque y del inicial', (
    tester,
  ) async {
    final b = BusDeCambios();
    final f = FuenteDePushMemoria(
      mensajeInicial: _push('mensaje_nuevo', id: 4),
    );
    final abiertos = <DestinoAviso>[];
    await tester.pumpWidget(
      EscuchaToquesNotificacion(
        control: null,
        fuentePush: f,
        bus: b,
        alTocar: abiertos.add,
        child: const SizedBox(),
      ),
    );
    await tester.pump();
    f.tocar(_push('solicitud_adjudicada', id: 9, estado: 'adjudicada'));
    await tester.pump();
    expect(abiertos.map((d) => d.id), [4, 9]);
    expect(abiertos.first.esMensaje, isTrue);
    await tester.pumpWidget(const SizedBox());
    b.cerrar();
  });

  group('alarma de nueva solicitud', () {
    test('tocar el push de la alarma abre directo esa solicitud', () async {
      final destinos = <DestinoAviso>[];
      manejador.toques.listen(destinos.add);
      final alarma = MensajePush.deDatos({
        'tipo': 'nueva_solicitud_abierta',
        'recurso_tipo': 'solicitud',
        'recurso_id': '42',
        'estado_solicitud': 'abierta',
        'categoria': 'nuevas_solicitudes',
        'alarma': '1',
      })!;
      expect(alarma.alarma, isTrue);

      fuente.tocar(alarma);
      await _bombear();

      expect(destinos.single.tipo, 'solicitud');
      expect(destinos.single.id, 42);
      expect(destinos.single.tipoDeAviso, 'nueva_solicitud_abierta');
    });

    test('sin recurso_tipo ni recurso_id, usa data.carga', () {
      final m = MensajePush.deDatos({
        'tipo': 'nueva_solicitud_abierta',
        'carga': 'solicitud:77',
        'alarma': '1',
      })!;
      expect((m.recursoTipo, m.recursoId), ('solicitud', 77));
    });
  });
}
