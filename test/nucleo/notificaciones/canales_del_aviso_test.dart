import 'package:agroya/nucleo/notificaciones/data/almacenes_locales.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/sonido_de_mensajes.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Notificador implements NotificadorLocal {
  final mostradas =
      <({CategoriaAviso? categoria, bool silencioso, bool vibrar})>[];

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
    categoria: categoria,
    silencioso: silencioso,
    vibrar: vibrar,
  ));
}

class _Sonido implements SonidoDeAviso {
  int veces = 0;

  @override
  Future<void> sonarMensaje() async => veces++;
}

/// Un servidor que se puede apagar y encender, con el registro de lo que
/// recibió.
class _ServidorIntermitente implements PreferenciasDeAppRepositorio {
  _ServidorIntermitente(this.canales);

  CanalesDelAviso canales;
  bool conRed = false;
  final recibidos = <CanalesDelAviso>[];

  @override
  Future<CanalesDelAviso?> leerCanales() async {
    if (!conRed) throw StateError('sin red');
    return canales;
  }

  @override
  Future<void> guardarCanales(CanalesDelAviso nuevos) async {
    if (!conRed) throw StateError('sin red');
    recibidos.add(nuevos);
    canales = nuevos;
  }

  @override
  Future<Never> leerTema() async => throw StateError('sin red');

  @override
  Future<void> guardarTema(Object? tema) async => throw StateError('sin red');
}

class _ServidorSinRed implements PreferenciasDeAppRepositorio {
  @override
  Future<CanalesDelAviso?> leerCanales() async => throw StateError('sin red');

  @override
  Future<void> guardarCanales(CanalesDelAviso canales) async =>
      throw StateError('sin red');

  @override
  Future<Never> leerTema() async => throw StateError('sin red');

  @override
  Future<void> guardarTema(Object? tema) async => throw StateError('sin red');
}

Aviso _aviso(int id, String tipo) => Aviso(
  id: id,
  tipo: tipo,
  titulo: 'Texto $id',
  recursoTipo: 'solicitud',
  recursoId: 40 + id,
  leida: false,
  creadaEn: DateTime(2026, 12, 21, 9),
);

Bandeja _bandeja(List<Aviso> avisos) =>
    Bandeja(avisos: avisos, noLeidas: avisos.length);

