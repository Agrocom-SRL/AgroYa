import 'dart:async';

import 'package:agroya/cliente/cultivos/presentation/cultivos_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

CultivosCubit _cubit(CultivosControlado repo) => CultivosCubit(repo);

void main() {
  late CultivosControlado repo;

  setUp(() {
    repo = CultivosControlado([
      propiedadDe('1', 'Soya', '120'),
      propiedadDe('2', '', '30'),
    ]);
  });

  test('carga las propiedades y las sugerencias', () async {
    final cubit = _cubit(repo);
    expect(cubit.state, isA<CultivosCargando>());
    await cubit.cargar();
    final s = cubit.state as CultivosListos;
    expect(s.propiedades, hasLength(2));
    expect(s.sugerencias.map((c) => c.nombre), ['Soya', 'Maíz']);
    expect(s.grupos.single.nombres, ['Lote 1']);
    await cubit.close();
  });

  test('sin red la carga queda fallida con sinConexion', () async {
    repo.falloCarga = const SinConexion();
    final cubit = _cubit(repo);
    await cubit.cargar();
    expect((cubit.state as CultivosFallidos).sinConexion, isTrue);
    repo.falloCarga = StateError('x');
    await cubit.cargar();
    expect((cubit.state as CultivosFallidos).sinConexion, isFalse);
    await cubit.close();
  });

  test('asignar guarda en el servidor y actualiza la lista', () async {
    final cubit = _cubit(repo);
    await cubit.cargar();
    expect(await cubit.asignar('2', '  Quinua '), isTrue);
    final s = cubit.state as CultivosListos;
    expect(s.enviando, isFalse);
    expect(s.propiedad('2')!.cultivo, 'Quinua');
    expect(s.grupos.map((g) => g.nombre), containsAll(['Soya', 'Quinua']));
    await cubit.close();
  });

  test('quitar manda null y la propiedad deja el grupo', () async {
    final cubit = _cubit(repo);
    await cubit.cargar();
    expect(await cubit.asignar('1', null), isTrue);
    expect(repo.asignados.single, ('1', null));
    expect((cubit.state as CultivosListos).grupos, isEmpty);
    await cubit.close();
  });

  test('mientras envía marca enviando y no acepta otro envío', () async {
    final cubit = _cubit(repo);
    await cubit.cargar();
    repo.asignarPendiente = Completer<void>();
    final primero = cubit.asignar('2', 'Trigo');
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as CultivosListos).enviando, isTrue);
    expect(await cubit.asignar('1', 'Maíz'), isFalse);
    repo.asignarPendiente!.complete();
    expect(await primero, isTrue);
    expect(repo.asignados, hasLength(1));
    await cubit.close();
  });

  test('un fallo deja el motivo y no cambia la lista', () async {
    final cubit = _cubit(repo);
    await cubit.cargar();
    repo.falloAsignar = const SinConexion();
    expect(await cubit.asignar('2', 'Trigo'), isFalse);
    var s = cubit.state as CultivosListos;
    expect(s.fallo!.sinConexion, isTrue);
    expect(s.enviando, isFalse);
    expect(s.propiedad('2')!.cultivo, '');

    repo.falloAsignar = const OperacionRechazada('Cultivo no válido.');
    expect(await cubit.asignar('2', 'Trigo'), isFalse);
    s = cubit.state as CultivosListos;
    expect(s.fallo!.mensaje, 'Cultivo no válido.');

    cubit.limpiarFallo();
    expect((cubit.state as CultivosListos).fallo, isNull);
    await cubit.close();
  });
}
