import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/dominio/estado_cola_oferta.dart';
import 'package:agroya/nucleo/entorno/url_servidor.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';

/// Traducción del JSON de la API (`SolicitudAbierta`, `Oferta`, `Mensaje`,
/// `PreferenciasDeAviso`) al dominio. Hectáreas y dinero llegan como texto
/// decimal y nunca pasan por `double` (ADR 0002).
abstract final class MapeoNegociacion {
  static Decimal decimal(Object? valor, [Decimal? porDefecto]) {
    if (valor == null) return porDefecto ?? Decimal.zero;
    return Decimal.tryParse('$valor') ?? porDefecto ?? Decimal.zero;
  }

  static Decimal? decimalOpcional(Object? valor) =>
      valor == null ? null : Decimal.tryParse('$valor');

  static DateTime? fecha(Object? valor) =>
      valor == null ? null : DateTime.tryParse('$valor');

  /// Contorno de un polígono GeoJSON (`[[[lon, lat], ...]]`), sin el vértice
  /// de cierre repetido.
  static List<GeoPunto> poligono(Object? geometria) {
    if (geometria is! Map) return const [];
    final anillos = geometria['coordinates'];
    if (anillos is! List || anillos.isEmpty || anillos.first is! List) {
      return const [];
    }
    final puntos = <GeoPunto>[
      for (final c in anillos.first as List)
        if (c is List && c.length >= 2)
          GeoPunto((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ];
    if (puntos.length > 1 && puntos.first == puntos.last) {
      puntos.removeLast();
    }
    return puntos;
  }

  /// El contorno si trae 3 puntos o más; si no (las propiedades ya no tienen
  /// polígono), solo el marcador, o nada. El nombre del terreno no depende
  /// de esto y no se dibuja ningún polígono.
  static List<GeoPunto> contornoOMarcador(
    Object? geometria,
    GeoPunto? marcador,
  ) {
    final contorno = poligono(geometria);
    if (contorno.length >= 3) return contorno;
    return marcador == null ? const [] : [marcador];
  }

  static GeoPunto? punto(Object? centro) {
    if (centro is! Map) return null;
    final lat = centro['latitud'];
    final lon = centro['longitud'];
    if (lat is! num || lon is! num) return null;
    return GeoPunto(lat.toDouble(), lon.toDouble());
  }

  static SolicitudAbierta solicitud(
    Map<String, dynamic> j, [
    CatalogoUbicaciones ubicaciones = CatalogoUbicaciones.vacio,
  ]) {
    final terreno = j['terreno'];
    final lugar = ubicaciones.etiqueta(
      departamentoCodigo: _texto(j['departamento_codigo']),
      provinciaCodigo: _texto(j['provincia_codigo']),
      municipio: _texto(j['municipio']),
    );
    Lote? lote;
    if (terreno is Map) {
      lote = Lote(
        id: 'terreno-${j['id']}',
        nombre: '${terreno['nombre'] ?? 'Terreno'}',
        ubicacion: lugar ?? CatalogoUbicaciones.sinIndicar,
        // El cultivo es de la solicitud; el del terreno es de propiedades
        // viejas.
        cultivo: '${j['cultivo'] ?? terreno['cultivo'] ?? ''}',
        hectareas: decimal(terreno['hectareas']),
        poligono: contornoOMarcador(
          terreno['geometria'],
          punto(j['centro']) ?? punto(terreno['centro']),
        ),
        fotos: FotoTerreno.lista(terreno['fotos']),
      );
    }
    return SolicitudAbierta(
      id: j['id'] as int,
      centro: punto(j['centro']),
      hectareas: decimal(j['hectareas_solicitadas']),
      precioHaPropuesto: decimal(j['precio_ha_propuesto']),
      ofertasVigentes: (j['ofertas_vigentes'] as num?)?.toInt() ?? 0,
      lugar: lugar,
      macrorregion: Macrorregion.deCodigo(j['macrorregion'] as String?),
      cultivo: j['cultivo'] as String?,
      categoriaCultivo: _texto(j['categoria_cultivo']),
      tipoAplicacion: j['tipo_aplicacion'] as String?,
      ventanaDesde: fecha(j['ventana_desde']),
      ventanaHasta: fecha(j['ventana_hasta']),
      miNegociacion: MiNegociacion.deCodigo(_estadoNegociacion(j)),
      estadoCola: EstadoColaOferta.deCodigo(_estadoNegociacion(j)),
      venceEn: fecha(j['vence_en']),
      productoIndicado: j['producto_indicado'] as String?,
      aportaProducto: j['aporta_producto'] as String?,
      urgente: j['urgente'] == true,
      enOtroDepartamento: j['en_otro_departamento'] == true,
      permitidaPorTrabajo: j['puede_ofertar'] != false,
      observaciones: _texto(j['observaciones']),
      detalleHectareas: _texto(j['detalle_hectareas']),
      terreno: lote,
      limpieza: _texto(j['limpieza']),
      referenciasAcceso: terreno is Map
          ? terreno['referencias_acceso'] as String?
          : null,
      colindantesSensibles: terreno is Map
          ? terreno['colindantes_sensibles'] as String?
          : null,
      disposicionLotes: _texto(j['disposicion_lotes']),
      justificacionPrecio: j['justificacion_precio'] as String?,
      diasRestantes: (j['dias_restantes'] as num?)?.toInt(),
      fotoPortadaUrl: switch (_texto(j['foto_portada_url'])) {
        final url? => resolverUrlServidor(url),
        null => null,
      },
    );
  }

  /// `mi_negociacion` llega como el código del estado o como un objeto con
  /// su `estado`; en los dos casos es solo el estado de mi propia oferta.
  static String? _estadoNegociacion(Map<String, dynamic> j) {
    final n = j['mi_negociacion'];
    if (n is Map) return n['estado'] as String?;
    return n is String ? n : null;
  }

  /// Texto no vacío, o `null`.
  static String? _texto(Object? valor) {
    if (valor == null) return null;
    final t = '$valor'.trim();
    return t.isEmpty ? null : t;
  }

  /// La oferta del servidor. Solo trae el código del departamento de la
  /// solicitud: con el catálogo se le pone nombre.
  static OfertaNegociada oferta(
    Map<String, dynamic> j, [
    CatalogoUbicaciones ubicaciones = CatalogoUbicaciones.vacio,
  ]) => OfertaNegociada(
    id: j['id'] as int,
    uuidCliente: '${j['uuid_cliente']}',
    solicitudId: j['solicitud_id'] as int,
    numero: (j['numero'] as num?)?.toInt() ?? 1,
    autor: j['autor'] == 'cliente'
        ? AutorOferta.cliente
        : AutorOferta.proveedor,
    tipo: j['tipo'] == 'acepta_propuesta'
        ? TipoOferta.aceptaPropuesta
        : TipoOferta.contraoferta,
    precioHa: decimal(j['precio_ha']),
    monto: decimal(j['monto_estimado']),
    estado: switch (j['estado']) {
      'vigente' => EstadoOferta.vigente,
      'aceptada' => EstadoOferta.aceptada,
      'reemplazada' => EstadoOferta.reemplazada,
      'rechazada' => EstadoOferta.rechazada,
      'retirada' => EstadoOferta.retirada,
      'vencida' => EstadoOferta.vencida,
      _ => EstadoOferta.cerrada,
    },
    esDefinitiva: j['es_definitiva'] == true,
    venceEn: fecha(j['vence_en']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    nota: j['nota'] as String?,
    justificacionPrecio: j['justificacion_precio'] as String?,
    creadaEn: fecha(j['creada_en']),
    respondidaEn: fecha(j['respondida_en']),
    lugar: ubicaciones.nombreDepartamento(_texto(j['departamento_codigo'])),
    lote: j['lote'] as String?,
    noDisponible: j['no_disponible'] == true,
  );

  static TrabajoEnMarcha? trabajoEnMarcha(Object? j) {
    if (j is! Map) return null;
    final id = (j['solicitud_id'] as num?)?.toInt();
    if (id == null) return null;
    return TrabajoEnMarcha(
      solicitudId: id,
      inicio: fecha(j['inicio']),
      puedeOfertarHasta: fecha(j['puede_ofertar_hasta']),
    );
  }

  static MensajeChat mensaje(Map<String, dynamic> j) => MensajeChat(
    id: '${j['id'] as int}',
    claveCliente: j['uuid_cliente'] as String?,
    propio: j['propio'] == true,
    texto: '${j['texto']}',
    creadoEn: fecha(j['creado_en']) ?? DateTime.now(),
    leido: j['leido_en'] != null,
    tipo: switch (j['tipo']) {
      'foto' => TipoMensajeChat.foto,
      'sistema' => TipoMensajeChat.sistema,
      _ => TipoMensajeChat.texto,
    },
    evento: j['evento'] as String?,
    ruta: j['url'] as String?,
    oculto: j['oculto'] == true,
    puedeReportar: j['puede_reportar'] == true,
    reportadoPorMi: j['reportado_por_mi'] == true,
  );

  static PreferenciasAviso preferencias(Map<String, dynamic> j) {
    final nuevas = j['nuevas_solicitudes'];
    final mapa = nuevas is Map ? nuevas : const {};
    return PreferenciasAviso(
      nuevasSolicitudes: mapa['activo'] != false,
      macrorregiones: [
        for (final m in (mapa['macrorregiones'] as List? ?? const []))
          ?Macrorregion.deCodigo('$m'),
      ],
      hectareasMinimas: decimalOpcional(mapa['hectareas_minimas']),
      departamentosTrabajo: [
        for (final d in (mapa['departamentos_trabajo'] as List? ?? const []))
          '$d',
      ],
      tiposAplicacionExcluidos: [
        for (final t
            in (mapa['tipos_aplicacion_excluidos'] as List? ?? const []))
          '$t',
      ],
    );
  }

  static Map<String, dynamic> preferenciasAJson(PreferenciasAviso p) => {
    'nuevas_solicitudes': {
      'activo': p.nuevasSolicitudes,
      // El contrato vigente no conoce `macrorregiones` (un 422 rechazaría
      // todo el guardado); los filtros son por departamento y tipo.
      'hectareas_minimas': p.hectareasMinimas?.toString(),
      // Lista vacía no se envía: el servidor la rechaza (`filtro_invalido`);
      // `null` quita el filtro.
      'departamentos_trabajo': p.departamentosTrabajo.isEmpty
          ? null
          : p.departamentosTrabajo,
      'tipos_aplicacion_excluidos': p.tiposAplicacionExcluidos,
    },
  };

  /// Parámetros de consulta del mapa a partir de los filtros.
  static Map<String, dynamic> consulta(FiltrosMapa f, {String? cursor}) => {
    if (f.macrorregion != null) 'macrorregion': f.macrorregion!.codigo,
    if (f.hectareasMin != null) 'hectareas_min': f.hectareasMin.toString(),
    if (f.hectareasMax != null) 'hectareas_max': f.hectareasMax.toString(),
    if (f.precioHaMin != null) 'precio_ha_min': f.precioHaMin.toString(),
    if (f.precioHaMax != null) 'precio_ha_max': f.precioHaMax.toString(),
    if (f.cultivo != null && f.cultivo!.isNotEmpty) 'cultivo': f.cultivo,
    if (f.categoriaCultivo != null) 'categoria_cultivo': f.categoriaCultivo,
    if (f.urgente) 'urgente': '1',
    'orden': f.orden.codigo,
    'cursor': ?cursor,
  };
}
