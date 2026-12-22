// Goldens de las páginas que se abren desde el Perfil del cliente y desde su
// menú ⋮, todas con la plantilla `PaginaPerfilCampo`: cabecera verde,
// tarjetas blancas sobre el fondo, selección en green-100 y el botón
// principal verde de marca (sin ámbar). Claro en teléfono chico y grande, y
// el chico con el texto al 200 %; un desborde falla antes de comparar. Solo
// macOS (el render de texto difiere en Linux).
//
// Se regeneran con
// `flutter test --update-goldens test/ui/ui_perfil_paginas/goldens_perfil_paginas_test.dart`.

import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/eliminar_cuenta_pantalla.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/editar_datos_pantalla.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_canales.dart';
import 'package:agroya/nucleo/notificaciones/presentation/canales_pantalla.dart';
import 'package:agroya/nucleo/ui/ajustes/apariencia_pantalla.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';

import '../ui_negociacion_cliente/ayudas.dart';

const _datos = DatosPersonales(
  nombres: 'Hugo',
  apellidos: 'Antelo',
  nombreCompleto: 'Hugo Antelo',
  documento: DocumentoIdentidad(
    tipo: TipoDocumentoIdentidad.ci,
    numero: '1234567',
  ),
  correo: 'hugo@ejemplo.com',
  correoVerificado: true,
  telefono: '+591 77123456',
  telefonoVerificado: true,
);

/// Los repositorios de cuenta que la app del cliente compone, sin latencia.
Widget _conCuenta(Widget hijo) => MultiRepositoryProvider(
  providers: [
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

  void matriz(String nombre, Widget Function() pantalla) {
    for (final v in Variante.matriz) {
      testWidgets('$nombre · ${v.sufijo}', skip: saltarGolden, (tester) async {
        await montar(
          tester,
          pantalla: _Anfitrion(pantalla),
          dependencias: dependenciasDePrueba(almacenDePrueba()),
          variante: v,
          flavor: Flavor.cliente,
        );
        await asentar(tester, veces: 10);
        await esperarGolden(tester, '${nombre}_${v.sufijo}.png');
      });
    }
  }

  matriz(
    'editar_datos_nombre',
    () => const EditarDatosPantalla(bloque: BloqueDatos.nombre),
  );
  matriz(
    'editar_datos_documento',
    () => const EditarDatosPantalla(bloque: BloqueDatos.documento),
  );
  matriz(
    'eliminar_cuenta',
    () => EliminarCuentaPantalla(alCerrarSesion: () {}),
  );
  matriz('apariencia', () => const AparienciaPantalla());
  matriz(
    'notificaciones_canales',
    // La app del cliente: sin la frase de la alarma de solicitudes nuevas ni
    // su canal, que son del operador.
    () => RepositoryProvider<ConfiguracionDeApp>.value(
      value: configuracionCliente,
      child: CanalesPantalla(
        store: PreferenciasCanalesMemoria(),
        copiaCanalesDelAviso: CanalesDelAvisoMemoria(),
      ),
    ),
  );
}
