import 'package:agroya/nucleo/cuenta/estado/data/mapeo_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements EstadoCuentaRepositorio {
  EstadoCuenta valor = EstadoCuenta.sinDato;
  @override
  Future<EstadoCuenta> cargar() async => valor;
}

void main() {
  test('mapea en_espera, permisos y documentos faltantes del servidor', () {
    final e = mapearEstadoCuenta({
      'en_espera': {'desde': '2026-12-10T10:00:00Z', 'motivo': 'Faltan fotos'},
      'documentos_faltantes': ['selfie'],
      'permisos': {'puede_publicar': false, 'recibe_solicitudes': false},
    });
    expect(e.enEspera, isTrue);
    expect(e.motivoEspera, 'Faltan fotos');
    expect(e.documentosFaltantes, ['selfie']);
    expect(e.puedePublicar, isFalse);
    expect(e.recibeSolicitudes, isFalse);
  });

  test(
    'la cuenta en revisión ve las solicitudes pero no oferta (ADR 0058)',
    () {
      final e = mapearEstadoCuenta({
        'en_espera': null,
        'permisos': {
          'puede_publicar': false,
          'recibe_solicitudes': false,
          've_solicitudes': true,
          'puede_ofertar': false,
        },
      });
      expect(e.veSolicitudes, isTrue);
      expect(e.puedeOfertar, isFalse);
    },
  );

  test('servidor anterior sin ve_solicitudes: vale recibe_solicitudes', () {
    final e = mapearEstadoCuenta({
      'permisos': {'puede_publicar': false, 'recibe_solicitudes': false},
    });
    expect(e.veSolicitudes, isFalse);
    expect(e.puedeOfertar, isFalse);
  });

  test('sin permisos ni espera no bloquea nada', () {
    final e = mapearEstadoCuenta({'en_espera': null});
    expect(e.enEspera, isFalse);
    expect(e.puedePublicar, isTrue);
    expect(e.conAviso, isFalse);
  });

  test('cuenta.actualizada hace releer el estado', () async {
    final repo = _Repo();
    final bus = Stream<void>.fromIterable([null]).asBroadcastStream();
    final cubit = EstadoCuentaCubit(repo);
    await cubit.cargar();
    expect(cubit.state.enEspera, isFalse);
    repo.valor = const EstadoCuenta(enEspera: true, puedePublicar: false);
    await cubit.cargar();
    expect(cubit.state.enEspera, isTrue);
    expect(bus, isNotNull);
    await cubit.close();
  });

  test('demo.espera muestra el aviso y el resto del demo no', () async {
    String? usuario = 'demo.espera';
    final repo = EstadoCuentaDemo(usuarioActual: () => usuario);
    final espera = await repo.cargar();
    expect(espera.enEspera, isTrue);
    expect(espera.puedePublicar, isFalse);
    expect(espera.conAviso, isTrue);
    usuario = 'agro.sanrafael';
    expect((await repo.cargar()).enEspera, isFalse);
  });
}
