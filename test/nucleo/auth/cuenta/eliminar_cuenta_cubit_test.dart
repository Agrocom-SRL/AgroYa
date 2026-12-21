// «Eliminar mi cuenta» (ADR 0047): pendientes, confirmación con el código
// y «Conservar mi cuenta» en la gracia.

import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/ajustes_seguridad_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/baja_trabajos_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/eliminar_cuenta_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ahora = DateTime.utc(2026, 11, 27, 12);

  test('sin pendientes queda listo para pedir la eliminación', () async {
    final c = EliminarCuentaCubit(CuentaSeguridadDemo(ahora: () => ahora));
    await c.cargar();
    expect(c.state.etapa, EtapaEliminar.listo);
    expect(c.state.consulta!.bloqueada, isFalse);
    expect(c.state.consulta!.enGracia, isFalse);
    await c.close();
  });

  const servicio = PendienteEliminacion(
    motivo: MotivoPendiente.servicioEnCurso,
    accion: AccionPendiente.darDeBajaTrabajos,
  );

  test('con pendientes la consulta los lista', () async {
    final c = EliminarCuentaCubit(
      CuentaSeguridadDemo(pendientes: const [servicio], ahora: () => ahora),
    );
    await c.cargar();
    expect(c.state.consulta!.bloqueada, isTrue);
    expect(c.state.consulta!.pendientes, [servicio]);
    await c.close();
  });

  test('el 409 muestra sus pendientes sin otra lectura', () async {
    final c = EliminarCuentaCubit(CuentaSeguridadDemo(ahora: () => ahora));
    await c.cargar();
    c.mostrarPendientes(const [servicio]);
    expect(c.state.etapa, EtapaEliminar.listo);
    expect(c.state.consulta!.pendientes, [servicio]);
    await c.close();
  });

  group('baja masiva', () {
    test('la vista previa trae la penalización sumada', () async {
      final b = BajaTrabajosCubit(CuentaSeguridadDemo(trabajosEnCurso: 2));
      await b.cargar();
      expect(b.state.etapa, EtapaBaja.listo);
      expect(b.state.vista!.trabajos, 2);
      expect(b.state.vista!.puntos, 2);
      await b.close();
    });

    test('no envía un motivo corto; con uno válido da de baja y quita el '
        'pendiente', () async {
      final repo = CuentaSeguridadDemo(
        pendientes: const [servicio],
        trabajosEnCurso: 2,
      );
      final b = BajaTrabajosCubit(repo);
      await b.cargar();
      await b.confirmar('corto');
      expect(b.state.etapa, EtapaBaja.listo);
      await b.confirmar('Dejo de operar en la plataforma.');
      expect(b.state.etapa, EtapaBaja.hecha);
      expect(b.state.dadosDeBaja, [1, 2]);
      expect((await repo.consultarEliminacion()).bloqueada, isFalse);
      await b.close();
    });

    test('una falla del servidor vuelve a listo con la falla', () async {
      final b = BajaTrabajosCubit(_BajaQueFalla());
      await b.cargar();
      await b.confirmar('Dejo de operar en la plataforma.');
      expect(b.state.etapa, EtapaBaja.listo);
      expect(b.state.falla, isA<CuentaSinConexion>());
      await b.close();
    });
  });

  test('la confirmación por código registra la solicitud', () async {
    final c = EliminarCuentaCubit(CuentaSeguridadDemo(ahora: () => ahora));
    await c.cargar();
    c.registrarSolicitud(
      EliminacionCuenta(
        estado: EstadoEliminacion.solicitada,
        solicitadaEn: ahora,
        ejecutarDesde: ahora.add(const Duration(days: 7)),
      ),
    );
    expect(c.state.etapa, EtapaEliminar.solicitada);
    expect(c.state.eliminacion!.diasRestantes(ahora), 7);
    await c.close();
  });

  test('conservar la cuenta cancela la eliminación en gracia', () async {
    final repo = CuentaSeguridadDemo(ahora: () => ahora);
    await repo.eliminarCuenta(codigo: CuentaSeguridadDemo.codigoValido);
    final c = EliminarCuentaCubit(repo);
    await c.cargar();
    expect(c.state.consulta!.enGracia, isTrue);
    await c.conservar();
    expect(c.state.etapa, EtapaEliminar.conservada);
    expect((await repo.consultarEliminacion()).enGracia, isFalse);
    await c.close();
  });

  test('un fallo de red al cargar deja el error con su causa', () async {
    final c = EliminarCuentaCubit(_SinRed());
    await c.cargar();
    expect(c.state.etapa, EtapaEliminar.error);
    expect(c.state.falla, isA<CuentaSinConexion>());
    await c.close();
  });

  test('ajustes de seguridad: lee si el correo está verificado', () async {
    final repo = CuentaSeguridadDemo();
    final c = AjustesSeguridadCubit(repo);
    await c.cargar();
    expect((c.state as AjustesSeguridadListo).perfil.correoVerificado, isFalse);
    await repo.pedirCodigoCorreo('luz@correo.com');
    await repo.confirmarCorreo(
      correo: 'luz@correo.com',
      codigo: CuentaSeguridadDemo.codigoValido,
    );
    await c.cargar();
    expect((c.state as AjustesSeguridadListo).perfil.correoVerificado, isTrue);
    await c.close();
  });

  test('ajustes de seguridad: sin red al abrir queda en error', () async {
    final c = AjustesSeguridadCubit(_SinRed());
    await c.cargar();
    expect(c.state, isA<AjustesSeguridadError>());
    await c.close();
  });
}

class _SinRed extends CuentaSeguridadDemo {
  @override
  Future<ConsultaEliminacion> consultarEliminacion() async =>
      throw const CuentaSinConexion();

  @override
  Future<PerfilSeguridad> perfil() async => throw const CuentaSinConexion();
}

class _BajaQueFalla extends CuentaSeguridadDemo {
  _BajaQueFalla() : super(trabajosEnCurso: 1);

  @override
  Future<List<int>> darDeBajaTrabajos({required String motivo}) async =>
      throw const CuentaSinConexion();
}
