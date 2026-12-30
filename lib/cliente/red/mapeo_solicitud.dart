import 'package:agroya/nucleo/contactos/domain/contacto.dart';

import 'dart:math' as math;

import 'package:decimal/decimal.dart';

import '../../nucleo/marketplace/dominio/dominio.dart';
import '../../nucleo/marketplace/dominio/estado_cola_oferta.dart';
import '../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../ofertas/domain/comparador_ofertas.dart';
import '../ofertas/domain/oferta_recibida.dart';
import '../solicitudes/domain/solicitud.dart';

/// Traducción entre el JSON de la API (`SolicitudServicio`, `Terreno`) y el
/// dominio de la app. Funciones puras: se prueban sin red. Los importes y las
/// hectáreas viajan como `string` decimal y nunca pasan por `double`
/// (ADR 0002).
abstract final class MapeoSolicitud {
  /// Santa Cruz de la Sierra: centro de reserva cuando un terreno no tiene
  /// geometría.
  static const centroPorDefecto = GeoPunto(-17.7833, -63.1821);

  static Decimal decimal(Object? valor, [Decimal? porDefecto]) {
    if (valor == null) return porDefecto ?? Decimal.zero;
    return Decimal.tryParse('$valor') ?? porDefecto ?? Decimal.zero;
  }

  static Decimal? decimalOpcional(Object? valor) =>
      valor == null ? null : Decimal.tryParse('$valor');

  static DateTime? fecha(Object? valor) {
    if (valor is! String) return null;
    final f = DateTime.tryParse(valor);
    return f == null ? null : (f.isUtc ? f.toLocal() : f);
  }

  /// Fecha de calendario (`2026-12-06`) como día local, sin hora.
  static DateTime? dia(Object? valor) {
    if (valor is! String) return null;
    final f = DateTime.tryParse(valor);
    return f == null ? null : DateTime(f.year, f.month, f.day);
  }

  /// `2026-12-06`, para enviar una fecha de calendario.
  static String diaApi(DateTime f) =>
      '${f.year.toString().padLeft(4, '0')}-'
      '${f.month.toString().padLeft(2, '0')}-'
      '${f.day.toString().padLeft(2, '0')}';

  /// Cuántos metros mide un grado de latitud, para dibujar el contorno de
  /// reserva.
  static const _metrosPorGrado = 111320.0;

  /// Contorno del terreno a partir de su GeoJSON (`Polygon` o
  /// `MultiPolygon`). Sin contorno devuelve un cuadrado de reserva con la
  /// superficie del terreno, solo para ubicarlo en el mapa: centrado en el
  /// punto marcado si la geometría es un `Point`, o en [centro] si no hay
  /// geometría.
  static List<GeoPunto> poligono(
    Object? geometria, {
    required Decimal hectareas,
    required GeoPunto centro,
  }) {
    final real = _poligonoGeoJson(geometria);
    if (real.length >= 3) return real;
    return _cuadradoDeReserva(punto(geometria) ?? centro, hectareas);
  }

  /// El punto de una geometría GeoJSON `Point` (`[longitud, latitud]`), o
  /// `null` si la geometría es otra o no está.
  static GeoPunto? punto(Object? geometria) {
    if (geometria is! Map || geometria['type'] != 'Point') return null;
    final c = geometria['coordinates'];
    if (c is! List || c.length < 2 || c[0] is! num || c[1] is! num) {
      return null;
    }
    return GeoPunto((c[1] as num).toDouble(), (c[0] as num).toDouble());
  }

  /// `{type: Point}` en GeoJSON para una propiedad marcada con un punto.
  static Map<String, dynamic> geoJsonPunto(GeoPunto p) => {
    'type': 'Point',
    'coordinates': [p.longitud, p.latitud],
  };

