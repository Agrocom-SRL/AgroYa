import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/acceso/data/acceso_red.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Acceso del operador contra la API: el común de las dos apps (ADR 0060,
/// fase 1b) con la ruta de registro del proveedor
/// (`POST /api/proveedores/registro-por-celular`) y su mapeo de sesión.
///
/// Un usuario con varios roles (un independiente es `operador` y
/// `proveedor`) entra con el primero de [rolesPreferidos] que tenga: el
/// flavor `operador` prefiere `proveedor` (que además administra sus drones)
/// y cae a `operador`.
class AccesoRedOperador
    extends AccesoRed<SesionProveedor, SiguientePasoProveedor?> {
  AccesoRedOperador({
    required super.api,
    required super.tokenStore,
    required super.dispositivoStore,
    required super.rolesPreferidos,
    required super.nombreDispositivo,
    OnboardingStore? onboarding,
    super.retirarPush,
  }) : super(
         onboarding: onboarding ?? OnboardingStoreLocal(clave: claveOnboarding),
         rutaRegistro: '/api/proveedores/registro-por-celular',
         app: 'proveedor',
       );

  /// Dónde guarda el operador que ya vio la presentación inicial.
  static const claveOnboarding = 'operador_onboarding_visto';

  static Map<dynamic, dynamic> _mapa(Object? v) => v is Map ? v : const {};

  @override
  SesionProveedor sesionDelCuerpo(Map<String, dynamic> cuerpo) {
    final usuario = _mapa(cuerpo['usuario']);
    return SesionProveedor(
      nombre: '${usuario['name'] ?? ''}',
      usuario: usuario['username'] is String
          ? usuario['username'] as String
          : '',
      rol: '${_mapa(cuerpo['rol'])['name'] ?? ''}',
    );
  }

  @override
  SesionProveedor restringida(Map<String, dynamic> cuerpo) {
    final s = sesionDelCuerpo(cuerpo);
    return SesionProveedor(
      nombre: s.nombre,
      usuario: s.usuario,
      rol: s.rol,
      enEliminacion: true,
    );
  }

  @override
  SiguientePasoProveedor? siguientePaso(Map<String, dynamic> cuerpo) =>
      SiguientePasoProveedor.deCodigo(cuerpo['siguiente_paso']);
}

/// Alta de drones y de sus fotos (`POST /api/proveedores/drones` y
/// `/{id}/fotos`).
class RegistroDronesRed implements RegistroDronesRepositorio {
  RegistroDronesRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<int> registrarDron(DatosDron d) async {
    final cuerpo = await _http.enviar(
      '/api/proveedores/drones',
      datos: {
        'marca': d.marca.trim(),
        'modelo': d.modelo.trim(),
        'capacidad_tanque_l': d.capacidadTanqueL.toString(),
      },
    );
    return (Map<String, dynamic>.from(cuerpo['dron'] as Map))['id'] as int;
  }

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {
    await _http.subir(
      '/api/proveedores/drones/$dronId/fotos',
      campos: const {},
      campoArchivo: 'archivo',
      bytes: foto.bytes,
      nombreArchivo: 'foto.jpg',
    );
  }
}
