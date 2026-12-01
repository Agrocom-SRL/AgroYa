import '../../../dominio/dominio.dart';
import '../../negociacion/data/mapeo_negociacion.dart';
import '../domain/contrato.dart';

/// Traducción de un ítem de `GET /api/proveedores/mi/servicios` al dominio.
/// Las hectáreas y el dinero llegan como texto decimal y nunca pasan por
/// `double` (ADR 0002).
abstract final class MapeoContrato {
  static Contrato contrato(Map<String, dynamic> j) {
    final terrenoJson = j['terreno'] is Map
        ? Map<String, dynamic>.from(j['terreno'] as Map)
        : const <String, dynamic>{};
    final contacto = j['contacto'] is Map
        ? Map<String, dynamic>.from(j['contacto'] as Map)
        : const <String, dynamic>{};
    final id = (j['id'] as num).toInt();
    final cultivo = j['cultivo'] as String?;
    final rescindidaPor = _texto(j['rescindida_por']);
    return Contrato(
      id: id,
      estado: EstadoContrato.deServidor(
        j['estado'] as String?,
        rescindidaPor: rescindidaPor,
      ),
      hectareas: MapeoNegociacion.decimal(j['hectareas_solicitadas']),
      tipoAplicacion: _texto(j['tipo_aplicacion']),
      cultivo: cultivo,
      producto: _texto(j['producto_indicado']),
      aportaProducto: _texto(j['aporta_producto']),
      ventanaDesde: MapeoNegociacion.fecha(j['ventana_desde']),
      ventanaHasta: MapeoNegociacion.fecha(j['ventana_hasta']),
      urgente: j['urgente'] == true,
      observaciones: _texto(j['observaciones']),
      terreno: _terreno(id, cultivo, terrenoJson),
      accesoDificil: terrenoJson['acceso_dificil'] == true,
      referenciasAcceso: _texto(terrenoJson['referencias_acceso']),
      colindantesSensibles: _texto(terrenoJson['colindantes_sensibles']),
      precioHaAcordado: MapeoNegociacion.decimalOpcional(
        j['precio_ha_acordado'],
      ),
      montoFinal: MapeoNegociacion.decimalOpcional(j['monto_final']),
      contactoNombre: _texto(contacto['nombre']),
      contactoTelefono: _texto(contacto['telefono']),
      contactoCargo: _texto(contacto['cargo']),
      contactoEmpresa: _texto(contacto['empresa']),
      rescindidaPor: rescindidaPor,
      motivoRescision: _texto(j['motivo_rescision']),
      rescindidaEn: MapeoNegociacion.fecha(j['rescindida_en']),
      puedeCalificarCliente: j['puede_calificar_cliente'] == true,
    );
  }

  static Lote? _terreno(int id, String? cultivo, Map<String, dynamic> terreno) {
    final poligono = MapeoNegociacion.poligono(terreno['geometria']);
    if (poligono.length < 3) return null;
    return Lote(
      id: 'servicio-$id',
      nombre: '${terreno['nombre'] ?? 'Terreno'}',
      zona: '',
      cultivo: cultivo ?? '',
      hectareas: MapeoNegociacion.decimal(terreno['hectareas']),
      poligono: poligono,
    );
  }

  /// Texto no vacío, o `null`.
  static String? _texto(Object? valor) {
    if (valor == null) return null;
    final t = '$valor'.trim();
    return t.isEmpty ? null : t;
  }
}
