// `solicitud_republicada`: el operador rescindió el trabajo al eliminar su
// cuenta y la solicitud del cliente se volvió a publicar como una copia
// nueva. El aviso cae en «Rescisiones», tiene texto propio y lleva a la
// solicitud nueva, no a la rescindida.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/manejador_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json({Object? copia = 91}) => {
  'id': 5,
  'tipo': 'solicitud_republicada',
  'titulo': 'Volvimos a publicar tu solicitud #91.',
  'recurso_tipo': 'solicitud',
  'recurso_id': 40,
  'leida': false,
  'creada_en': '2026-12-21T10:00:00-04:00',
  'estado': 'cancelada',
  'datos': {'solicitud_republicada_en': copia},
};

class _Notificador implements NotificadorLocal {
  final mostradas = <({String titulo, String cuerpo, String? carga})>[];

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
  }) async => mostradas.add((titulo: titulo, cuerpo: cuerpo, carga: carga));
}

void main() {
  test('cae en «Rescisiones» y en el canal de ofertas', () {
    expect(
      CategoriaAviso.deTipo('solicitud_republicada'),
      CategoriaAviso.rescisiones,
    );
    expect(CategoriaAviso.conoceElTipo('solicitud_republicada'), isTrue);
    expect(CanalAviso.deTipo('solicitud_republicada'), CanalAviso.ofertas);
    expect(
      CategoriaAviso.deDatos({'tipo': 'solicitud_republicada'}),
      CategoriaAviso.rescisiones,
    );
  });

  test('lee el id de la copia de `datos` y lleva a ella sin estado', () {
    final aviso = Aviso.deJson(_json())!;
    expect(aviso.esRepublicada, isTrue);
    expect(aviso.recursoId, 40);
    expect(aviso.datos!.solicitudRepublicadaEn, 91);
    expect(
      aviso.destino,
      const DestinoAviso('solicitud', 91, tipoDeAviso: 'solicitud_republicada'),
    );
  });

  test('el id de la copia como texto también sirve', () {
    expect(Aviso.deJson(_json(copia: '91'))!.datos!.solicitudRepublicadaEn, 91);
  });

  test('sin el id de la copia lleva a la rescindida', () {
    final aviso = Aviso.deJson(_json(copia: null))!;
    expect(aviso.datos, isNull);
    expect(aviso.destino.id, 40);
    expect(aviso.destino.estado, 'cancelada');
  });

  test('otro tipo con el mismo dato no cambia de destino', () {
    final json = _json()..['tipo'] = 'solicitud_rescindida';
    expect(Aviso.deJson(json)!.destino.id, 40);
  });

  test('cambia el destino: no se suprime con la negociación abierta', () {
    expect(suprimeConNegociacionAbierta(Aviso.deJson(_json())!), isFalse);
  });

  test(
    'la notificación del sistema usa el texto propio y abre la copia',
    () async {
      final notificador = _Notificador();
      final presentados = AvisosPresentadosMemoria();
      await presentados.guardar({});
      final presentador = PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesMemoria(),
        presentados: presentados,
      );
      final aviso = Aviso.deJson(_json())!;
      await presentador.presentar(Bandeja(avisos: [aviso], noLeidas: 1));
      final textos = AppLocalizationsEs();
      final mostrada = notificador.mostradas.single;
      expect(mostrada.titulo, textos.avisoSolicitudRepublicadaTitulo);
      expect(mostrada.cuerpo, textos.avisoSolicitudRepublicadaTexto);
      expect(mostrada.cuerpo, contains('operador'));
      expect(
        DestinoAviso.deCarga(mostrada.carga),
        const DestinoAviso(
          'solicitud',
          91,
          tipoDeAviso: 'solicitud_republicada',
        ),
      );
    },
  );

  group('push', () {
    final datos = {
      'tipo': 'solicitud_republicada',
      'recurso_tipo': 'solicitud',
      'recurso_id': '40',
      'estado_solicitud': 'cancelada',
      'solicitud_republicada_en': '91',
    };

    test('lee el id de la copia de `data`', () {
      final m = MensajePush.deDatos(datos)!;
      expect(m.recursoId, 40);
      expect(m.solicitudRepublicadaEn, 91);
      expect(m.categoria, CategoriaAviso.rescisiones);
      expect(m.destino.id, 91);
      expect(m.destino.estado, isNull);
    });

    test('al tocarlo abre la solicitud nueva', () async {
      final bus = BusDeCambios();
      final fuente = FuenteDePushMemoria();
      final manejador = ManejadorDePush(fuente: fuente, bus: bus);
      final toques = <DestinoAviso>[];
      manejador.toques.listen(toques.add);
      await manejador.iniciar();
      fuente.tocar(MensajePush.deDatos(datos)!);
      await Future<void>.delayed(Duration.zero);
      expect(toques, [
        const DestinoAviso(
          'solicitud',
          91,
          tipoDeAviso: 'solicitud_republicada',
        ),
      ]);
      await manejador.detener();
      bus.cerrar();
    });
  });
}
