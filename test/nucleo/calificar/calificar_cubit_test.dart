import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/calificar/data/calificacion_demo.dart';
import 'package:agroya/cliente/calificar/domain/fuente_proveedor.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';

/// El cubit compartido de calificar, con la fuente del cliente sobre la demo
/// (la del operador se prueba en `calificar_cliente_datos_test.dart`).
void main() {
  late AlmacenDemoCliente almacen;
  setUp(() => almacen = AlmacenDemoCliente());

  CalificarCubit crear() => CalificarCubit(
    FuenteProveedor(CalificacionDemo(almacen, latencia: Duration.zero), '4103'),
  );

  test('carga lo que dice el servidor: plazo, etiquetas y a quién', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.cargar();
    final e = cubit.state.estado!;
    expect(e.puedeCalificar, isTrue);
    expect(e.venceEn, isNotNull);
    expect(e.etiquetas, contains('puntualidad'));
  });

  test('sin estrella no se puede enviar', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.cargar();
    expect(cubit.state.puedeEnviar, isFalse);
    await cubit.enviar();
    expect(almacen.porId('4103')!.puntajeDelCliente, isNull);
  });

  test('estrella y enviar: queda calificada y se ve lo enviado', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.cargar();
    cubit
      ..elegirEstrellas(4)
      ..alternarEtiqueta('puntualidad')
      ..alternarEtiqueta('orden_lote')
      ..alternarEtiqueta('puntualidad')
      ..cambiarComentario('  Dejaron todo limpio.  ');
    await cubit.enviar();
    expect(cubit.state.enviada, isTrue);
    expect(cubit.state.estado!.yaCalificada, isTrue);
    expect(almacen.porId('4103')!.estado, EstadoSolicitud.calificada);
    final guardada = almacen.calificaciones['4103']!;
    expect(guardada.etiquetas, {EtiquetaCalificacion.ordenEnElLote});
    expect(guardada.comentario, 'Dejaron todo limpio.');
  });

  test('sin red falla, conserva lo elegido y permite reintentar', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.cargar();
    cubit.elegirEstrellas(3);
    almacen.sinRed = true;
    await cubit.enviar();
    expect(cubit.state.fallaEnvio, isA<SinConexion>());
    expect(cubit.state.estrellas, 3);
    almacen.sinRed = false;
    await cubit.enviar();
    expect(cubit.state.enviada, isTrue);
    expect(almacen.porId('4103')!.puntajeDelCliente, 3);
  });
}
