import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// `/api/proveedores/mi`, `/documentos`, `/mi/reenviar` y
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

  /// `null` si el tipo no es de los que la app pide (un registro viejo del
  /// servidor): se ignora, no se hace pasar por otro.
  static DocumentoEnviado? documento(Map<dynamic, dynamic> j) {
    final tipo = TipoDocumentoProveedor.deCodigo(j['tipo'] as String?);
    if (tipo == null) return null;
    return DocumentoEnviado(
      id: (j['id'] as num).toInt(),
      tipo: tipo,
      estado: EstadoDocumentoEnviado.deCodigo(j['estado'] as String?),
      venceEn: _fecha(j['vence_en']),
      motivoRechazo: j['motivo_rechazo'] as String?,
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
      disponibilidadEmpresa: disponibilidad(mi['disponibilidad_empresa']),
    );
  }

  @override
  Future<List<DocumentoEnviado>> documentos(int proveedorId) async {
    final r = await _http.obtener(
      '/api/proveedores/documentos',
      query: {'sujeto_tipo': 'proveedor', 'sujeto_id': proveedorId},
    );
    return [
      for (final d in (r['data'] as List? ?? const []))
        ?documento(d as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<DocumentoEnviado> subirDocumento(
    int proveedorId,
    DocumentoPorSubir documento,
  ) async {
    final r = await _http.subir(
      '/api/proveedores/documentos',
      campos: {
        'sujeto_tipo': 'proveedor',
        'sujeto_id': proveedorId,
        'tipo': documento.tipo.codigo,
      },
      campoArchivo: 'archivo',
      bytes: documento.bytes,
      nombreArchivo: '${documento.tipo.codigo}.jpg',
    );
    final d = CuentaProveedorRed.documento(r['documento'] as Map)!;
    return DocumentoEnviado(
      id: d.id,
      tipo: d.tipo,
      estado: d.estado,
      venceEn: d.venceEn,
      motivoRechazo: d.motivoRechazo,
      siguientePaso: SiguientePasoProveedor.deCodigo(r['siguiente_paso']),
    );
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