  static List<GeoPunto> _poligonoGeoJson(Object? geometria) {
    if (geometria is! Map) return const [];
    var coordenadas = geometria['coordinates'];
    if (geometria['type'] == 'MultiPolygon' &&
        coordenadas is List &&
        coordenadas.isNotEmpty) {
      coordenadas = coordenadas.first;
    }
    if (coordenadas is! List || coordenadas.isEmpty) return const [];
    final anillo = coordenadas.first;
    if (anillo is! List) return const [];
    final puntos = <GeoPunto>[];
    for (final par in anillo) {
      if (par is List && par.length >= 2 && par[0] is num && par[1] is num) {
        // GeoJSON ordena [longitud, latitud].
        puntos.add(
          GeoPunto((par[1] as num).toDouble(), (par[0] as num).toDouble()),
        );
      }
    }
    if (puntos.length > 1 && puntos.first == puntos.last) puntos.removeLast();
    return puntos;
  }

  static List<GeoPunto> _cuadradoDeReserva(GeoPunto centro, Decimal hectareas) {
    // Solo geometría de dibujo: la superficie de negocio sigue siendo Decimal.
    final lado = math.sqrt(math.max(hectareas.toDouble(), 0.5) * 10000);
    final dLat = lado / 2 / _metrosPorGrado;
    final dLng =
        lado / 2 / (_metrosPorGrado * math.cos(centro.latitud * math.pi / 180));
    return [
      GeoPunto(centro.latitud - dLat, centro.longitud - dLng),
      GeoPunto(centro.latitud - dLat, centro.longitud + dLng),
      GeoPunto(centro.latitud + dLat, centro.longitud + dLng),
      GeoPunto(centro.latitud + dLat, centro.longitud - dLng),
    ];
  }

  /// `{type: Polygon}` en GeoJSON para un contorno dibujado en la app.
  static Map<String, dynamic> geoJson(List<GeoPunto> poligono) {
    final anillo = [
      for (final p in poligono) [p.longitud, p.latitud],
      [poligono.first.longitud, poligono.first.latitud],
    ];
    return {
      'type': 'Polygon',
      'coordinates': [anillo],
    };
  }

  /// Cuerpo de `POST /api/terrenos` para una propiedad marcada con un punto
  /// (el centro de [lote]). [uuidCliente] nace en el dispositivo y se
  /// reutiliza en los reintentos: el servidor devuelve el mismo terreno. Sin
  /// `cultivo` ni `limpieza`: son de cada solicitud (ADR 0062).
  static Map<String, dynamic> terrenoNuevo({
    required String uuidCliente,
    required Lote lote,
    String? accesos,
  }) {
    final referencias = accesos?.trim();
    return {
      'uuid_cliente': uuidCliente,
      'nombre': lote.nombre,
      'hectareas': '${lote.hectareas}',
      'geometria': geoJsonPunto(lote.centro),
      if (referencias != null && referencias.isNotEmpty)
        'referencias_acceso': referencias,
      // Dónde queda: códigos del catálogo y texto libre. El municipio
      // viaja siempre (vacío como `null`) para que al corregir un terreno
      // se pueda borrarlo.
      'departamento_codigo': ?lote.lugar.departamentoCodigo,
      'provincia_codigo': ?lote.lugar.provinciaCodigo,
      'municipio': _vacioANulo(lote.lugar.municipio),
    };
  }

