import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/chat/presentation/chat_cubit.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements ChatRepositorio {
  final propio = MensajeChat(
    id: '1',
    texto: 'hola',
    creadoEn: DateTime(2026, 12, 8, 10),
    propio: true,
  );

  @override
  MensajeChat? mensajeDeEvento(Map<String, dynamic> j) => MensajeChat(
    id: '${j['id']}',
    texto: '${j['texto']}',
    creadoEn: DateTime.parse('${j['creado_en']}'),
    propio: j['propio'] == true,
  );

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) async => PaginaMensajes(mensajes: [propio], cursor: '1');

  @override
  Future<void> marcarLeidos(String solicitudId, String cursor) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _evento(int id, String rol, String hora) => {
  'solicitud_id': 42,
  'mensaje': {
    'id': id,
    'texto': 'm$id',
    'propio': false,
    'autor_rol': rol,
    'creado_en': '2026-12-08T$hora:00:00',
  },
};

void main() {
  late CanalEnVivoMemoria canal;
  late PuenteSocket puente;
  late ChatCubit cubit;

  setUp(() async {
    canal = CanalEnVivoMemoria();
    puente = PuenteSocket(
      canal: canal,
      bus: BusDeCambios(),
      idDeUsuario: () async => 7,
    );
    await puente.iniciar();
    cubit = ChatCubit(
      lado: LadoChat.cliente,
      repositorio: _Repo(),
      solicitudId: '42',
      puente: puente,
      proveedorId: () async => 9,
    );
    await cubit.cargar();
    await cubit.seguirEnVivo();
  });

  tearDown(() async {
    await cubit.close();
    await puente.detener();
  });

  Future<void> emitir(Map<String, dynamic> d) async {
    canal.emitir(
      EventoEnVivo(
        canal: 'private-conversacion.42.9',
        evento: 'mensaje.nuevo',
        datos: d,
      ),
    );
    await Future<void>.delayed(Duration.zero);
  }

  test('se suscribe a la conversación y se desuscribe al cerrar', () async {
    expect(canal.canalesSuscritos, contains('private-conversacion.42.9'));
    await cubit.close();
    expect(
      canal.canalesSuscritos,
      isNot(contains('private-conversacion.42.9')),
    );
  });

  test(
    'un mensaje entrante se agrega una vez y propio sale del autor',
    () async {
      await emitir(_evento(2, 'proveedor', '11'));
      await emitir(_evento(2, 'proveedor', '11'));
      await emitir(_evento(3, 'cliente', '12'));
      expect(cubit.state.mensajes.map((m) => m.id), ['1', '2', '3']);
      expect(cubit.state.mensajes[1].propio, isFalse);
      expect(cubit.state.mensajes[2].propio, isTrue);
    },
  );

  test(
    'el duplicado del propio POST no se repite y se ordena por fecha',
    () async {
      await emitir(_evento(1, 'cliente', '10'));
      await emitir(_evento(5, 'proveedor', '09'));
      expect(cubit.state.mensajes.map((m) => m.id), ['5', '1']);
    },
  );

  test('sin puente ni proveedor no falla', () async {
    final sin = ChatCubit(
      lado: LadoChat.cliente,
      repositorio: _Repo(),
      solicitudId: '42',
    );
    await sin.seguirEnVivo();
    await sin.cargar();
    expect(sin.state.mensajes, hasLength(1));
    await sin.close();
  });
}
