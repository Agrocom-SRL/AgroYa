import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/presentation/dron_gestion_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_drones.dart';

final _datos = DatosDron(
  marca: 'DJI',
  modelo: 'Agras T40',
  capacidadTanqueL: Decimal.parse('40'),
);

void main() {
  late DronesFalso repo;

  DronGestionCubit cubit({Dron? dron}) =>
      DronGestionCubit(repo, AppLocalizationsEs(), dron: dron);

  setUp(() => repo = DronesFalso());

  group('alta', () {
    test('registra el dron sin pedir fotos y lo entrega (ADR 0063)', () async {
      final c = cubit();
      await c.enviar(_datos);
      expect(repo.llamadas, ['registrar']);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      expect(c.state.registrado!.id, 'n50');
      expect(c.state.enviando, isFalse);
      await c.close();
    });

    test('un 422 por campo queda en erroresPorCampo y no termina', () async {
      repo.falla = const OperacionRechazada(
        'Datos inválidos.',
        codigo: 422,
        errores: {'capacidad_tanque_l': 'La capacidad debe ser mayor a 0.'},
      );
      final c = cubit();
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      expect(
        c.state.erroresPorCampo['capacidad_tanque_l'],
        'La capacidad debe ser mayor a 0.',
      );
      expect(c.state.mensaje, isNull);
      // Corrige y reintenta: ahora sí registra.
      await c.enviar(_datos);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      await c.close();
    });

    test('un 409 sale como mensaje general', () async {
      repo.falla = const OperacionRechazada(
        'El proveedor no admite altas.',
        codigo: 409,
      );
      final c = cubit();
      await c.enviar(_datos);
      expect(c.state.mensaje, 'El proveedor no admite altas.');
      expect(c.state.erroresPorCampo, isEmpty);
      await c.close();
    });

    test('sin conexión lo dice y se puede reintentar', () async {
      repo.falla = const SinConexion();
      final c = cubit();
      await c.enviar(_datos);
      expect(c.state.mensaje, contains('Sin conexión'));
      expect(c.state.enviando, isFalse);
      await c.enviar(_datos);
      expect(c.state.terminado, isTrue);
      await c.close();
    });
  });

  group('edición', () {
    test('un dron pendiente se actualiza sin reenviar', () async {
      final d = dronDePrueba('3', aprobacion: EstadoAprobacion.pendiente);
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.enviar(_datos);
      expect(repo.llamadas, ['actualizar:3']);
      expect(c.state.resultado, ResultadoGestionDron.guardado);
      await c.close();
    });

    test('uno rechazado se corrige y se reenvía', () async {
      final d = dronDePrueba('4', aprobacion: EstadoAprobacion.rechazado);
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.enviar(_datos);
      expect(repo.llamadas, ['actualizar:4', 'reenviar:4']);
      expect(c.state.resultado, ResultadoGestionDron.reenviado);
      await c.close();
    });

    test('un reenvío que falla no repite la corrección', () async {
      final d = dronDePrueba('6', aprobacion: EstadoAprobacion.rechazado);
      final repo3 = _FallaAlReenviar([d]);
      final c = DronGestionCubit(repo3, AppLocalizationsEs(), dron: d);
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      repo3.fallar = false;
      await c.enviar(_datos);
      expect(c.state.resultado, ResultadoGestionDron.reenviado);
      expect(repo3.llamadas.where((l) => l == 'actualizar:6'), hasLength(1));
      await c.close();
    });
  });
}

class _FallaAlReenviar extends DronesFalso {
  _FallaAlReenviar(super.drones);

  bool fallar = true;

  @override
  Future<void> reenviar(String dronId) async {
    if (fallar) throw const SinConexion();
    return super.reenviar(dronId);
  }
}