  static String? _vacioANulo(String? texto) {
    final t = texto?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  static Lote lote(
    Map<String, dynamic> terreno, {
    CatalogoUbicaciones ubicaciones = CatalogoUbicaciones.vacio,
    String? cultivoDeSolicitud,
  }) {
    final hectareas = decimal(terreno['hectareas']);
    final poligono = MapeoSolicitud.poligono(
      terreno['geometria'],
      hectareas: hectareas,
      centro: centroPorDefecto,
    );
    return Lote(
      id: '${terreno['id']}',
      nombre: '${terreno['nombre'] ?? 'Terreno'}',
      ubicacion:
          ubicaciones.etiqueta(
            departamentoCodigo: _texto(terreno['departamento_codigo']),
            provinciaCodigo: _texto(terreno['provincia_codigo']),
            municipio: _texto(terreno['municipio']),
          ) ??
          CatalogoUbicaciones.sinIndicar,
      cultivo: '${terreno['cultivo'] ?? cultivoDeSolicitud ?? ''}',
      hectareas: hectareas,
      poligono: poligono,
      fotos: FotoTerreno.lista(terreno['fotos']),
      limpieza: _texto(terreno['limpieza']),
      lugar: UbicacionTerreno(
        departamentoCodigo: _texto(terreno['departamento_codigo']),
        provinciaCodigo: _texto(terreno['provincia_codigo']),
        municipio: _texto(terreno['municipio']),
      ),
    );
  }

  /// Tipo de aplicación del contrato (`tipo_aplicacion`) a partir de los
  /// productos elegidos. Un insumo [solido] (fertilizante granulado, semilla
  /// de pasto) no es ninguno de los del enum: va como `otro`, con el nombre
  /// en `producto_indicado`. Coadyuvante y antiespumante tampoco tienen
  /// valor propio: solos, `otro`.
  static String tipoAplicacion(String producto, {bool solido = false}) {
    if (solido) return 'otro';
    final p = producto.toLowerCase();
    if (p.contains('herbicida') || p.contains('glifosato')) return 'herbicida';
    if (p.contains('insecticida') || p.contains('piretroide')) {
      return 'insecticida';
    }
    if (p.contains('fungicida') ||
        p.contains('triazol') ||
        p.contains('estrobilurina')) {
      return 'fungicida';
    }
    if (p.contains('fertilizante')) return 'fertilizante_foliar';
    if (p.contains('desecante')) return 'desecante';
    return 'otro';
  }

  /// La solicitud tal como la devuelve `GET /api/solicitudes[/{id}]`.
  static Solicitud solicitud(
    Map<String, dynamic> j, {
    CatalogoUbicaciones ubicaciones = CatalogoUbicaciones.vacio,
    int? puntajeDelCliente,
    String? nombreProveedor,
    int? ofertasVigentes,
    String? telefonoProveedor,
    String? dronProveedor,
  }) {
    final proveedor = j['proveedor'] is Map
        ? Map<String, dynamic>.from(j['proveedor'] as Map)
        : const <String, dynamic>{};
    final dron = proveedor['dron'] is Map
        ? Map<String, dynamic>.from(proveedor['dron'] as Map)
        : const <String, dynamic>{};
    final marcaModelo = [
      for (final p in [dron['marca'], dron['modelo']])
        if (p is String && p.trim().isNotEmpty) p.trim(),
    ].join(' ');
    final terreno = j['terreno'] is Map
        ? Map<String, dynamic>.from(j['terreno'] as Map)
        : <String, dynamic>{
            'id': j['terreno_id'],
            'nombre': 'Terreno',
            'hectareas': j['hectareas_solicitadas'],
          };
    // La ubicación congelada al publicar manda sobre la del terreno.
    for (final clave in const [
      'departamento_codigo',
      'provincia_codigo',
      'municipio',
    ]) {
      if (_texto(j[clave]) != null) terreno[clave] = j[clave];
    }
    final lote = MapeoSolicitud.lote(
      terreno,
      ubicaciones: ubicaciones,
      cultivoDeSolicitud: j['cultivo'] as String?,
    );
    final historial = <CambioEstado>[];
    final crudo = j['historial'];
    if (crudo is List) {
      for (final paso in crudo) {
        if (paso is! Map) continue;
        final momento = fecha(paso['creado_en']);
        if (momento == null) continue;
        historial.add(
          CambioEstado(
            estado: EstadoSolicitud.desdeApi(paso['estado_nuevo'] as String?),
            momento: momento,
          ),
        );
      }
    }
    final acceso = terreno['referencias_acceso'];
    return Solicitud(
      id: '${j['id']}',
      lote: lote,
      hectareas: decimal(j['hectareas_solicitadas']),
      cultivo: '${j['cultivo'] ?? lote.cultivo}',
      producto: '${j['producto_indicado'] ?? ''}',
      tipoAplicacion: '${j['tipo_aplicacion'] ?? 'otro'}',
      ventanaDesde: dia(j['ventana_desde']) ?? DateTime.now(),
      ventanaHasta:
          dia(j['ventana_hasta']) ?? dia(j['ventana_desde']) ?? DateTime.now(),
      observaciones: j['observaciones'] as String?,
      detalleHectareas: _texto(j['detalle_hectareas']),
      contactosDelOperador: PersonaContacto.lista(j['contactos_del_operador']),
      accesos: acceso is String && acceso.trim().isNotEmpty ? acceso : null,
      precioHaPropuesto: decimal(j['precio_ha_propuesto']),
      precioHaAcordado: decimalOpcional(j['precio_ha_acordado']),
      montoEstimado: decimalOpcional(j['monto_estimado']),
      montoFinal: decimalOpcional(j['monto_final']),
      estado: EstadoSolicitud.desdeApi(j['estado'] as String?),
      proveedorId: j['proveedor_id'] == null ? null : '${j['proveedor_id']}',
      ofertaAdjudicadaId: j['oferta_adjudicada_id'] == null
          ? null
          : '${j['oferta_adjudicada_id']}',
      venceEn: fecha(j['vence_en']),
      publicadaEn: fecha(j['publicada_en']),
      motivoCancelacion: j['motivo_cancelacion'] as String?,
      historial: historial,
      puntajeDelCliente: puntajeDelCliente,
      nombreProveedor: nombreProveedor,
      ofertasVigentes: ofertasVigentes,
      telefonoProveedor:
          telefonoProveedor ??
          _texto(proveedor['telefono'] ?? j['proveedor_telefono']),
      dronProveedor:
          dronProveedor ?? (marcaModelo.isEmpty ? null : marcaModelo),
      rescindidaPor: RescindidaPor.desdeApi(j['rescindida_por'] as String?),
      motivoRescision: _texto(j['motivo_rescision']),
      rescindidaEn: fecha(j['rescindida_en']),
      calificacion: calificacion(j['calificacion']),
      acciones: acciones(j['acciones']),
      republicadaDeId: _id(j['republicada_de_id']),
      republicadaEnId: _id(j['republicada_en_id']),
      tipoInsumo: _texto(j['tipo_insumo']),
      productos: [
        if (j['productos'] case final List l)
          for (final c in l)
            if (c is String) c,
      ],
      numeroAplicaciones: j['numero_aplicaciones'] is int
          ? j['numero_aplicaciones'] as int
          : null,
      aportaProducto: _texto(j['aporta_producto']) ?? 'cliente',
      urgente: j['urgente'] == true,
      fechaLimite: dia(j['fecha_limite']),
      motivoUrgencia: _texto(j['motivo_urgencia']),
      limpieza: _texto(j['limpieza']),
      disposicionLotes: _texto(j['disposicion_lotes']),
    );
  }

  /// El bloque `acciones` del servidor. Ausente o mal formado: no se ofrece
  /// ninguna acción (la app no la deduce del estado).
  static AccionesSolicitud acciones(Object? bloque) {
    if (bloque is! Map) return AccionesSolicitud.ninguna;
    return AccionesSolicitud(
      puedeRepublicar: bloque['puede_republicar'] == true,
      puedeEditar: bloque['puede_editar'] == true,
      camposEditables: {
        if (bloque['campos_editables'] case final List l)
          for (final c in l)
            if (c is String) c,
      },
    );
  }

  static String? _id(Object? valor) => valor == null ? null : '$valor';

  /// El bloque `calificacion` del servidor. Ausente o mal formado: no se
  /// ofrece calificar (la app no lo deduce del estado).
  static CalificacionDeSolicitud calificacion(Object? bloque) {
    if (bloque is! Map) return CalificacionDeSolicitud.ninguna;
    return CalificacionDeSolicitud(
      puedeCalificar: bloque['puede_calificar'] == true,
      venceEn: fecha(bloque['vence_en']),
      yaCalifico: bloque['ya_califico'] == true,
    );
  }

  static String? _texto(Object? valor) {
    if (valor is! String) return null;
    final t = valor.trim();
    return t.isEmpty ? null : t;
  }

  /// La oferta tal como la devuelve `GET /api/solicitudes/{id}/ofertas`.
  static OfertaRecibida oferta(Map<String, dynamic> j) {
    final p = j['proveedor'] is Map
        ? Map<String, dynamic>.from(j['proveedor'] as Map)
        : <String, dynamic>{};
    final d = p['dron'] is Map
        ? Map<String, dynamic>.from(p['dron'] as Map)
        : <String, dynamic>{};
    final fotos = <FotoDron>[];
    if (d['fotos'] is List) {
      for (final f in d['fotos'] as List) {
        if (f is! Map) continue;
        final url = f['url'] ?? f['archivo'];
        if (url is! String) continue;
        fotos.add(
          FotoDron(
            id: '${f['id']}',
            ruta: url,
            rutaMiniatura: f['url_miniatura'] is String
                ? f['url_miniatura'] as String
                : null,
          ),
        );
      }
    }
    final historial = <OfertaRecibida>[];
    if (j['historial'] is List) {
      for (final h in j['historial'] as List) {
        if (h is Map) {
          historial.add(
            oferta({
              ...Map<String, dynamic>.from(h),
              'proveedor': p,
              'historial': null,
            }),
          );
        }
      }
    }
    return OfertaRecibida(
      id: '${j['id']}',
      solicitudId: '${j['solicitud_id']}',
      numero: (j['numero'] as num?)?.toInt() ?? 1,
      autor: j['autor'] == 'cliente'
          ? AutorOferta.cliente
          : AutorOferta.proveedor,
      precioHa: decimal(j['precio_ha']),
      montoEstimado: decimal(j['monto_estimado']),
      estado: _estadoOferta(j['estado'] as String?),
      esDefinitiva: j['es_definitiva'] == true,
      aceptaPropuesta: j['tipo'] == 'acepta_propuesta',
      puedeConversar:
          j['negociacion'] is Map &&
          (EstadoColaOferta.deCodigo(
                (j['negociacion'] as Map)['estado'] as String?,
              )?.permiteConversar ??
              false),
      nota: j['nota'] as String?,
      justificacionPrecio: j['justificacion_precio'] as String?,
      venceEn: fecha(j['vence_en']),
      creadaEn: fecha(j['creada_en']),
      ronda: historial,
      noDisponible: j['no_disponible'] == true,
      proveedor: ProveedorOfertante(
        id: '${j['proveedor_id'] ?? p['id']}',
        nombre: '${p['nombre'] ?? 'Operador'}',
        calificacion: double.tryParse('${p['calificacion_promedio']}') ?? 0,
        calificaciones: (p['calificaciones_conteo'] as num?)?.toInt() ?? 0,
        tasaCancelacion: double.tryParse('${p['tasa_cancelacion']}') ?? 0,
        marcaDron: d['marca'] as String?,
        modeloDron: d['modelo'] as String?,
        capacidadLitros: decimalOpcional(d['capacidad_tanque_l']),
        fotosDron: fotos,
        fotoUrl: p['foto_url'] as String?,
        tipo: CodigoTipoProveedor.deCodigo(p['tipo'] as String?),
      ),
    );
  }
}

/// `estado` de una oferta en la API; un valor desconocido se lee como
/// vigente, para no esconder una oferta que espera respuesta.
EstadoOferta _estadoOferta(String? valor) => switch (valor) {
  'aceptada' => EstadoOferta.aceptada,
  'reemplazada' => EstadoOferta.reemplazada,
  'rechazada' => EstadoOferta.rechazada,
  'retirada' => EstadoOferta.retirada,
  'vencida' => EstadoOferta.vencida,
  'cerrada' => EstadoOferta.cerrada,
  _ => EstadoOferta.vigente,
};
