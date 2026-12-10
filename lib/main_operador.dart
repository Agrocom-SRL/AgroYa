import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nucleo/conectividad/data/conectividad_real.dart';

import 'package:agroya/operador/di/composicion_proveedor.dart';

import 'nucleo/entorno/modo_demo.dart';
import 'nucleo/flavor.dart';
import 'nucleo/marketplace/ui/configuracion_mapa.dart';

import 'package:agroya/operador/acceso/presentation/app_proveedor.dart';
import 'package:agroya/operador/app/app_operador.dart';

import 'operador/di/dependencias_operador.dart';

/// Entrypoint del flavor `operador`.
///
/// Con `MODO_DEMO` corre contra repositorios en memoria con datos ficticios,
/// sin red ni `drift` (`--dart-define-from-file=config/env.demo.json`,
/// ADR 0010). Sin él, corre contra la API de `API_BASE_URL`
/// (`config/env.local.json`, `env.staging.json`, `env.produccion.json`;
/// ADR 0004): ingreso por usuario, mapa de solicitudes, ofertas y, para lo
/// que ocurre en el lote, la base local `drift` (ADR 0016).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Borde a borde: las pantallas respetan los insets de las barras.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Sin clave de Google Maps en el build, los mapas usan el respaldo.
  await ConfiguracionMapa.detectarClaveGoogle();

  if (modoDemo) {
    runApp(
      AppOperadorDemo(
        dependencias: DependenciasOperador.demo(
          usuarioDemo: const String.fromEnvironment('USUARIO_DEMO'),
        ),
      ),
    );
    return;
  }

  final c = await componerProveedor(Flavor.operador);
  runApp(
    AppProveedor(
      proveedor: c.proveedor,
      acceso: c.acceso,
      selectorImagen: c.selectorImagen,
      construirShell: (context, alSalir) => ShellOperador(
        conectividad: ConectividadReal(),
        alSalir: alSalir,
        bloqueo: c.acceso.bloqueo,
        conCuenta: true,
      ),
    ),
  );
}
