import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/db/database.dart';
import 'package:agroya/nucleo/entorno/api_base_url.dart';
import 'package:agroya/nucleo/entorno/info_entorno.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/nucleo/auth/biometria.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico_store.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_red.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';

/// Todo lo que la app real de `operador` necesita: la superficie
/// del proveedor (negociación, contratos, perfil y drones), el acceso y el
/// alta, y el selector de imágenes.
class ComposicionProveedor {
  const ComposicionProveedor({
    required this.proveedor,
    required this.acceso,
    required this.selectorImagen,
  });

  final DependenciasProveedor proveedor;
  final DependenciasAccesoProveedor acceso;
  final SelectorImagen selectorImagen;
}

/// Raíz de composición de la app real (fuera de `MODO_DEMO`): cablea la API y
/// las notificaciones locales. Todo es en línea: no hay outbox ni sincronización
/// del lote.
///
/// La base `drift` ya no guarda nada. Se abre una vez, solo para que su
/// migración (v16) elimine las tablas viejas de los teléfonos que las tienen,
/// y se cierra.
Future<ComposicionProveedor> componerProveedor(Flavor flavor) async {
  final tokenStore = TokenStoreSeguro();
  final api = ApiClient(baseUrl: apiBaseUrl, tokenStore: tokenStore);
  final http = MarketplaceHttp(api);
  _migrarBaseLocal();
  final paquete = await PackageInfo.fromPlatform();
  final info = InfoEntorno(
    flavor: flavor,
    hostApi: InfoEntorno.hostDe(apiBaseUrl),
    version: '${paquete.version}+${paquete.buildNumber}',
  );

  final ubicaciones = UbicacionesRed(http);
  final negociacion = DependenciasNegociacion.red(
    http,
    notificador: NotificadorLocalPlugin(),
    ubicaciones: ubicaciones,
  );

  // Un token vencido o revocado (`401`) devuelve al ingreso.
  final expiracion = StreamController<void>.broadcast();
  api.alSesionExpirada = () {
    unawaited(tokenStore.borrarToken());
    expiracion.add(null);
  };

  final seguridad = CuentaSeguridadRed(api: api, tokenStore: tokenStore);
  final proveedor = DependenciasProveedor.red(
    http,
    negociacion: negociacion,
    seguridad: seguridad,
    legal: LegalRed(api),
    ubicaciones: ubicaciones,
  );

  return ComposicionProveedor(
    proveedor: proveedor,
    acceso: DependenciasAccesoProveedor(
      acceso: AccesoProveedorRed(
        api: api,
        tokenStore: tokenStore,
        dispositivoStore: DispositivoStoreSeguro(),
        rolesPreferidos: const ['proveedor', 'operador'],
        nombreDispositivo: 'Agrocom Operador',
        retirarPush: proveedor.push.retirar,
      ),
      registroDrones: RegistroDronesRed(http),
      sesionExpirada: expiracion.stream,
      renovarSesion: seguridad.renovarSiCorresponde,
      bloqueo: BloqueoBiometrico(
        BiometriaLocalAuth(),
        BloqueoBiometricoStoreSeguro(),
      ),
      nota: 'Servidor ${info.hostApi} · v${info.version}',
    ),
    selectorImagen: SelectorImagenImagePicker(),
  );
}

/// Abre la base local para que corra la migración que elimina las tablas del
/// lote y la cierra enseguida. Un fallo no debe impedir abrir la app.
void _migrarBaseLocal() {
  final db = AppDatabase();
  unawaited(
    db
        .customSelect('SELECT 1')
        .get()
        .then<void>((_) {}, onError: (Object _) {})
        .whenComplete(db.close),
  );
}
