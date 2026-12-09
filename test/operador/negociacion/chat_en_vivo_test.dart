import 'dart:async';
import 'dart:typed_data';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/chat_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements MensajesRepositorio {
  String? ultimaClave;
  final _envio = Completer<MensajeChat>();

  void liberar() => _envio.complete(
    MensajeChat(
      id: 7,
      uuidCliente: ultimaClave!,
      solicitudId: 42,
      propio: true,
      texto: 'hola',
      creadoEn: DateTime(2026, 12, 8, 13),
    ),
  );

  @override
  Future<MensajeChat> enviar(
    int solicitudId, {
    required String uuidCliente,
    required String texto,
  }) {
    ultimaClave = uuidCliente;
    return _envio.future;
  }

  final _envioFoto = Completer<MensajeChat>();
  String? claveFoto;

  void liberarFoto() => _envioFoto.complete(
    MensajeChat(
      id: 8,
      uuidCliente: claveFoto!,
      solicitudId: 42,
      propio: true,
      texto: '',
      creadoEn: DateTime(2026, 12, 8, 14),
      tipo: TipoMensajeChat.foto,
      ruta: '/api/mensajes/8/archivo',
    ),
  );

  @override
  Future<MensajeChat> enviarFoto(
    int solicitudId, {
    required String uuidCliente,
    required Uint8List bytes,
    String? pie,
  }) {
    claveFoto = uuidCliente;
    return _envioFoto.future;
  }

  @override
  MensajeChat? mensajeDeEvento(Map<String, dynamic> j) => MensajeChat(
    id: j['id'] as int,
    uuidCliente: '${j['uuid_cliente']}',
    solicitudId: 42,
    propio: j['propio'] == true,
    texto: '${j['texto']}',
    creadoEn: DateTime.parse('${j['creado_en']}'),
    tipo: switch (j['tipo']) {
      'foto' => TipoMensajeChat.foto,
      'sistema' => TipoMensajeChat.sistema,
      _ => TipoMensajeChat.texto,
    },
    evento: j['evento'] as String?,
    ruta: j['url'] as String?,
  );

  @override
  Future<PaginaMensajes> leer(
    int solicitudId, {
    int? despues,
    int? antes,
  }) async => PaginaMensajes(
    mensajes: [
      MensajeChat(
        id: 1,
        uuidCliente: 'u1',
        solicitudId: 42,
        propio: true,
        texto: 'hola',
        creadoEn: DateTime(2026, 12, 8, 10),
      ),
    ],
  );

  @override
  Future<void> marcarLeidos(int solicitudId, {required int hasta}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _evento(int id, String rol, String hora) => {
  'solicitud_id': 42,
  'mensaje': {
    'id': id,
    'uuid_cliente': null,
    'texto': 'm$id',
    'propio': false,
    'autor_rol': rol,
    'creado_en': '2026-12-08T$hora:00:00',
  },
};

void main() {
  late _Repo repo;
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
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    repo = _Repo();
    cubit = ChatCubit(
      repo,
      42,
      l10n,
      puente: puente,
      proveedorId: () async => 9,
    );
    await cubit.iniciar();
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

  test('suscribe, agrega una vez y deduce propio por autor_rol', () async {
    expect(canal.canalesSuscritos, contains('private-conversacion.42.9'));
    await emitir(_evento(2, 'cliente', '11'));
    await emitir(_evento(2, 'cliente', '11'));
    await emitir(_evento(3, 'proveedor', '12'));
    expect(cubit.state.mensajes.map((m) => m.id), [1, 2, 3]);
    expect(cubit.state.mensajes[1].propio, isFalse);
    expect(cubit.state.mensajes[2].propio, isTrue);
  });

  test('el duplicado del propio POST no se repite; orden por fecha', () async {
    await emitir(_evento(1, 'proveedor', '10'));
    await emitir(_evento(5, 'cliente', '09'));
    expect(cubit.state.mensajes.map((m) => m.id), [5, 1]);
  });

  test('el eco con el mismo uuid_cliente reemplaza al «Enviando…»', () async {
    final envio = cubit.enviar('hola');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.pendiente, 'hola');
    final clave = repo.ultimaClave;
    await emitir({
      'solicitud_id': 42,
      'mensaje': {
        'id': 7,
        'uuid_cliente': clave,
        'texto': 'hola',
        'propio': false,
        'autor_rol': 'proveedor',
        'creado_en': '2026-12-08T13:00:00',
      },
    });
    expect(cubit.state.pendiente, isNull);
    expect(cubit.state.mensajes.where((m) => m.id == 7), hasLength(1));
    repo.liberar();
    await envio;
    expect(cubit.state.pendiente, isNull);
  });

  test('un mensaje.nuevo de foto o de sistema se agrega con su tipo', () async {
    await emitir({
      'solicitud_id': 42,
      'mensaje': {
        'id': 10,
        'uuid_cliente': null,
        'texto': 'Así queda',
        'propio': false,
        'autor_rol': 'cliente',
        'tipo': 'foto',
        'url': '/api/mensajes/10/archivo',
        'creado_en': '2026-12-08T11:00:00',
      },
    });
    await emitir({
      'solicitud_id': 42,
      'mensaje': {
        'id': 11,
        'uuid_cliente': null,
        'texto': 'Trabajo adjudicado',
        'propio': false,
        'autor_rol': 'sistema',
        'tipo': 'sistema',
        'evento': 'solicitud_adjudicada',
        'creado_en': '2026-12-08T12:00:00',
      },
    });
    final foto = cubit.state.mensajes.firstWhere((m) => m.id == 10);
    expect(foto.tipo, TipoMensajeChat.foto);
    expect(foto.ruta, '/api/mensajes/10/archivo');
    final sis = cubit.state.mensajes.firstWhere((m) => m.id == 11);
    expect(sis.tipo, TipoMensajeChat.sistema);
    expect(sis.evento, 'solicitud_adjudicada');
  });

  test(
    'el eco de mi foto (mismo uuid_cliente) no duplica la burbuja',
    () async {
      final envio = cubit.enviarFoto(Uint8List.fromList([1, 2, 3]));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.fotoPendiente, isNotNull);
      await emitir({
        'solicitud_id': 42,
        'mensaje': {
          'id': 8,
          'uuid_cliente': repo.claveFoto,
          'texto': '',
          'propio': false,
          'autor_rol': 'proveedor',
          'tipo': 'foto',
          'url': '/api/mensajes/8/archivo',
          'creado_en': '2026-12-08T14:00:00',
        },
      });
      repo.liberarFoto();
      expect(await envio, isTrue);
      expect(cubit.state.fotoPendiente, isNull);
      expect(cubit.state.mensajes.where((m) => m.id == 8), hasLength(1));
      expect(
        cubit.state.mensajes.where((m) => m.tipo == TipoMensajeChat.foto),
        hasLength(1),
      );
    },
  );

  test('se desuscribe al cerrar y sin puente no falla', () async {
    await cubit.close();
    expect(canal.canalesSuscritos, {'private-usuario.7'});
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    final sin = ChatCubit(_Repo(), 42, l10n);
    await sin.seguirEnVivo();
    await sin.iniciar();
    expect(sin.state.mensajes, hasLength(1));
    await sin.close();
  });
}
