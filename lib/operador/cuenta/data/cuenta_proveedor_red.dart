import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// `/api/proveedores/mi`, `/mi/reenviar` y
/// `/mi/disponibilidad` del contrato vigente.
class CuentaProveedorRed implements CuentaProveedorRepositorio {
  CuentaProveedorRed(this._http);

  final MarketplaceHttp _http;

  static EstadoAprobacion _aprobacion(Object? c) => switch (c) {
    'aprobado' => EstadoAprobacion.aprobado,
    'suspendido' || 'baja' => EstadoAprobacion.suspendido,
    'rechazado' => EstadoAprobacion.rechazado,
    _ => EstadoAprobacion.pendiente,
  };

  static DateTime? _fecha(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  static EstadoDisponibilidad disponibilidad(Object? j) {
    final m = j is Map ? j : const {};
    return EstadoDisponibilidad(
      valor: Disponibilidad.deCodigo(m['valor'] as String?),
      cambiadaEn: _fecha(m['cambiada_en']),
      cambiadaPorPropia: m['cambiada_por_propia'] as bool?,
    );
  }

  @override
  Future<EstadoCuentaProveedor> estado() async {
    final mi = await _http.obtener('/api/proveedores/mi');
    final p = Map<String, dynamic>.from(mi['proveedor'] as Map);
    return EstadoCuentaProveedor(
      proveedorId: (p['id'] as num).toInt(),
      aprobacion: _aprobacion(p['estado']),
      motivo: p['motivo_estado'] as String?,
      // Un tipo que la app no conoce se ignora al pintar: el servidor manda.
      documentosFaltantes: [
        for (final d in (mi['documentos_faltantes'] as List? ?? const []))
          ?TipoDocumentoProveedor.deCodigo('$d'),
      ],
      documentosPorSubir: mi['documentos_por_subir'] is List
          ? [
              for (final d in mi['documentos_por_subir'] as List)
                ?TipoDocumentoProveedor.deCodigo('$d'),
            ]
          : null,
      siguientePaso: SiguientePasoProveedor.deCodigo(mi['siguiente_paso']),
      aptoParaOfertas: mi['apto_para_ofertas'] == true,
      disponibilidad: disponibilidad(mi['disponibilidad']),
      disponibilidadProveedor: disponibilidad(mi['disponibilidad_proveedor']),
    );
  }

  @override
  Future<bool> tieneEncargado() async {
    final r = await _http.obtener('/api/cuenta/mis-datos');
    final datos = r['datos'];
    final proveedor = datos is Map ? datos['proveedor'] : null;
    return proveedor is Map && proveedor['rol'] == 'operador';
  }

  @override
  Future<void> reenviarARevision() async {
    await _http.enviar('/api/proveedores/mi/reenviar');
  }

  @override
  Future<EstadoDisponibilidad> cambiarDisponibilidad(
    Disponibilidad valor,
  ) async {
    final r = await _http.guardar(
      '/api/proveedores/mi/disponibilidad',
      datos: {'disponibilidad': valor.codigo},
    );
    return disponibilidad(r['disponibilidad']);
  }
}
