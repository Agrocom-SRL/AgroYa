import 'package:get_it/get_it.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/entorno/api_base_url.dart';
import 'package:agroya/nucleo/flavor.dart';

/// Inyección mínima del flavor cliente: solo lo que necesita sin base local
/// (API y sesión). No registra `AppDatabase`: el cliente es
/// online-first y no usa outbox (ADR 0009).
Future<void> configurarDependenciasCliente() async {
  final getIt = GetIt.instance;
  getIt.registerLazySingleton<Flavor>(() => Flavor.cliente);
  getIt.registerLazySingleton<TokenStore>(TokenStoreSeguro.new);
  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(
      baseUrl: apiBaseUrl,
      tokenStore: getIt<TokenStore>(),
      flavor: Flavor.cliente,
    ),
  );
}
