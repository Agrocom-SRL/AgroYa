// La oficina aprueba la cuenta del operador (o su dron) con el socket caído:
// el mercado y «Mis drones» cambian sin salir de la pantalla.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/operador/app/app_operador.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_operador.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';
import 'dron/dobles_drones.dart';

class _MisDatos implements EstadoCuentaRepositorio {
  bool aprobada = false;

  @override
  Future<EstadoCuenta> cargar() async => aprobada
      ? const EstadoCuenta(aprobacion: EstadoAprobacion.aprobado)
      : const EstadoCuenta(
          aprobacion: EstadoAprobacion.pendiente,
          puedeOfertar: false,
        );
}

class _Cuenta extends CuentaProveedorDemo {
  EstadoAprobacion aprobacion = EstadoAprobacion.pendiente;

  @override
  Future<EstadoCuentaProveedor> estado() async {
    final e = await super.estado();
    return EstadoCuentaProveedor(
      proveedorId: 1,
      aprobacion: aprobacion,
      documentosFaltantes: const [],
      aptoParaOfertas: true,
      disponibilidad: e.disponibilidad,
      disponibilidadProveedor: e.disponibilidadProveedor,
    );
  }
}

Widget _app(Widget Function(Widget hijo) proveer, Widget pantalla) =>
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: ProveedorBusDeCambios(child: proveer(pantalla)),
    );

void main() {
  testWidgets('el push de la aprobación quita el aviso del mercado', (
    tester,
  ) async {
    prepararTelefono(tester);
    final misDatos = _MisDatos();
    final push = FuenteDePushMemoria();
    final demo = DependenciasNegociacion.demo(
      almacen: AlmacenNegociacionDemo(latencia: Duration.zero),
    );
    final dependencias = DependenciasOperador.demo(
      proveedor: DependenciasProveedor.demo(
        AlmacenDemoProveedor(),
        negociacion: DependenciasNegociacion(
          mercado: demo.mercado,
          negociacion: demo.negociacion,
          mensajes: demo.mensajes,
          avisos: demo.avisos,
          bandeja: demo.bandeja,
          fuentePush: push,
        ),
      ),
    );
    await tester.pumpWidget(
      _app(
        (hijo) => dependencias.proveer(
          child: RepositoryProvider<EstadoCuentaRepositorio>.value(
            value: misDatos,
            child: hijo,
          ),
        ),
        const ShellOperador(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsOneWidget);

    misDatos.aprobada = true;
    push.recibir(
      const MensajePush(
        tipo: 'sujeto_aprobado',
        recursoTipo: 'operador',
        recursoId: 3,
        avisoId: 71,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('«Mis drones» muestra el dron recién aprobado', (tester) async {
    prepararTelefono(tester);
    final drones = DronesFalso([
      dronDePrueba('7', aprobacion: EstadoAprobacion.pendiente),
    ]);
    late BusDeCambios bus;
    await tester.pumpWidget(
      _app(
        (hijo) => RepositoryProvider<DronesRepositorio>.value(
          value: drones,
          child: hijo,
        ),
        Builder(
          builder: (context) {
            bus = context.read<BusDeCambios>();
            return const DronesPantalla();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    TarjetaDron tarjeta() => tester.widget(find.byType(TarjetaDron));
    expect(tarjeta().dron.aprobacion, EstadoAprobacion.pendiente);

    drones.drones[0] = dronDePrueba('7');
    bus.publicarCuentaActualizada();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tarjeta().dron.aprobacion, EstadoAprobacion.aprobado);
  });

  test('la revisión del operador avisa si la cuenta cambió, en los dos '
      'sentidos', () async {
    final bus = BusDeCambios();
    final cuenta = _Cuenta();
    final demo = DependenciasNegociacion.demo(
      almacen: AlmacenNegociacionDemo(latencia: Duration.zero),
    );
    final cubit = AlertasEnVivoCubit(
      cuenta: cuenta,
      preferencias: demo.avisos,
      mercado: demo.mercado,
      bandeja: demo.bandeja,
      vistas: SolicitudesVistasMemoria(),
      puente: bus,
    );
    var avisos = 0;
    bus.cuentaActualizada.listen((_) => avisos++);
    Future<void> revisar() async {
      await cubit.revisar();
      await Future<void>.delayed(Duration.zero);
    }

    await revisar();
    await revisar();
    expect(avisos, 0);
    cuenta.aprobacion = EstadoAprobacion.aprobado;
    await revisar();
    expect(avisos, 1);
    cuenta.aprobacion = EstadoAprobacion.suspendido;
    await revisar();
    expect(avisos, 2);
    await cubit.close();
    bus.cerrar();
  });
}
