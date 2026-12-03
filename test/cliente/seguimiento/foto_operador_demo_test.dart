// La foto de relleno del operador en la demo aparece solo después de adjudicar
// (seguimiento y chat); antes, el cliente no ve la foto del operador.

import 'package:agrocom_field/cliente/demo/almacen_demo_cliente.dart';
import 'package:agrocom_field/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/demo/datos_demo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AlmacenDemoCliente almacen() => AlmacenDemoCliente(
    datos: DatosDemo(reloj: () => DateTime(2026, 11, 23, 9)),
  );

  test('solo la solicitud con operador lleva su foto', () async {
    final repo = SolicitudesDemo(
      almacen(),
      latencia: Duration.zero,
      fotoOperador: (nombre) => 'foto:$nombre',
    );
    // 4101 negocia (con ofertas): sin foto. 4102 está en ejecución.
    expect((await repo.porId('4101'))!.fotoProveedorUrl, isNull);
    final enEjecucion = (await repo.porId('4102'))!;
    expect(enEjecucion.fotoProveedorUrl, 'foto:${enEjecucion.nombreProveedor}');

    final lista = await repo.observar().first;
    for (final s in lista) {
      expect(
        s.fotoProveedorUrl != null,
        s.estado.conOperador && s.nombreProveedor != null,
        reason: s.id,
      );
    }
  });

  test('sin fotoOperador (pruebas y red) no hay foto', () async {
    final repo = SolicitudesDemo(almacen(), latencia: Duration.zero);
    expect((await repo.porId('4102'))!.fotoProveedorUrl, isNull);
  });
}
