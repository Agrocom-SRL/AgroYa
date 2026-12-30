import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

/// Traducción de un ítem de `GET /api/proveedores/mi/servicios` al dominio.
/// Las hectáreas y el dinero llegan como texto decimal y nunca pasan por
/// `double` (ADR 0002).
abstract final class MapeoContrato {
  static Contrato contrato(
    Map<String, dynamic> j, [
    CatalogoUbicaciones ubicaciones = CatalogoUbicaciones.vacio,
  ]) {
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
      terreno: _terreno(
        id,
        MapeoNegociacion.punto(j['centro']),
        cultivo,
        terrenoJson,
        ubicaciones.etiqueta(
              departamentoCodigo: _texto(j['departamento_codigo']),
              provinciaCodigo: _texto(j['provincia_codigo']),
              municipio: _texto(j['municipio']),
            ) ??
            CatalogoUbicaciones.sinIndicar,
      ),
      limpieza: _texto(j['limpieza']),
      disposicionLotes: _texto(j['disposicion_lotes']),
      referenciasAcceso: _texto(terrenoJson['referencias_acceso']),
      colindantesSensibles: _texto(terrenoJson['colindantes_sensibles']),
      precioHaAcordado: MapeoNegociacion.decimalOpcional(
        j['precio_ha_acordado'],
      ),
      montoFinal: MapeoNegociacion.decimalOpcional(j['monto_final']),
      contactoNombre: _texto(contacto['nombre']),
      contactoTelefono: _texto(contacto['telefono']),
      contactosDeReferencia: PersonaContacto.lista(
        j['contactos_de_referencia'],
      ),
      detalleHectareas: _texto(j['detalle_hectareas']),
      rescindidaPor: rescindidaPor,
      motivoRescision: _texto(j['motivo_rescision']),
      rescindidaEn: MapeoNegociacion.fecha(j['rescindida_en']),
      puedeCalificarCliente: _puedeCalificar(j),
    );
  }

  /// Lo dice el servidor: `calificacion.puede_calificar` y, si el bloque
  /// falta (servidor viejo), el campo obsoleto `puede_calificar_cliente`.
  static bool _puedeCalificar(Map<String, dynamic> j) {
    final bloque = j['calificacion'];
    if (bloque is Map && bloque['puede_calificar'] is bool) {
      return bloque['puede_calificar'] == true;
    }
    return j['puede_calificar_cliente'] == true;
  }

  static Lote? _terreno(
    int id,
    GeoPunto? centro,
    String? cultivo,
    Map<String, dynamic> terreno,
    String ubicacion,
  ) {
    if (terreno.isEmpty) return null;
    return Lote(
      id: 'servicio-$id',
      nombre: '${terreno['nombre'] ?? 'Terreno'}',
      ubicacion: ubicacion,
      cultivo: cultivo ?? '',
      hectareas: MapeoNegociacion.decimal(terreno['hectareas']),
      poligono: MapeoNegociacion.contornoOMarcador(
        terreno['geometria'],
        centro ?? MapeoNegociacion.punto(terreno['centro']),
      ),
    );
  }

  /// Texto no vacío, o `null`.
  static String? _texto(Object? valor) {
    if (valor == null) return null;
    final t = '$valor'.trim();
    return t.isEmpty ? null : t;
  }
}
