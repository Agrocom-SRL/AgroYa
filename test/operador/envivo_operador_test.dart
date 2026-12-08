import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/operador/app/app_operador.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_operador.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';

void main() {
  testWidgets('el shell del operador enciende el canal, lo une al bus y lo '
      'cierra al desmontarse', (tester) async {
    prepararTelefono(tester);
    final canal = CanalEnVivoMemoria();
    late BusDeCambios bus;
    final dependencias = DependenciasOperador.demo(
      proveedor: DependenciasProveedor.demo(
        AlmacenDemoProveedor(),
        negociacion: DependenciasNegociacion.demo(
          almacen: AlmacenNegociacionDemo(latencia: Duration.zero),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: ProveedorBusDeCambios(
          crearPuente: (b) {
            bus = b;
            return PuenteSocket(
              canal: canal,
              bus: b,
              idDeUsuario: () async => 9,
            );
          },
          child: dependencias.proveer(child: const ShellOperador()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(canal.conexiones, 1);
    expect(canal.canalesSuscritos, {'private-usuario.9'});

    final recibidos = <CambioDeSolicitud>[];
    bus.cambios.listen(recibidos.add);
    canal.emitir(
      const EventoEnVivo(
        canal: 'private-usuario.9',
        evento: 'solicitud.cambio',
        datos: {'solicitud_id': 8, 'estado': 'adjudicada', 'tipo': 'x'},
      ),
    );
    await tester.pump();
    expect(recibidos.single.solicitudId, 8);
    expect(recibidos.single.fuente, FuenteDeCambio.socket);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(canal.cerrado, isTrue);
  });
}
