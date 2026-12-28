import 'package:agroya/cliente/cultivos/presentation/cultivos_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

void main() {
  late SolicitudesControladas repo;
  late CultivosCubit c;

  setUp(() {
    repo = SolicitudesControladas([solicitudDe('1', 'Soya', '10')]);
    c = CultivosCubit(repo);
  });
  tearDown(() => c.close());

  test('arma los cultivos y sigue los cambios de las solicitudes', () async {
    c.cargar();
    await pumpEventQueue();
    expect((c.state as CultivosListos).grupos.single.nombre, 'Soya');
    repo.cambios.add([
      solicitudDe('1', 'Soya', '10'),
      solicitudDe('2', 'Trigo', '40'),
    ]);
    await pumpEventQueue();
    expect((c.state as CultivosListos).grupos.map((g) => g.nombre), [
      'Trigo',
      'Soya',
    ]);
  });

  test('distingue la falta de red y se recupera al reintentar', () async {
    repo.falloCarga = const SinConexion();
    c.cargar();
    await pumpEventQueue();
    expect((c.state as CultivosFallidos).sinConexion, isTrue);
    repo.falloCarga = StateError('x');
    c.cargar();
    await pumpEventQueue();
    expect((c.state as CultivosFallidos).sinConexion, isFalse);
    repo.falloCarga = null;
    c.cargar();
    expect(c.state, isA<CultivosCargando>());
    await pumpEventQueue();
    expect(c.state, isA<CultivosListos>());
  });
}
