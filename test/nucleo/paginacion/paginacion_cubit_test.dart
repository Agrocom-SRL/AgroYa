import 'dart:async';

import 'package:agrocom_field/nucleo/marketplace/dominio/falla.dart';
import 'package:agrocom_field/nucleo/paginacion/pagina_demo.dart';
import 'package:agrocom_field/nucleo/paginacion/pagina_de.dart';
import 'package:agrocom_field/nucleo/paginacion/paginacion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Servidor falso de tres páginas de dos elementos: `desde` es el número de
/// página (`null` = la primera).
class _Servidor {
  final pedidos = <Object?>[];
  Object? falla;
  Completer<void>? compuerta;

  Future<PaginaDe<int>> pagina(Object? desde) async {
    pedidos.add(desde);
    await compuerta?.future;
    final f = falla;
    if (f != null) throw f;
    final n = (desde as int?) ?? 1;
    return PaginaDe(
      items: [n * 10, n * 10 + 1],
      siguiente: n < 3 ? n + 1 : null,
    );
  }
}

void main() {
  test('carga la primera página y expone si hay más', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    expect(c.state.cargandoInicial, isTrue);
    await c.cargarInicial();
    expect(c.state.items, [10, 11]);
    expect(c.state.cargandoInicial, isFalse);
    expect(c.state.hayMas, isTrue);
    expect(s.pedidos, [null]);
    await c.close();
  });

  test('pide la siguiente página con el valor que dio el servidor', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    await c.cargarInicial();
    await c.cargarMas();
    expect(c.state.items, [10, 11, 20, 21]);
    expect(s.pedidos, [null, 2]);
    await c.close();
  });

  test('fin de lista: tras la última página ya no pide más', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    await c.cargarInicial();
    await c.cargarMas();
    await c.cargarMas();
    expect(c.state.hayMas, isFalse);
    await c.cargarMas();
    expect(s.pedidos, [null, 2, 3]);
    expect(c.state.items, hasLength(6));
    await c.close();
  });

  test('no duplica pedidos mientras uno sigue en curso', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    await c.cargarInicial();
    s.compuerta = Completer<void>();
    final primera = c.cargarMas();
    final segunda = c.cargarMas();
    expect(c.state.cargandoMas, isTrue);
    s.compuerta!.complete();
    await Future.wait([primera, segunda]);
    expect(s.pedidos, [null, 2]);
    expect(c.state.items, hasLength(4));
    await c.close();
  });

  test(
    'error de página: conserva lo cargado y reintenta con cargarMas',
    () async {
      final s = _Servidor();
      final c = PaginacionCubit<int>(s.pagina, mensajeDeError: 'falló');
      await c.cargarInicial();
      s.falla = StateError('x');
      await c.cargarMas();
      expect(c.state.items, [10, 11]);
      expect(c.state.errorPagina, 'falló');
      expect(c.state.cargandoMas, isFalse);
      expect(c.state.hayMas, isTrue);

      s.falla = null;
      await c.cargarMas();
      expect(c.state.errorPagina, isNull);
      expect(c.state.items, [10, 11, 20, 21]);
      expect(s.pedidos, [null, 2, 2]);
      await c.close();
    },
  );

  test(
    'error del servidor trae su mensaje; sin red es un estado aparte',
    () async {
      final s = _Servidor()..falla = const OperacionRechazada('Sin permiso');
      final c = PaginacionCubit<int>(s.pagina);
      await c.cargarInicial();
      expect(c.state.errorInicial, 'Sin permiso');
      expect(c.state.items, isEmpty);

      s.falla = const SinConexion();
      await c.cargarInicial();
      expect(c.state.sinRed, isTrue);
      expect(c.state.errorInicial, isNull);

      // Sin red inicial no se intentan páginas siguientes.
      await c.cargarMas();
      expect(s.pedidos, [null, null]);
      await c.close();
    },
  );

  test('refrescar vuelve a la primera página y descarta lo anterior', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    await c.cargarInicial();
    await c.cargarMas();
    await c.refrescar();
    expect(c.state.items, [10, 11]);
    expect(s.pedidos, [null, 2, null]);
    await c.cargarMas();
    expect(c.state.items, [10, 11, 20, 21]);
    await c.close();
  });

  test('un refresco deja sin efecto la página que venía en camino', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(s.pagina);
    await c.cargarInicial();
    s.compuerta = Completer<void>();
    final enCamino = c.cargarMas();
    final refresco = c.refrescar();
    s.compuerta!.complete();
    await Future.wait([enCamino, refresco]);
    expect(c.state.items, [10, 11]);
    await c.close();
  });

  test('con primera página sembrada no la pide hasta refrescar', () async {
    final s = _Servidor();
    final c = PaginacionCubit<int>(
      s.pagina,
      inicial: const PaginaDe(items: [1, 2], siguiente: 2),
    );
    expect(c.state.cargandoInicial, isFalse);
    expect(c.state.items, [1, 2]);
    await c.cargarMas();
    expect(s.pedidos, [2]);
    expect(c.state.items, [1, 2, 20, 21]);
    await c.close();
  });

  test('PaginaDemo corta como el servidor, de a 20', () {
    final todo = List.generate(45, (i) => i);
    expect(PaginaDemo.de(todo, 1), hasLength(20));
    expect(PaginaDemo.de(todo, 3), hasLength(5));
    expect(PaginaDemo.de(todo, 4), isEmpty);
    expect(PaginaDemo.paginas(45), 3);
    expect(PaginaDemo.paginas(0), 1);
  });
}
