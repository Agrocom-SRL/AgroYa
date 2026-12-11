import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/trabajo/presentation/rescision_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TrabajoDemo repo;
  late RescisionCubit cubit;

  setUp(() {
    repo = TrabajoDemo();
    cubit = RescisionCubit(repositorio: repo, solicitudId: 16);
  });
  tearDown(() => cubit.close());

  test('carga la consecuencia antes de dejar confirmar', () async {
    expect(cubit.state.fase, FaseRescision.cargando);
    await cubit.cargar();
    expect(cubit.state.fase, FaseRescision.lista);
    expect(cubit.state.causa, CausaRescision.propia);
    expect(cubit.state.consecuencia?.tramo, TramoRescision.cercana);
  });

  test('sin red al cargar no se puede confirmar a ciegas', () async {
    repo.falla = const SinConexion();
    await cubit.cargar();
    expect(cubit.state.fase, FaseRescision.error);
    expect(cubit.state.fallo?.sinRed, isTrue);
    expect(await cubit.rescindir('Motivo suficiente'), isFalse);
    expect(repo.rescisiones, isEmpty);
  });

  test('un rechazo al cargar guarda el código del servidor', () async {
    repo.falla = const OperacionRechazada('x', motivo: 'usar_rescindir');
    await cubit.cargar();
    expect(cubit.state.fase, FaseRescision.error);
    expect(cubit.state.fallo?.motivo, 'usar_rescindir');
  });

  test('elegir causa cambia la consecuencia mostrada', () async {
    await cubit.cargar();
    cubit.elegirCausa(CausaRescision.fuerzaMayor);
    expect(cubit.state.consecuencia?.provisional, isTrue);
  });

  test('rescinde enviando la versión que vio la persona', () async {
    await cubit.cargar();
    expect(await cubit.rescindir('Motivo suficiente'), isTrue);
    expect(cubit.state.fase, FaseRescision.rescindida);
    expect(repo.rescisiones.single.version, 'v1');
    expect(repo.rescisiones.single.causa, CausaRescision.propia);
  });

  test('si la consecuencia cambió, muestra la nueva y no escribe', () async {
    await cubit.cargar();
    repo.versionVigente = 'v2';
    expect(await cubit.rescindir('Motivo suficiente'), isFalse);
    expect(cubit.state.cambio, isTrue);
    expect(cubit.state.consecuencia?.version, 'v2');
    expect(repo.rescisiones, isEmpty);
    expect(await cubit.rescindir('Motivo suficiente'), isTrue);
    expect(repo.rescisiones.single.version, 'v2');
  });

  test('sin red o rechazo al confirmar deja reintentar', () async {
    await cubit.cargar();
    repo.falla = const SinConexion();
    expect(await cubit.rescindir('Motivo suficiente'), isFalse);
    expect(cubit.state.fallo?.sinRed, isTrue);
    expect(cubit.state.fase, FaseRescision.lista);
    repo.falla = const OperacionRechazada(
      'No',
      motivo: 'estado_no_permite_rescindir',
    );
    expect(await cubit.rescindir('Motivo suficiente'), isFalse);
    expect(cubit.state.fallo?.motivo, 'estado_no_permite_rescindir');
    expect(cubit.state.enviando, isFalse);
  });
}
