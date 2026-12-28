// Goldens del Perfil del operador y sus páginas con la plantilla del cliente
// (ADR 0029): cabecera verde, tarjetas sobre el fondo, selección en
// green-100 y el botón principal verde de marca, en los tokens AAA del
// operador. Claro y oscuro, en teléfono chico y grande, y el chico con el
// texto al 200 %; un desborde hace fallar la prueba en cualquier
// plataforma y la comparación solo corre en macOS.
//
// Se regeneran con
// `flutter test --update-goldens test/ui/ui_perfil_operador/goldens_perfil_operador_test.dart`.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion, EstadoFotoDron, FotoDelDron;
import 'package:agroya/operador/cuenta/presentation/disponibilidad_pantalla.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/perfil/presentation/perfil_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../operador/dron/dobles_drones.dart';
import '../ui_negociacion_operador/ayudas.dart'
    show cargarFuentes, conGoldens, telefonoChico, telefonoGrande;

DateTime _ahora() => DateTime(2026, 11, 23, 9);

/// Teléfono chico y grande, y el chico con el texto al 200 %.
const _variantes = [
  (telefonoChico, 1.0),
  (telefonoChico, 2.0),
  (telefonoGrande, 1.0),
];

String _sufijo(Size t, double escala) =>
    '${t.width.toInt()}x${t.height.toInt()}_x${escala.toInt()}';

/// Cuenta en revisión con los documentos por subir: la que ve la pestaña
/// Mapa. La lee el `EstadoCuentaCubit` común (ADR 0060, fase 2).
class _CuentaPorCompletar implements EstadoCuentaRepositorio {
  const _CuentaPorCompletar();

  @override
  Future<EstadoCuenta> cargar() async => const EstadoCuenta(
    aprobacion: EstadoAprobacion.pendiente,
    siguientePaso: 'subir_documentos',
    documentosFaltantes: ['selfie', 'cedula_anverso', 'cedula_reverso'],
    documentosPorSubir: ['selfie', 'cedula_anverso', 'cedula_reverso'],
    puedeOfertar: false,
    recibeSolicitudes: false,
  );
}

/// Aprobada, con un dron sin fotos y otro rechazado (ADR 0063).
class _CuentaConDrones implements EstadoCuentaRepositorio {
  const _CuentaConDrones();

  @override
  Future<EstadoCuenta> cargar() async => EstadoCuenta(
    aprobacion: EstadoAprobacion.aprobado,
    drones: [
      dronDePrueba('1', principal: true),
      dronDePrueba(
        '2',
        modelo: 'Agras T50',
        aprobacion: EstadoAprobacion.rechazado,
        motivo: 'La capacidad no coincide',
        fotos: const [FotoDelDron(id: 1, estado: EstadoFotoDron.enRevision)],
      ),
    ],
  );
}

/// Aprobada, pero hoy sin equipo apto: su único dron está en revisión y no
/// tiene fotos (ADR 0064).
class _CuentaNoApta implements EstadoCuentaRepositorio {
  const _CuentaNoApta();

  @override
  Future<EstadoCuenta> cargar() async => const EstadoCuenta(
    aprobacion: EstadoAprobacion.aprobado,
    resumenDrones: [
      DronDeCuenta(
        id: '1',
        nombre: 'DJI Agras T40',
        aprobacion: EstadoAprobacion.pendiente,
        faltanFotos: true,
      ),
    ],
    aptitud: AptitudCuenta(apto: false, motivos: [MotivoNoApto.dronNoAprobado]),
  );
}

/// Abre [pantalla] encima de una ruta vacía, como la abre el Perfil: así la
/// cabecera muestra la flecha de volver.
class _Anfitrion extends StatefulWidget {
  const _Anfitrion(this.pantalla);

  final Widget pantalla;

  @override
  State<_Anfitrion> createState() => _AnfitrionState();
}

class _AnfitrionState extends State<_Anfitrion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => widget.pantalla));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  required ModoVisualCampo modo,
  required Size tamano,
  required double escala,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final deps = DependenciasProveedor.demo(
    AlmacenDemoProveedor(datos: DatosDemo(reloj: _ahora)),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      debugShowCheckedModeBanner: false,
      theme: AgrocomThemeCampo.construir(modo: modo),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(escala),
          disableAnimations: true,
        ),
        child: deps.proveer(child: child!),
      ),
      home: pantalla,
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Las fotos (cabecera, tarjetas de dron) se decodifican fuera del reloj
  // de la prueba: se esperan antes de comparar.
  await tester.runAsync(() async {
    for (final elemento in find.byType(Image).evaluate()) {
      final imagen = elemento.widget as Image;
      await precacheImage(imagen.image, elemento);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(cargarFuentes);

  testWidgets('con un dron rechazado o sin fotos no dice que no falta nada', (
    tester,
  ) async {
    await _montar(
      tester,
      BlocProvider(
        create: (_) => EstadoCuentaCubit(const _CuentaConDrones())..cargar(),
        child: const EstadoCuentaPantalla(),
      ),
      modo: ModoVisualCampo.claro,
      tamano: telefonoGrande,
      escala: 1,
    );
    expect(find.text('No te falta nada'), findsNothing);
    expect(
      find.textContaining('Rechazado: La capacidad no coincide'),
      findsOneWidget,
    );
    expect(find.textContaining('No te impide trabajar'), findsOneWidget);
  });

  final pantallas = <String, Widget Function()>{
    'perfil_operador': () => Scaffold(
      body: PerfilPantalla(reloj: _ahora, onVerDrones: () {}, alSalir: () {}),
    ),
    'disponibilidad_operador': () => const _Anfitrion(DisponibilidadPantalla()),
    'drones_operador': () => const _Anfitrion(DronesPantalla()),
    'estado_cuenta_operador': () => Scaffold(
      body: PuertaAprobacion(
        cubit: EstadoCuentaCubit(const _CuentaPorCompletar())..cargar(),
        child: const SizedBox(),
      ),
    ),
    'estado_cuenta_drones_operador': () => Scaffold(
      body: BlocProvider(
        create: (_) => EstadoCuentaCubit(const _CuentaConDrones())..cargar(),
        child: const EstadoCuentaPantalla(),
      ),
    ),
    'estado_cuenta_no_apta_operador': () => Scaffold(
      body: BlocProvider(
        create: (_) => EstadoCuentaCubit(const _CuentaNoApta())..cargar(),
        child: const EstadoCuentaPantalla(),
      ),
    ),
  };

  for (final MapEntry(key: nombre, value: pantalla) in pantallas.entries) {
    for (final modo in ModoVisualCampo.values) {
      for (final (tamano, escala) in _variantes) {
        final id = '${nombre}_${modo.name}_${_sufijo(tamano, escala)}';
        testWidgets(id, (tester) async {
          await _montar(
            tester,
            pantalla(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          expect(tester.takeException(), isNull);
          if (conGoldens) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$id.png'),
            );
          }
        });
      }
    }
  }
}
