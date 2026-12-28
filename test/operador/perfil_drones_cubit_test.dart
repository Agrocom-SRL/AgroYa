import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/drones_cubit.dart';
import 'package:agroya/operador/perfil/data/perfil_demo.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/operador/perfil/presentation/perfil_cubit.dart';
import 'package:agroya/operador/perfil/presentation/perfil_estado.dart';

import 'dron/dobles_drones.dart';

class _PerfilQueFalla extends PerfilDemo {
  _PerfilQueFalla(super.almacen);

  bool falla = true;

  @override
  Future<MetricasProveedor> metricas() =>
      falla ? Future.error(StateError('sin red')) : super.metricas();
}

class _DronesFijos implements DronesRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  _DronesFijos(this._crear);

  final Stream<List<Dron>> Function() _crear;

  @override
  Stream<List<Dron>> observar() => _crear();
}

Dron _dron(
  String id, {
  int ciclos = 100,
  EstadoDron estado = EstadoDron.disponible,
  EstadoAprobacion aprobacion = EstadoAprobacion.aprobado,
}) => Dron(
  id: id,
  modelo: 'Dron $id',
  capacidadLitros: Decimal.fromInt(40),
  estado: estado,
  propiedad: PropiedadDron.tercero,
  ciclosBateria: ciclos,
  cicloMaximoBateria: 400,
  aprobacion: aprobacion,
);

void main() {
  group('PerfilCubit', () {
    blocTest<PerfilCubit, PerfilEstado>(
      'carga proveedor, métricas, calificaciones y hectáreas',
      build: () => PerfilCubit(PerfilDemo(AlmacenDemoProveedor())),
      act: (c) => c.cargar(),
      expect: () => [isA<PerfilListo>()],
      verify: (c) {
        final listo = c.state as PerfilListo;
        expect(listo.proveedor.nombre, 'Rodrigo Sandoval Justiniano');
        expect(listo.metricas.serviciosCompletados, 142);
        expect(listo.calificaciones.total, 128);
        expect(listo.hectareasPorMes, hasLength(6));
      },
    );

    test('si una lectura falla queda en error y se puede reintentar', () async {
      final PerfilRepositorio repo = _PerfilQueFalla(AlmacenDemoProveedor());
      final cubit = PerfilCubit(repo);
      await cubit.cargar();
      expect(cubit.state, isA<PerfilError>());

      (repo as _PerfilQueFalla).falla = false;
      final estados = <PerfilEstado>[];
      final sub = cubit.stream.listen(estados.add);
      await cubit.cargar();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(estados, [isA<PerfilCargando>(), isA<PerfilListo>()]);
      await cubit.close();
    });
  });

  group('DronesCubit', () {
    blocTest<DronesCubit, DronesEstado>(
      'ordena el principal primero y después los que piden atención',
      build: () => DronesCubit(
        _DronesFijos(
          () => Stream.value([
            _dron('ok'),
            _dron('taller', estado: EstadoDron.mantenimiento),
            _dron('bateria', ciclos: 350),
            _dron('sin-aprobar', aprobacion: EstadoAprobacion.pendiente),
            _dron('ok-2'),
            _dron('principal').copiarCon(principal: true),
          ]),
        ),
      ),
      act: (c) => c.iniciar(),
      expect: () => [isA<DronesListos>()],
      verify: (c) {
        expect((c.state as DronesListos).drones.map((d) => d.id), [
          'principal',
          'sin-aprobar',
          'bateria',
          'taller',
          'ok',
          'ok-2',
        ]);
      },
    );

    blocTest<DronesCubit, DronesEstado>(
      'sin drones queda en lista vacía, no en error',
      build: () => DronesCubit(_DronesFijos(() => Stream.value(const []))),
      act: (c) => c.iniciar(),
      expect: () => [isA<DronesListos>()],
      verify: (c) => expect((c.state as DronesListos).drones, isEmpty),
    );

    group('elegir el principal (ADR 0064)', () {
      Future<DronesCubit> listo(DronesFalso repo) async {
        final cubit = DronesCubit(repo)..iniciar();
        await Future<void>.delayed(Duration.zero);
        addTearDown(cubit.close);
        return cubit;
      }

      DronesFalso dos() =>
          DronesFalso([dronDePrueba('1', principal: true), dronDePrueba('2')]);

      test(
        'muestra el cambio en curso y lo que confirma el servidor',
        () async {
          final repo = dos();
          final cubit = await listo(repo);
          final cambio = cubit.elegirPrincipal('2');
          expect((cubit.state as DronesListos).cambiandoA, '2');
          // Un segundo toque no manda otro cambio.
          await cubit.elegirPrincipal('1');
          await cambio;
          final fin = cubit.state as DronesListos;
          expect(repo.llamadas, ['principal:2']);
          expect(fin.cambiandoA, isNull);
          expect(fin.elegido?.id, '2');
          // El nuevo principal pasa al primer lugar.
          expect(
            [for (final d in fin.drones) (d.id, d.principal)],
            [('2', true), ('1', false)],
          );
        },
      );

      test('un rechazo dice la causa y relee la lista', () async {
        final repo = dos();
        final cubit = await listo(repo);
        repo.falla = const OperacionRechazada(
          'x',
          codigo: 409,
          motivo: 'dron_no_aprobado',
        );
        repo.drones[1] = dronDePrueba(
          '2',
          aprobacion: EstadoAprobacion.suspendido,
        );
        await cubit.elegirPrincipal('2');
        final fin = cubit.state as DronesListos;
        expect(fin.falla, ('2', FallaPrincipal.noAprobado));
        expect(
          fin.drones.firstWhere((d) => d.id == '2').aprobacion,
          EstadoAprobacion.suspendido,
        );
        expect(fin.puedeElegir, isFalse);
      });

      test('si la relectura falla queda lo que confirmó el servidor', () async {
        final repo = dos();
        final cubit = await listo(repo);
        repo.fallaLectura = true;
        await cubit.elegirPrincipal('2');
        final fin = cubit.state as DronesListos;
        expect(fin.drones.firstWhere((d) => d.principal).id, '2');
      });

      test('cada error tiene su causa', () {
        FallaPrincipal con(int codigo, [String? motivo]) => FallaPrincipal.de(
          OperacionRechazada('x', codigo: codigo, motivo: motivo),
        );
        expect(con(409, 'dron_no_aprobado'), FallaPrincipal.noAprobado);
        expect(con(409, 'dron_en_otro_equipo'), FallaPrincipal.enOtroEquipo);
        expect(
          con(409, 'operador_no_disponible'),
          FallaPrincipal.cuentaNoDisponible,
        );
        expect(con(404), FallaPrincipal.noEncontrado);
        expect(con(422), FallaPrincipal.soloTitular);
        expect(con(500), FallaPrincipal.otra);
        expect(FallaPrincipal.de(const SinConexion()), FallaPrincipal.sinRed);
      });
    });

    test('un error de lectura se puede reintentar', () async {
      var falla = true;
      final cubit = DronesCubit(
        _DronesFijos(
          () => falla
              ? Stream.error(StateError('sin red'))
              : Stream.value([_dron('ok')]),
        ),
      )..iniciar();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, isA<DronesError>());

      falla = false;
      cubit.iniciar();
      expect(cubit.state, isA<DronesCargando>());
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, isA<DronesListos>());
      await cubit.close();
    });
  });
}
