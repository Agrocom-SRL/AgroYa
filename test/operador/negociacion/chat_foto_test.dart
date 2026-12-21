import 'dart:typed_data';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/marketplace/ui/foto_remota.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/chat/presentation/chat_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_operador/ayudas.dart';

class _Repo implements ChatRepositorio {
  final claves = <String>[];
  Object? falla;

  @override
  Future<MensajeChat> enviarFoto(
    String solicitudId, {
    required Uint8List bytes,
    required String claveCliente,
    String? pie,
  }) async {
    claves.add(claveCliente);
    if (falla != null) throw falla!;
    return MensajeChat(
      id: '9',
      claveCliente: claveCliente,
      propio: true,
      texto: pie ?? '',
      creadoEn: DateTime(2026, 12, 8, 10),
      tipo: TipoMensajeChat.foto,
      ruta: '/api/mensajes/9/archivo',
    );
  }

  @override
  Future<PaginaMensajes> mensajes(
    String s, {
    String? despues,
    String? antes,
  }) async => const PaginaMensajes(mensajes: []);

  @override
  Future<void> marcarLeidos(String s, String cursor) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('el mapeo distingue foto y sistema', () {
    final base = {
      'id': 1,
      'uuid_cliente': 'u',
      'solicitud_id': 5,
      'propio': false,
      'texto': 'x',
      'creado_en': '2026-12-08T10:00:00Z',
    };
    final foto = MapeoNegociacion.mensaje({
      ...base,
      'tipo': 'foto',
      'url': '/api/mensajes/1/archivo',
    });
    expect(foto.tipo, TipoMensajeChat.foto);
    expect(foto.ruta, '/api/mensajes/1/archivo');
    final sistema = MapeoNegociacion.mensaje({
      ...base,
      'tipo': 'sistema',
      'evento': 'solicitud_adjudicada',
    });
    expect(sistema.tipo, TipoMensajeChat.sistema);
    expect(sistema.evento, 'solicitud_adjudicada');
  });

  test('enviar una foto la agrega sin duplicar', () async {
    final repo = _Repo();
    final cubit = ChatCubit(
      repositorio: repo,
      solicitudId: '5',
      lado: LadoChat.proveedor,
    );
    final bytes = Uint8List.fromList([1, 2, 3]);
    expect(await cubit.enviarFoto(bytes, pie: 'lote'), isTrue);
    expect(cubit.state.mensajes, hasLength(1));
    expect(cubit.state.fotoPendiente, isNull);
    expect(cubit.state.mensajes.single.tipo, TipoMensajeChat.foto);
    await cubit.close();
  });

  test('un fallo de red conserva la clave y el reintento no duplica', () async {
    final repo = _Repo()..falla = const SinConexion();
    final cubit = ChatCubit(
      repositorio: repo,
      solicitudId: '5',
      lado: LadoChat.proveedor,
    );
    final bytes = Uint8List.fromList([1, 2, 3]);
    expect(await cubit.enviarFoto(bytes), isFalse);
    expect(cubit.state.fallo, FalloMensaje.sinConexion);
    repo.falla = null;
    expect(await cubit.enviarFoto(bytes), isTrue);
    expect(repo.claves.toSet(), hasLength(1));
    expect(cubit.state.mensajes, hasLength(1));
    await cubit.close();
  });

  test('chat_cerrado deja el chat en solo lectura', () async {
    final repo = _Repo()
      ..falla = const OperacionRechazada(
        'cerrado',
        codigo: 409,
        motivo: 'chat_cerrado',
      );
    final cubit = ChatCubit(
      repositorio: repo,
      solicitudId: '5',
      lado: LadoChat.proveedor,
    );
    expect(await cubit.enviarFoto(Uint8List(2)), isFalse);
    expect(cubit.state.soloLectura, isTrue);
    expect(cubit.state.fallo, FalloMensaje.cerrado);
    await cubit.close();
  });

  test('evidencia_muy_grande (422) muestra el mensaje del servidor', () async {
    final repo = _Repo()
      ..falla = const OperacionRechazada('Foto muy pesada', codigo: 422);
    final cubit = ChatCubit(
      repositorio: repo,
      solicitudId: '5',
      lado: LadoChat.proveedor,
    );
    expect(await cubit.enviarFoto(Uint8List(2)), isFalse);
    expect(cubit.state.fallo, FalloMensaje.rechazado);
    expect(cubit.state.motivoFallo, 'Foto muy pesada');
    expect(cubit.state.soloLectura, isFalse);
    await cubit.close();
  });

  testWidgets('tocar la foto del chat la abre en el visor con zoom', (
    tester,
  ) async {
    tester.view.physicalSize = telefonoGrande * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final e = EntornoNegociacion();
    e.almacenNegociacion.agregarMensaje(
      77,
      MensajeChat(
        id: '3',
        claveCliente: 'u3',
        propio: false,
        texto: 'Así queda el punto de carga',
        creadoEn: relojFijo(),
        tipo: TipoMensajeChat.foto,
        ruta: 'assets/imagenes/fondo_dron_pulverizando.jpg',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        builder: (context, child) => e.dependencias.proveer(child: child!),
        home: const ChatConClientePantalla(solicitudId: 77),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VisorFotosCampo), findsNothing);
    await tester.tap(find.byType(FotoRemota));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(VisorFotosCampo), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);
  });
}
