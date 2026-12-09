// Un aviso que el servidor ya no devuelve (la solicitud dejó de estar
// disponible) desaparece de la bandeja en memoria al releerla, y el contador
// baja. Nada se borra por regla de la app: la API decide.

import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

Aviso _aviso(int id, String tipo, int solicitud) => Aviso(
  id: id,
  tipo: tipo,
  titulo: 'Aviso $id',
  recursoTipo: 'solicitud',
  recursoId: solicitud,
  leida: false,
  creadaEn: DateTime(2026, 12, 8, 10),
);

class _Repo implements BandejaRepositorio {
  List<Aviso> avisos = [];
  int noLeidas = 0;

  @override
  Future<Bandeja> leer({Object? desde}) async =>
      Bandeja(avisos: [...avisos], noLeidas: noLeidas);

  @override
  Future<void> marcarLeida(int id) async {}

  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async =>
      const MarcadoDeAvisos(marcadas: 0, sinLeer: 0);
}

void main() {
  test('al releer, el aviso retirado sale y baja el contador', () async {
    final repo = _Repo()
      ..noLeidas = 2
      ..avisos = [
        _aviso(1, 'nueva_solicitud_abierta', 42),
        _aviso(2, 'oferta_recibida', 42),
      ];
    final cubit = BandejaCubit(repo);
    addTearDown(cubit.close);
    await cubit.cargar();
    expect(cubit.state.visibles, hasLength(2));
    expect(cubit.state.noLeidas, 2);

    repo
      ..noLeidas = 1
      ..avisos = [_aviso(2, 'oferta_recibida', 42)];
    await cubit.cargar();
    expect(cubit.state.visibles.map((a) => a.id), [2]);
    expect(cubit.state.noLeidas, 1);
  });
}
