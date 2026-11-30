import 'dart:async';

import 'package:agrocom_field/nucleo/marketplace/dominio/geo.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/buscador_lugares.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/lugar.dart';
import 'package:agrocom_field/nucleo/ubicacion/presentation/buscador_lugares_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

const _sanMatias = Lugar(
  nombre: 'San Matías',
  tipo: TipoLugar.localidad,
  punto: GeoPunto(-16.36, -58.4),
  departamento: 'Santa Cruz',
  provincia: 'Ángel Sandoval',
);

/// Responde lo que la prueba decide, cuando lo decide.
class _BuscadorControlado implements BuscadorLugares {
  final pedidos = <String, Completer<List<Lugar>>>{};

  @override
  Future<List<Lugar>> buscar(String texto, {int limite = 8}) =>
      (pedidos[texto] = Completer<List<Lugar>>()).future;
}

void main() {
  test('con menos de dos letras no busca ni muestra nada', () async {
    final buscador = _BuscadorControlado();
    final cubit = BuscadorLugaresCubit(buscador);
    await cubit.buscar('s');
    expect(buscador.pedidos, isEmpty);
    expect(cubit.state.texto, 's');
    expect(cubit.state.resultados, isEmpty);
    expect(cubit.state.sinResultados, isFalse);
    await cubit.close();
  });

  test('busca y distingue «sin resultados» de «todavía no»', () async {
    final buscador = _BuscadorControlado();
    final cubit = BuscadorLugaresCubit(buscador);
    final primera = cubit.buscar('san mat');
    buscador.pedidos['san mat']!.complete([_sanMatias]);
    await primera;
    expect(cubit.state.resultados, [_sanMatias]);

    final segunda = cubit.buscar('xyz');
    expect(cubit.state.sinResultados, isFalse);
    buscador.pedidos['xyz']!.complete(const []);
    await segunda;
    expect(cubit.state.sinResultados, isTrue);
    await cubit.close();
  });

  test('si dos búsquedas se cruzan, queda la del último texto', () async {
    final buscador = _BuscadorControlado();
    final cubit = BuscadorLugaresCubit(buscador);
    final vieja = cubit.buscar('sa');
    final nueva = cubit.buscar('san mat');
    buscador.pedidos['san mat']!.complete([_sanMatias]);
    await nueva;
    buscador.pedidos['sa']!.complete(const []);
    await vieja;
    expect(cubit.state.texto, 'san mat');
    expect(cubit.state.resultados, [_sanMatias]);
    await cubit.close();
  });

  test('un fallo del índice se marca como fallo', () async {
    final buscador = _BuscadorControlado();
    final cubit = BuscadorLugaresCubit(buscador);
    final b = cubit.buscar('san');
    buscador.pedidos['san']!.completeError(StateError('sin archivo'));
    await b;
    expect(cubit.state.fallo, isTrue);
    expect(cubit.state.sinResultados, isFalse);
    await cubit.close();
  });

  test('elegir deja el nombre y cierra la lista; limpiar vacía', () async {
    final buscador = _BuscadorControlado();
    final cubit = BuscadorLugaresCubit(buscador);
    final b = cubit.buscar('san mat');
    buscador.pedidos['san mat']!.complete([_sanMatias]);
    await b;
    cubit.elegir(_sanMatias);
    expect(cubit.state.texto, 'San Matías');
    expect(cubit.state.resultados, isEmpty);
    expect(cubit.state.sinResultados, isFalse);
    cubit.limpiar();
    expect(cubit.state.texto, '');
    await cubit.close();
  });
}