void main() {
  group('PreferenciasDeAppRed: canales', () {
    test('lee sonido y vibración de GET /api/preferencias/app', () async {
      final red = PreferenciasDeAppRed(
        obtener: (_) async => {
          'preferencias': {
            'tema': 'claro',
            'idioma': 'es',
            'canales': {'sonido': false, 'vibracion': true},
          },
        },
        guardar: (_, {datos}) async => {},
      );
      expect(
        await red.leerCanales(),
        const CanalesDelAviso(sonido: false, vibracion: true),
      );
    });

    test('sin canales en la respuesta quedan encendidos (default)', () {
      expect(
        PreferenciasDeAppRed.canalesDe({
          'preferencias': {'tema': 'claro'},
        }),
        const CanalesDelAviso(),
      );
      expect(PreferenciasDeAppRed.canalesDe({}), isNull);
    });

    test('el PUT es parcial: manda solo canales', () async {
      Object? enviado;
      String? ruta;
      final red = PreferenciasDeAppRed(
        obtener: (_) async => {},
        guardar: (r, {datos}) async {
          ruta = r;
          enviado = datos;
          return {};
        },
      );
      await red.guardarCanales(
        const CanalesDelAviso(sonido: true, vibracion: false),
      );
      expect(ruta, '/api/preferencias/app');
      expect(enviado, {
        'canales': {'sonido': true, 'vibracion': false},
      });
    });
  });

  group('copia local y sincronización', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('la copia local guarda y lee; sin nada, encendidos', () async {
      final local = CanalesDelAvisoLocal();
      expect(await local.leer(), const CanalesDelAviso());
      await local.guardar(const CanalesDelAviso(sonido: false));
      expect(await local.leer(), const CanalesDelAviso(sonido: false));
    });

    test('el servidor manda y queda copiado en el teléfono', () async {
      final local = CanalesDelAvisoMemoria();
      final cuenta = CanalesDelAvisoDeCuenta(
        local: local,
        servidor: PreferenciasDeAppMemoria(
          null,
          const CanalesDelAviso(sonido: false, vibracion: false),
        ),
      );
      expect(
        await cuenta.sincronizar(),
        const CanalesDelAviso(sonido: false, vibracion: false),
      );
      expect(
        local.valor,
        const CanalesDelAviso(sonido: false, vibracion: false),
      );
    });

    test('sin red vale la copia del teléfono', () async {
      final cuenta = CanalesDelAvisoDeCuenta(
        local: CanalesDelAvisoMemoria(const CanalesDelAviso(sonido: false)),
        servidor: _ServidorSinRed(),
      );
      expect(await cuenta.sincronizar(), const CanalesDelAviso(sonido: false));
      // Elegir sin red no lanza y queda en el teléfono.
      await cuenta.elegir(const CanalesDelAviso(vibracion: false));
      expect(
        await cuenta.local.leer(),
        const CanalesDelAviso(vibracion: false),
      );
    });

    test('la elección sin red no la pisa el servidor: se envía al volver la '
        'red', () async {
      final servidor = _ServidorIntermitente(const CanalesDelAviso());
      final local = CanalesDelAvisoMemoria();
      final cuenta = CanalesDelAvisoDeCuenta(local: local, servidor: servidor);
      await cuenta.elegir(const CanalesDelAviso(sonido: false));
      expect(local.porEnviar, isTrue);
      // Sigue sin red: vale la copia local, todavía pendiente.
      expect(await cuenta.sincronizar(), const CanalesDelAviso(sonido: false));
      expect(local.porEnviar, isTrue);
      // Vuelve la red: primero el PUT pendiente, después la lectura.
      servidor.conRed = true;
      expect(await cuenta.sincronizar(), const CanalesDelAviso(sonido: false));
      expect(servidor.recibidos, [const CanalesDelAviso(sonido: false)]);
      expect(local.porEnviar, isFalse);
    });

    test('la marca de pendiente persiste en el teléfono', () async {
      final local = CanalesDelAvisoLocal();
      expect(await local.pendiente(), isFalse);
      await local.marcarPendiente(true);
      expect(await CanalesDelAvisoLocal().pendiente(), isTrue);
      await local.marcarPendiente(false);
      expect(await local.pendiente(), isFalse);
    });

    test('elegir guarda en el teléfono y en el servidor', () async {
      final servidor = PreferenciasDeAppMemoria();
      final cuenta = CanalesDelAvisoDeCuenta(
        local: CanalesDelAvisoMemoria(),
        servidor: servidor,
      );
      await cuenta.elegir(const CanalesDelAviso(sonido: false));
      expect(servidor.canales, const CanalesDelAviso(sonido: false));
      expect(await cuenta.local.pendiente(), isFalse);
    });
  });

  group('qué tipos suenan', () {
    test('oferta, contraoferta, rescisión y mensaje suenan con sonido', () {
      const canales = CanalesDelAviso();
      for (final tipo in [
        'oferta_recibida',
        'oferta_creada',
        'solicitud_rescindida',
        'mensaje_nuevo',
      ]) {
        expect(canales.suenaElTipo(tipo), isTrue, reason: tipo);
      }
    });

    test('con el sonido apagado no suenan', () {
      const canales = CanalesDelAviso(sonido: false);
      for (final tipo in [
        'oferta_recibida',
        'solicitud_rescindida',
        'mensaje_nuevo',
      ]) {
        expect(canales.suenaElTipo(tipo), isFalse, reason: tipo);
      }
    });

    test('la alarma de nueva solicitud suena siempre (ADR 0068)', () {
      expect(
        const CanalesDelAviso(
          sonido: false,
          vibracion: false,
        ).suenaElTipo('nueva_solicitud_abierta'),
        isTrue,
      );
    });
  });

  group('presentación con la app al frente', () {
    Future<_Notificador> presentar(
      CanalesDelAviso canales,
      List<Aviso> avisos,
    ) async {
      final notificador = _Notificador();
      final presentador = PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesMemoria(),
        presentados: AvisosPresentadosMemoria(),
        canalesDelAviso: CanalesDelAvisoMemoria(canales),
      );
      await presentador.presentar(_bandeja(const []));
      await presentador.presentar(_bandeja(avisos));
      return notificador;
    }

    test('con sonido, oferta y rescisión suenan en su canal', () async {
      final n = await presentar(const CanalesDelAviso(), [
        _aviso(1, 'oferta_recibida'),
        _aviso(2, 'solicitud_rescindida'),
      ]);
      expect(n.mostradas.map((m) => m.silencioso), [false, false]);
      expect(n.mostradas.map((m) => m.categoria), [
        CategoriaAviso.ofertasRecibidas,
        CategoriaAviso.rescisiones,
      ]);
    });

    test('sin sonido salen mudas, salvo la alarma', () async {
      final n = await presentar(const CanalesDelAviso(sonido: false), [
        _aviso(1, 'oferta_recibida'),
        _aviso(2, 'nueva_solicitud_abierta'),
      ]);
      expect(n.mostradas.map((m) => (m.categoria, m.silencioso)), [
        (CategoriaAviso.ofertasRecibidas, true),
        (CategoriaAviso.nuevasSolicitudes, false),
      ]);
    });

    test('sin vibración la notificación no vibra, salvo la alarma', () async {
      final n = await presentar(const CanalesDelAviso(vibracion: false), [
        _aviso(1, 'oferta_recibida'),
        _aviso(2, 'nueva_solicitud_abierta'),
      ]);
      expect(n.mostradas.map((m) => (m.categoria, m.silencioso, m.vibrar)), [
        (CategoriaAviso.ofertasRecibidas, false, false),
        (CategoriaAviso.nuevasSolicitudes, false, true),
      ]);
    });

    test('con vibración, vibra', () async {
      final n = await presentar(const CanalesDelAviso(), [
        _aviso(1, 'oferta_recibida'),
      ]);
      expect(n.mostradas.single.vibrar, isTrue);
    });

    test('el sonido del chat respeta el sonido de la cuenta', () async {
      final sonido = _Sonido();
      final copia = CanalesDelAvisoMemoria();
      final segun = SonidoDeAvisoSegunCanales(sonido, copia);
      await segun.sonarMensaje();
      copia.valor = const CanalesDelAviso(sonido: false);
      await segun.sonarMensaje();
      expect(sonido.veces, 1);
    });
  });
}
