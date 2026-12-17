// «Eliminar mi cuenta» (ADR 0047): impedimentos, confirmación con el código
// y «Conservar mi cuenta» en la gracia.

import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/ajustes_seguridad_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/eliminar_cuenta_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ahora = DateTime.utc(2026, 11, 27, 12);

  test('sin impedimentos queda listo para pedir la eliminación', () async {
    final c = EliminarCuentaCubit(CuentaSeguridadDemo(ahora: () => ahora));
    await c.cargar();
    expect(c.state.etapa, EtapaEliminar.listo);
    expect(c.state.consulta!.bloqueada, isFalse);
    expect(c.state.consulta!.enGracia, isFalse);
    await c.close();
  });

  test('con impedimentos la consulta los lista', () async {
    final c = EliminarCuentaCubit(
      CuentaSeguridadDemo(
        impedimentos: const [ImpedimentoEliminacion.servicioEnCurso],
        ahora: () => ahora,
      ),
    );
    await c.cargar();
    expect(c.state.consulta!.bloqueada, isTrue);
    expect(c.state.consulta!.impedimentos, [
      ImpedimentoEliminacion.servicioEnCurso,
    ]);
    await c.close();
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
