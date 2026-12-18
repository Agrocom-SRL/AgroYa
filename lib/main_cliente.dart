import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import 'package:agroya/cliente/app/app_cliente.dart';

import 'cliente/di/dependencias_cliente.dart';
import 'nucleo/api/api_client.dart';
import 'nucleo/auth/dispositivo_store.dart';
import 'nucleo/auth/token_store.dart';

import 'package:agroya/cliente/di/service_locator_cliente.dart';

import 'nucleo/entorno/modo_demo.dart';
import 'nucleo/flavor.dart';
import 'nucleo/version/data/version_red.dart';
import 'nucleo/version/presentation/version_cubit.dart';
import 'nucleo/marketplace/ui/configuracion_mapa.dart';
import 'nucleo/ubicacion/data/licencia_lugares.dart';

/// Entrypoint del flavor `cliente` (online-first, sin `drift` ni outbox).
///
/// Con `MODO_DEMO` corre contra repositorios en memoria con datos ficticios,
/// sin red (`--dart-define-from-file=config/env.demo.json`, ADR 0010). Sin
/// él, corre contra la API de `API_BASE_URL` (`config/env.local.json`,
/// `env.staging.json`, `env.produccion.json`; ADR 0004).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Borde a borde: las pantallas respetan los insets de las barras.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Sin clave de Google Maps en el build, los mapas usan el respaldo.
  await ConfiguracionMapa.detectarClaveGoogle();
  // Atribución del índice del buscador de lugares (CC BY 4.0).
  registrarLicenciaLugares();

  if (modoDemo) {
    // La demo arranca como recién instalada: presentación, acceso e inicio.
    runApp(
      AppCliente(
        dependencias: DependenciasCliente.demo(
          primerUso: true,
          conSesion: sesionDemo,
        ),
      ),
    );
    return;
  }

  await configurarDependenciasCliente();
  final getIt = GetIt.instance;
  final api = getIt<ApiClient>();
  final version = VersionCubit(
    VersionRed(api),
    app: Flavor.cliente.name,
    plataforma: plataformaActual(),
    versionActual: versionInstalada,
  );
  api.alActualizacionRequerida = version.exigirActualizacion;
  runApp(
    AppCliente(
      version: version,
      dependencias: DependenciasCliente.red(
        api: getIt<ApiClient>(),
        tokenStore: getIt<TokenStore>(),
        dispositivoStore: DispositivoStoreSeguro(),
      ),
    ),
  );
}
