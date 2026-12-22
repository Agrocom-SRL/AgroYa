import 'package:agroya/nucleo/notificaciones/domain/alarma_de_datos.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:flutter_test/flutter_test.dart';

class _Notificador implements NotificadorLocal {
  final mostradas = <(int, String, CategoriaAviso?, String?)>[];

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
  }) async => mostradas.add((id, titulo, categoria, carga));
}

MensajePush _push(Map<String, dynamic> extra) => MensajePush.deDatos({
  'tipo': 'nueva_solicitud_abierta',
  'recurso_tipo': 'solicitud',
  'recurso_id': '42',
  'categoria': 'nuevas_solicitudes',
  ...extra,
})!;

void main() {
  late _Notificador notificador;
  setUp(() => notificador = _Notificador());

  test(
    'el modo solo datos arma la alarma y su toque abre la solicitud',
    () async {
      final mostrada = await mostrarAlarmaDeDatos(
        _push({'alarma': '1', 'titulo': 'Nueva solicitud', 'cuerpo': '12 ha'}),
        notificador,
        conNotificacionDelSistema: false,
      );
      expect(mostrada, isTrue);
      final (id, titulo, categoria, carga) = notificador.mostradas.single;
      expect(id, idNotificacionAlarma);
      expect(titulo, 'Nueva solicitud');
      expect(categoria, CategoriaAviso.nuevasSolicitudes);
      expect(DestinoAviso.deCarga(carga), const DestinoAviso('solicitud', 42));
    },
  );

  test('si el sistema ya la muestra, la app no la duplica', () async {
    expect(
      await mostrarAlarmaDeDatos(
        _push({'alarma': '1', 'titulo': 'Nueva', 'cuerpo': 'x'}),
        notificador,
        conNotificacionDelSistema: true,
      ),
      isFalse,
    );
    expect(notificador.mostradas, isEmpty);
  });

  test('lo que no es alarma, o no trae texto, no se muestra', () async {
    expect(
      await mostrarAlarmaDeDatos(
        _push({'titulo': 'Nueva', 'cuerpo': 'x'}),
        notificador,
        conNotificacionDelSistema: false,
      ),
      isFalse,
    );
    expect(
      await mostrarAlarmaDeDatos(
        _push({'alarma': '1'}),
        notificador,
        conNotificacionDelSistema: false,
      ),
      isFalse,
    );
    expect(notificador.mostradas, isEmpty);
  });
}
