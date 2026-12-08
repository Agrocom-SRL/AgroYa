import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_demo.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_cubit.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agroya/cliente/solicitudes/domain/destino_cliente.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';

void main() {
  group('pantallaPorEstado', () {
    test('la negociación lleva al comparador', () {
      for (final e in ['abierta', 'con_ofertas', 'en_acuerdo']) {
        expect(pantallaPorEstado(e), PantallaDestino.comparador, reason: e);
      }
    });

    test('adjudicada y en ejecución llevan al seguimiento', () {
      expect(pantallaPorEstado('adjudicada'), PantallaDestino.seguimiento);
      expect(pantallaPorEstado('en_ejecucion'), PantallaDestino.seguimiento);
    });

    test('terminada o calificada lleva al seguimiento para calificar', () {
      expect(pantallaPorEstado('finalizada'), PantallaDestino.seguimiento);
      expect(pantallaPorEstado('calificada'), PantallaDestino.seguimiento);
    });

    test('cancelada, desconocida o ausente llevan al detalle', () {
      expect(pantallaPorEstado('cancelada'), PantallaDestino.detalle);
      expect(pantallaPorEstado('disputada'), PantallaDestino.detalle);
      expect(pantallaPorEstado('algo_nuevo'), PantallaDestino.detalle);
      expect(pantallaPorEstado(null), PantallaDestino.detalle);
    });

    test('cada estado del cliente tiene su clave del servidor', () {
      expect(claveDeEstado(EstadoSolicitud.conOfertas), 'con_ofertas');
      expect(claveDeEstado(EstadoSolicitud.enEjecucion), 'en_ejecucion');
      expect(
        pantallaPorEstado(claveDeEstado(EstadoSolicitud.enEjecucion)),
        PantallaDestino.seguimiento,
      );
    });
  });

  group('OfertasCubit con el servidor', () {
    final ahora = DateTime(2026, 11, 23, 9);

    OfertasCubit crear(AlmacenDemoCliente almacen, String id) => OfertasCubit(
      ofertas: OfertasDemo(almacen, latencia: Duration.zero),
      solicitudes: SolicitudesDemo(almacen, latencia: Duration.zero),
      solicitudId: id,
    );

    test('una solicitud en negociación no pasa a adjudicada', () async {
      final almacen = AlmacenDemoCliente(datos: DatosDemo(reloj: () => ahora));
      final cubit = crear(almacen, '4101');
      await cubit.cargar();
      expect(cubit.state.adjudicada, isFalse);
      await cubit.close();
    });

    test('si el servidor ya la adjudicó, el estado lo refleja', () async {
      final almacen = AlmacenDemoCliente(datos: DatosDemo(reloj: () => ahora));
      final cubit = crear(almacen, '4102');
      expect(
        pantallaDeSolicitud(almacen.porId('4102')!),
        PantallaDestino.seguimiento,
      );
      await cubit.cargar();
      expect(cubit.state.adjudicada, isTrue);
      await cubit.close();
    });
  });
}
