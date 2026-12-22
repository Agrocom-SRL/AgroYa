import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/inicio_cliente_repositorio.dart';
import '../domain/reglas_inicio_cliente.dart';

/// Resumen del inicio armado con la API: las solicitudes del cliente, su
/// nombre y estado de aprobación (`GET /api/clientes/mi`), los avisos sin
/// leer y su total (`GET /api/notificaciones`, `no_leidas`) y, si hay
/// [_solicitud], sus propiedades (`GET /api/terrenos`).
class InicioClienteRed implements InicioClienteRepositorio {
  InicioClienteRed(
    this._fuente,
    this._http,
    this._cuenta, {
    SolicitudRepositorio? solicitud,
  }) : _solicitud = solicitud;

  final FuenteSolicitudes _fuente;
  final MarketplaceHttp _http;
  final CuentaRepositorio _cuenta;
  final SolicitudRepositorio? _solicitud;

  /// Cuántos avisos se muestran a la vez: el inicio no es un buzón.
  static const maximoAvisos = 3;

  @override
  Stream<ResumenInicio> observar() async* {
    try {
      final perfil = await _perfil();
      await for (final solicitudes in _fuente.observar()) {
        final (avisos, sinLeer) = await _avisos();
        yield ReglasInicioCliente.resumir(
          nombre: perfil.nombre.trim().split(RegExp(r'\s+')).first,
          empresa: perfil.empresa.isEmpty ? null : perfil.empresa,
          solicitudes: solicitudes,
          avisos: avisos,
          notificacionesSinLeer: sinLeer,
          estadoCuenta: perfil.estado,
          cuentaId: perfil.id,
          lotes: await _lotes(),
        );
      }
    } on SinConexion {
      throw const InicioSinConexion();
    }
  }

  Future<CuentaCliente> _perfil() => _cuenta.cuenta();

  /// Las propiedades son un extra del inicio: sin ellas no se muestra «Mis
  /// campos», pero el resto sigue.
  Future<List<Lote>?> _lotes() async {
    final solicitud = _solicitud;
    if (solicitud == null) return null;
    try {
      return await solicitud.lotesDelCliente();
    } on FallaMarketplace {
      return null;
    }
  }

  /// Los avisos sin leer (hasta [maximoAvisos]) y cuántos hay sin leer en
  /// total (`no_leidas`, del servidor).
  Future<(List<AvisoInicio>, int)> _avisos() async {
    try {
      final r = await _http.obtener('/api/notificaciones');
      final datos = r['data'];
      final sinLeer = (r['no_leidas'] as num?)?.toInt() ?? 0;
      if (datos is! List) return (const <AvisoInicio>[], sinLeer);
      final avisos = <AvisoInicio>[];
      for (final n in datos) {
        if (n is! Map || n['leida'] == true) continue;
        final tipo = '${n['tipo']}';
        avisos.add(
          AvisoInicio(
            id: 'n${n['id']}',
            titulo: _tituloDe(tipo),
            detalle: '${n['titulo']}',
            tono: _esAlerta(tipo)
                ? TonoAvisoInicio.alerta
                : TonoAvisoInicio.info,
          ),
        );
        if (avisos.length == maximoAvisos) break;
      }
      return (avisos, sinLeer);
    } on FallaMarketplace {
      // Los avisos son un extra: sin ellos el inicio sigue siendo útil.
      return (const <AvisoInicio>[], 0);
    }
  }

  static bool _esAlerta(String tipo) =>
      tipo.contains('reclamo') ||
      tipo.contains('expirada') ||
      tipo.contains('cancelada') ||
      tipo.contains('suspendida');

  static String _tituloDe(String tipo) {
    if (tipo.contains('reclamo')) return 'Novedad en tu reclamo';
    if (tipo.contains('oferta')) return 'Nueva oferta';
    if (tipo.contains('mensaje')) return 'Mensaje del operador';
    if (tipo.contains('finalizada')) return 'Servicio terminado';
    if (tipo.contains('expirada')) return 'Solicitud expirada';
    if (tipo.contains('cancelada')) return 'Solicitud cancelada';
    if (tipo.contains('adjudicada')) return 'Ya tienes operador';
    return 'Notificación de AgroYa';
  }
}
