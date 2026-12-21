import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/data/acceso_red.dart';

/// Acceso del cliente contra la API: el común de las dos apps (ADR 0060,
/// fase 1b) con la ruta de registro del cliente
/// (`POST /api/clientes/registro-por-celular`) y su mapeo de sesión, que
/// completa la sesión con su ficha (`GET /api/clientes/mi`).
class AccesoRedCliente
    extends AccesoRed<SesionCliente, List<PasoPendienteRegistro>> {
  AccesoRedCliente({
    required super.api,
    required super.tokenStore,
    required super.dispositivoStore,
    required super.onboarding,
    super.alCerrarSesion,
    super.retirarPush,
  }) : super(
         rutaRegistro: '/api/clientes/registro-por-celular',
         app: 'cliente',
         nombreDispositivo: 'AgroYa cliente',
         rolesPreferidos: const [rolCliente],
       );

  static const rolCliente = 'cliente';

  /// Dónde guarda el cliente que ya vio la presentación inicial.
  static const claveOnboarding = 'cliente_onboarding_visto';

  static Map<dynamic, dynamic> _mapa(Object? v) => v is Map ? v : const {};

  @override
  SesionCliente sesionDelCuerpo(Map<String, dynamic> cuerpo) {
    final usuario = _mapa(cuerpo['usuario']);
    final cliente = _mapa(cuerpo['cliente']);
    return SesionCliente(
      nombre: '${usuario['name'] ?? ''}',
      usuario: (usuario['username'] as String?) ?? '',
      empresa: cliente['tipo'] == 'empresa'
          ? '${cliente['razon_social']}'
          : null,
      telefono: cliente['telefono'] as String?,
    );
  }

  @override
  Future<SesionCliente> completarSesion(Map<String, dynamic> sesion) async {
    final ficha = Map<String, dynamic>.from(
      (await api.get('/api/clientes/mi')).data as Map,
    );
    return sesionDelCuerpo({...sesion, 'cliente': ficha['cliente']});
  }

  @override
  SesionCliente restringida(Map<String, dynamic> cuerpo) {
    final usuario = _mapa(cuerpo['usuario']);
    return SesionCliente(
      nombre: '${usuario['name'] ?? ''}',
      usuario: (usuario['username'] as String?) ?? '',
      enEliminacion: true,
    );
  }

  @override
  List<PasoPendienteRegistro> siguientePaso(Map<String, dynamic> cuerpo) {
    final falta = cuerpo['falta'];
    return [
      if (falta is List)
        for (final t in falta)
          switch (t) {
            'documento' => PasoPendienteRegistro.documento,
            'correo' => PasoPendienteRegistro.correo,
            _ => PasoPendienteRegistro.desconocido,
          },
    ];
  }
}
