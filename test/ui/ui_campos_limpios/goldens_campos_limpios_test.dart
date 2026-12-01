// Goldens de los campos limpios (sin caja) de las páginas de edición del
// perfil, en los dos flavors y en claro y oscuro: ícono a la izquierda,
// etiqueta flotante y solo la línea inferior. Claro y oscuro en teléfono
// chico y grande, y el chico con el texto al 200 %. Solo macOS.
//
// Se regeneran con
// `flutter test --update-goldens test/ui/ui_campos_limpios/goldens_campos_limpios_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agrocom_field/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agrocom_field/nucleo/cuenta/data/contrasena_demo.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart';
import 'package:agrocom_field/nucleo/cuenta/domain/contrasena_repositorio.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/presentation/solicitar_cambio_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/tema_visual/tema_visual_cubit.dart';

import '../ui_negociacion_cliente/ayudas.dart';

const _datos = DatosPersonales(
  nombre: 'Hugo Antelo',
  correo: 'hugo@ejemplo.com',
  telefono: '+591 77123456',
  empresa: 'Los Tajibos',
);

/// Los repositorios de cuenta que la app del cliente compone, sin latencia.
Widget _conCuenta(Widget hijo) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<ContrasenaRepositorio>.value(
      value: ContrasenaDemo(latencia: Duration.zero),
    ),
    RepositoryProvider<DatosPersonalesRepositorio>.value(
      value: DatosPersonalesDemo(
        _datos,
        latencia: Duration.zero,
        reloj: () => ahoraDePrueba,
      ),
    ),
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(ahora: () => ahoraDePrueba),
    ),
  ],
  child: BlocProvider(
    create: (_) => TemaVisualCubit(AlmacenTemaVisualMemoria()),
    child: hijo,
  ),
);

/// Abre [pantalla] encima de una ruta vacía, como la abre el Perfil: así la
/// cabecera muestra la flecha de volver.
class _Anfitrion extends StatefulWidget {
  const _Anfitrion(this.pantalla);

  final Widget Function() pantalla;

  @override
  State<_Anfitrion> createState() => _AnfitrionState();
}

class _AnfitrionState extends State<_Anfitrion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _conCuenta(widget.pantalla())),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentes);

  const variantes = [
    Variante(ModoVisualCampo.claro, Variante.compacto, 1),
    Variante(ModoVisualCampo.claro, Variante.compacto, 2),
    Variante(ModoVisualCampo.claro, Variante.amplio, 1),
    Variante(ModoVisualCampo.oscuro, Variante.compacto, 1),
    Variante(ModoVisualCampo.oscuro, Variante.compacto, 2),
    Variante(ModoVisualCampo.oscuro, Variante.amplio, 1),
  ];

  void matriz(String nombre, Widget Function() pantalla) {
    for (final flavor in Flavor.values) {
      for (final v in variantes) {
        testWidgets(
          '$nombre · ${flavor.name} · ${v.sufijo}',
          skip: saltarGolden,
          (tester) async {
            await montar(
              tester,
              pantalla: _Anfitrion(pantalla),
              dependencias: dependenciasDePrueba(almacenDePrueba()),
              variante: v,
              flavor: flavor,
            );
            await asentar(tester, veces: 10);
            await esperarGolden(
              tester,
              '${nombre}_${flavor.name}_${v.sufijo}.png',
            );
          },
        );
      }
    }
  }

  matriz('datos_personales', () => const DatosPersonalesPantalla());
  matriz(
    'solicitar_cambio',
    () => SolicitarCambioPantalla(
      repositorio: DatosPersonalesDemo(_datos, latencia: Duration.zero),
    ),
  );
}
