// La falla vista por el dueño: la oficina aprueba la cuenta, llega el push y
// el socket está caído. Lo que se ve cambia sin salir de la pantalla.

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/avisos_de_la_cuenta.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';

/// El servidor: `mis-datos` y `clientes/mi` cambian juntos.
class _Servidor implements EstadoCuentaRepositorio, CuentaRepositorio {
  bool aprobada = false;

  @override
  Future<EstadoCuenta> cargar() async => aprobada
      ? const EstadoCuenta(aprobacion: EstadoAprobacion.aprobado)
      : const EstadoCuenta(
          aprobacion: EstadoAprobacion.pendiente,
          puedePublicar: false,
        );

  @override
  Future<CuentaCliente> cuenta() async => CuentaCliente(
    nombre: 'Hugo Antelo',
    empresa: '',
    telefono: '70000000',
    usuario: 'hugo',
    serviciosTotales: 0,
    estado: aprobada
        ? EstadoCuentaCliente.aprobado
        : EstadoCuentaCliente.pendiente,
  );
}

const _aprobacion = MensajePush(
  tipo: 'sujeto_aprobado',
  recursoTipo: 'cliente',
  recursoId: 3,
  avisoId: 71,
);

Future<(_Servidor, FuenteDePushMemoria)> _montar(WidgetTester tester) async {
  prepararTelefono(tester);
  final servidor = _Servidor();
  final push = FuenteDePushMemoria();
  final dependencias = DependenciasCliente.demo(
    almacen: AlmacenDemoCliente(),
    latencia: Duration.zero,
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      builder: (_, child) => ProveedorBusDeCambios(
        child: dependencias.proveer(
          child: MultiRepositoryProvider(
            providers: [
              RepositoryProvider<EstadoCuentaRepositorio>.value(
                value: servidor,
              ),
              RepositoryProvider<CuentaRepositorio>.value(value: servidor),
              RepositoryProvider<AvisosDeLaCuenta>.value(
                value: AvisosDeLaCuenta(
                  bandeja: BandejaDemo(const []),
                  fuentePush: push,
                ),
              ),
            ],
            child: child!,
          ),
        ),
      ),
      home: const ShellCliente(),
    ),
  );
  await tester.pumpAndSettle();
  return (servidor, push);
}

void main() {
  testWidgets('el Inicio quita el aviso y enciende «Publicar solicitud»', (
    tester,
  ) async {
    final (servidor, push) = await _montar(tester);
    BotonPrimarioCampo boton() => tester.widget<BotonPrimarioCampo>(
      find.byKey(const Key('inicio-solicitar')),
    );
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsOneWidget);
    expect(boton().onPressed, isNull);

    servidor.aprobada = true;
    push.recibir(_aprobacion);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsNothing);
    expect(boton().onPressed, isNotNull);
  });

  testWidgets('el Perfil y el Estado de cuenta abierto también cambian', (
    tester,
  ) async {
    final (servidor, push) = await _montar(tester);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('En revisión'), findsOneWidget);
    final fila = find.byKey(const Key('estado-cuenta-abrir'));
    await tester.ensureVisible(fila);
    await tester.pumpAndSettle();
    await tester.tap(fila);
    await tester.pumpAndSettle();
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);

    servidor.aprobada = true;
    push.recibir(_aprobacion);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Tu cuenta está en revisión'), findsNothing);
    expect(find.byKey(const Key('cuenta-nada-falta')), findsOneWidget);

    Navigator.of(
      tester.element(find.byKey(const Key('cuenta-nada-falta'))),
    ).pop();
    await tester.pumpAndSettle();
    expect(find.text('En revisión'), findsNothing);
  });
}
