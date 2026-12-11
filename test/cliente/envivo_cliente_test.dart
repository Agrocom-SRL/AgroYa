import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';

void main() {
  testWidgets('el shell del cliente enciende el canal, lo une al bus y lo '
      'cierra al desmontarse', (tester) async {
    prepararTelefono(tester);
    final canal = CanalEnVivoMemoria();
    late BusDeCambios bus;
    final dependencias = DependenciasCliente.demo(
      almacen: AlmacenDemoCliente(),
      latencia: Duration.zero,
      crearPuenteSocket: (b) {
        bus = b;
        return PuenteSocket(canal: canal, bus: b, idDeUsuario: () async => 7);
      },
    );
    await tester.pumpWidget(
      AppCliente(
        dependencias: dependencias,
        almacenTema: AlmacenTemaVisualMemoria(),
      ),
    );
    await tester.pumpAndSettle();

    expect(canal.conexiones, 1);
    expect(canal.canalesSuscritos, {'private-usuario.7'});

    final recibidos = <CambioDeSolicitud>[];
    bus.cambios.listen(recibidos.add);
    canal.emitir(
      const EventoEnVivo(
        canal: 'private-usuario.7',
        evento: 'solicitud.cambio',
        datos: {'solicitud_id': 5, 'estado': 'adjudicada', 'tipo': 'x'},
      ),
    );
    await tester.pump();
    expect(recibidos.single.solicitudId, 5);
    expect(recibidos.single.fuente, FuenteDeCambio.socket);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(canal.cerrado, isTrue);
  });
}
