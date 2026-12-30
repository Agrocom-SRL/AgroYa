import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/dominio/autor_estado_oferta.dart';
import 'package:agroya/nucleo/marketplace/dominio/estado_cola_oferta.dart';

export 'package:agroya/nucleo/marketplace/dominio/autor_estado_oferta.dart';

/// Macrorregiones de Santa Cruz que el mercado distingue para decidir a
/// dónde ir (los valles frente a la Chiquitania).
enum Macrorregion {
  cercado('cercado', 'Cercado'),
  norteIntegrado('norte_integrado', 'Norte integrado'),
  chiquitania('chiquitania', 'Chiquitania'),
  valles('valles', 'Valles'),
  chaco('chaco', 'Chaco');

  const Macrorregion(this.codigo, this.etiqueta);

  /// Valor que viaja en la API.
  final String codigo;
  final String etiqueta;

  /// El orden de los filtros del mapa: primero los valles y la Chiquitania.
  static const ordenDeMapa = [
    valles,
    chiquitania,
    cercado,
    norteIntegrado,
    chaco,
  ];

  static Macrorregion? deCodigo(String? codigo) {
    for (final m in values) {
      if (m.codigo == codigo) return m;
    }
    return null;
  }
}

/// Cultivos fijos de los filtros rápidos del mapa. Soya y Maíz viajan como
/// `cultivo` (nombre del catálogo del servidor, que lo busca por coincidencia
/// parcial); Potrero viaja como `categoria_cultivo=pastura`, así incluye
/// Pasto y las demás pasturas. La etiqueta de pantalla sale de l10n.
enum CultivoFiltro {
  soya(nombreCatalogo: 'Soya'),
  maiz(nombreCatalogo: 'Maíz'),
  potrero(categoria: categoriaPastura);

  const CultivoFiltro({this.nombreCatalogo, this.categoria});

  /// Valor que viaja en la API (`cultivo`): no es texto de pantalla.
  final String? nombreCatalogo;

  /// Valor que viaja en la API (`categoria_cultivo`).
  final String? categoria;

  /// Código de la categoría de los pastos y potreros en el catálogo.
  static const categoriaPastura = 'pastura';

  /// Código de la categoría de los cultivos (siembra y cosecha).
  static const categoriaCultivo = 'cultivo';

  bool esDe(FiltrosMapa f) => nombreCatalogo != null
      ? f.cultivo == nombreCatalogo
      : f.categoriaCultivo == categoria;

  /// Lo elige o lo quita; elegir uno quita el cultivo que hubiera.
  FiltrosMapa alternar(FiltrosMapa f) => esDe(f)
      ? f.copiarCon(cultivo: () => null, categoriaCultivo: () => null)
      : f.copiarCon(
          cultivo: () => nombreCatalogo,
          categoriaCultivo: () => categoria,
        );

  /// Verdadero si [cultivo] es uno de los nombres fijos (Soya, Maíz), sin
  /// distinguir mayúsculas.
  static bool esFijo(String cultivo) => values.any(
    (c) => c.nombreCatalogo?.toLowerCase() == cultivo.trim().toLowerCase(),
  );
}

/// Estado de la negociación del propio proveedor sobre una solicitud
/// (`mi_negociacion` en el mapa).
enum MiNegociacion {
  ninguna('Sin oferta tuya'),
  vigente('Con oferta tuya'),
  cerrada('Negociación cerrada');

  const MiNegociacion(this.etiqueta);
  final String etiqueta;

  static MiNegociacion deCodigo(String? codigo) => switch (codigo) {
    'vigente' => vigente,
    'cerrada' || 'rechazada' || 'aceptada' => cerrada,
    // Una negociación activa (en cola, en la bandeja o en conversación) es
    // una oferta mía vigente: no se abre otra.
    'en_cola' || 'en_bandeja' || 'en_conversacion' => vigente,
    _ => ninguna,
  };
}

/// Una solicitud abierta del mercado, tal como la ve un operador antes de
/// ofertar: sin nombre, teléfono ni dirección del cliente (esos datos llegan
/// solo tras la adjudicación).
class SolicitudAbierta {
  const SolicitudAbierta({
    required this.id,
    required this.hectareas,
    required this.precioHaPropuesto,
    required this.ofertasVigentes,
    this.centro,
    this.lugar,
    this.macrorregion,
    this.cultivo,
    this.categoriaCultivo,
    this.tipoAplicacion,
    this.ventanaDesde,
    this.ventanaHasta,
    this.miNegociacion = MiNegociacion.ninguna,
    this.estadoCola,
    this.venceEn,
    this.productoIndicado,
    this.aportaProducto,
    this.urgente = false,
    this.observaciones,
    this.detalleHectareas,
    this.terreno,
    this.limpieza,
    this.referenciasAcceso,
    this.colindantesSensibles,
    this.disposicionLotes,
    this.justificacionPrecio,
    this.diasRestantes,
    this.fotoPortadaUrl,
    this.enOtroDepartamento = false,
    this.permitidaPorTrabajo = true,
  });

  final int id;

  /// `puede_ofertar` del detalle: `false` solo si el trabajo en marcha del
  /// operador no le deja tomar este. Lo decide el servidor; sin el dato,
  /// `true`.
  final bool permitidaPorTrabajo;
  final GeoPunto? centro;
  final Decimal hectareas;

  /// El cliente la amplió a otros departamentos y este no es uno de los que
  /// declaró el operador. Lo calcula el servidor.
  final bool enOtroDepartamento;

  /// Lo que propone el cliente por hectárea, en bolivianos.
  final Decimal precioHaPropuesto;

  /// Dónde queda, armada para mostrar con el catálogo del servidor
  /// («Ñuflo de Chávez, Santa Cruz»); `null` si no se sabe.
  final String? lugar;
  final Macrorregion? macrorregion;
  final String? cultivo;

  /// Categoría del catálogo del cultivo (`categoria_cultivo`: `cultivo` o
  /// `pastura`), solo en la lista; nula si no está en el catálogo.
  final String? categoriaCultivo;
  final String? tipoAplicacion;
  final DateTime? ventanaDesde;
  final DateTime? ventanaHasta;

  /// Cuántas ofertas vigentes tiene; no se ven las de otros operadores.
  final int ofertasVigentes;
  final MiNegociacion miNegociacion;

  /// Dónde está mi oferta según el servidor («en cola», «el cliente la está
  /// viendo», «en conversación»); `null` si no lo informó. Nunca trae
  /// posición ni datos de otras negociaciones.
  final EstadoColaOferta? estadoCola;
  final DateTime? venceEn;
  final String? productoIndicado;

  /// `cliente` o `proveedor`: quién pone el producto.
  final String? aportaProducto;
  final bool urgente;
  final String? observaciones;

  /// Lo que el cliente contó de sus hectáreas.
  final String? detalleHectareas;

  /// El terreno con su polígono; solo viene en el detalle.
  final Lote? terreno;

  /// Los obstáculos del terreno que declaró el cliente (`limpieza`); solo
  /// viene en el detalle.
  final String? limpieza;
  final String? referenciasAcceso;
  final String? colindantesSensibles;

  /// Cómo están dispuestos los lotes a fumigar (`disposicion_lotes`:
  /// `continuos`, `separados` o `distantes`); solo viene en el detalle y es
  /// nula si el cliente no la dio.
  final String? disposicionLotes;

  /// Por qué el cliente propone ese precio (opcional, hasta 500 caracteres);
  /// solo viene en el detalle.
  final String? justificacionPrecio;

  /// Días que faltan para la fecha límite de una solicitud urgente, tal como
  /// los entrega el servidor (`dias_restantes`); 0 es el último día. `null` si
  /// no es urgente o la fecha ya pasó. La app no los calcula.
  final int? diasRestantes;

  /// La primera foto del terreno (`foto_portada_url`) como URL absoluta
  /// firmada y temporal; `null` si la solicitud no tiene fotos. Solo se pide
  /// por HTTPS y no se guarda en disco.
  final String? fotoPortadaUrl;

  /// Monto estimado al precio propuesto: hectáreas por precio.
  Decimal get montoPropuesto => hectareas * precioHaPropuesto;

  /// Punto del mapa: el centro informado o el del polígono del detalle.
  GeoPunto? get ubicacion => centro ?? terreno?.centro;

  bool get puedeOfertar => miNegociacion != MiNegociacion.cerrada;
}

/// Orden de las solicitudes del mapa.
enum OrdenMapa {
  reciente('reciente', 'Más recientes'),
  precioHa('precio_ha', 'Mejor precio'),
  hectareas('hectareas', 'Más hectáreas');

  const OrdenMapa(this.codigo, this.etiqueta);
  final String codigo;
  final String etiqueta;
}

/// Filtros del mapa; todos los decide el usuario (no hay radio fijo).
class FiltrosMapa {
  const FiltrosMapa({
    this.macrorregion,
    this.hectareasMin,
    this.hectareasMax,
    this.precioHaMin,
    this.precioHaMax,
    this.cultivo,
    this.categoriaCultivo,
    this.urgente = false,
    this.orden = OrdenMapa.reciente,
  });

  final Macrorregion? macrorregion;
  final Decimal? hectareasMin;
  final Decimal? hectareasMax;
  final Decimal? precioHaMin;
  final Decimal? precioHaMax;
  final String? cultivo;

  /// Categoría del catálogo (`categoria_cultivo`): `pastura` para «Potrero».
  final String? categoriaCultivo;

  /// Solo las urgentes: lo filtra el servidor (`urgente=1`).
  final bool urgente;
  final OrdenMapa orden;

  bool get hayFiltros =>
      macrorregion != null ||
      hectareasMin != null ||
      hectareasMax != null ||
      precioHaMin != null ||
      precioHaMax != null ||
      (cultivo != null && cultivo!.isNotEmpty) ||
      categoriaCultivo != null ||
      urgente;

  FiltrosMapa copiarCon({
    Macrorregion? Function()? macrorregion,
    Decimal? Function()? hectareasMin,
    Decimal? Function()? hectareasMax,
    Decimal? Function()? precioHaMin,
    Decimal? Function()? precioHaMax,
    String? Function()? cultivo,
    String? Function()? categoriaCultivo,
    bool? urgente,
    OrdenMapa? orden,
  }) => FiltrosMapa(
    macrorregion: macrorregion != null ? macrorregion() : this.macrorregion,
    hectareasMin: hectareasMin != null ? hectareasMin() : this.hectareasMin,
    hectareasMax: hectareasMax != null ? hectareasMax() : this.hectareasMax,
    precioHaMin: precioHaMin != null ? precioHaMin() : this.precioHaMin,
    precioHaMax: precioHaMax != null ? precioHaMax() : this.precioHaMax,
    cultivo: cultivo != null ? cultivo() : this.cultivo,
    categoriaCultivo: categoriaCultivo != null
        ? categoriaCultivo()
        : this.categoriaCultivo,
    urgente: urgente ?? this.urgente,
    orden: orden ?? this.orden,
  );

  @override
  bool operator ==(Object other) =>
      other is FiltrosMapa &&
      other.macrorregion == macrorregion &&
      other.hectareasMin == hectareasMin &&
      other.hectareasMax == hectareasMax &&
      other.precioHaMin == precioHaMin &&
      other.precioHaMax == precioHaMax &&
      other.cultivo == cultivo &&
      other.categoriaCultivo == categoriaCultivo &&
      other.urgente == urgente &&
      other.orden == orden;

  @override
  int get hashCode => Object.hash(
    macrorregion,
    hectareasMin,
    hectareasMax,
    precioHaMin,
    precioHaMax,
    cultivo,
    categoriaCultivo,
    urgente,
    orden,
  );
}

enum TipoOferta { aceptaPropuesta, contraoferta }

/// Texto del estado de una oferta como lo lee el operador.
extension EtiquetaEstadoOferta on EstadoOferta {
  String get etiqueta => switch (this) {
    EstadoOferta.vigente => 'Vigente',
    EstadoOferta.aceptada => 'Aceptada',
    EstadoOferta.reemplazada => 'Respondida',
    EstadoOferta.rechazada => 'Rechazada',
    EstadoOferta.retirada => 'Retirada',
    EstadoOferta.vencida => 'Vencida',
    EstadoOferta.cerrada => 'Cerrada',
  };
}

/// Una oferta o contraoferta de la negociación. La app no replica las reglas
/// (rondas, vigencias, turno): lee `autor`, `estado`, `esDefinitiva` y
/// `venceEn` y habilita lo que el servidor permite.
class OfertaNegociada {
  const OfertaNegociada({
    required this.id,
    required this.uuidCliente,
    required this.solicitudId,
    required this.numero,
    required this.autor,
    required this.tipo,
    required this.precioHa,
    required this.monto,
    required this.estado,
    required this.esDefinitiva,
    required this.venceEn,
    this.nota,
    this.justificacionPrecio,
    this.creadaEn,
    this.respondidaEn,
    this.lugar,
    this.lote,
    this.noDisponible = false,
  });

  /// Retirada sola porque el operador cerró otro trato (`no_disponible`).
  final bool noDisponible;

  final int id;
  final String uuidCliente;
  final int solicitudId;

  /// Ronda de la negociación, desde 1.
  final int numero;
  final AutorOferta autor;
  final TipoOferta tipo;
  final Decimal precioHa;

  /// Monto estimado: hectáreas solicitadas por precio por hectárea.
  final Decimal monto;
  final EstadoOferta estado;
  final bool esDefinitiva;
  final DateTime venceEn;
  final String? nota;

  /// Por qué su autor propone ese precio; lo escribe solo el autor.
  final String? justificacionPrecio;
  final DateTime? creadaEn;
  final DateTime? respondidaEn;

  /// Departamento de la solicitud, con el nombre del catálogo; `null` si no
  /// se sabe.
  final String? lugar;

  /// Nombre del lote del cliente. El servidor solo lo envía cuando la
  /// solicitud quedó adjudicada a este proveedor; antes es nulo.
  final String? lote;

  /// Hectáreas de la solicitud, derivadas del monto estimado del servidor
  /// (hectáreas × precio por hectárea).
  Decimal get hectareas => precioHa == Decimal.zero
      ? Decimal.zero
      : (monto / precioHa).toDecimal(scaleOnInfinitePrecision: 4);

  /// Le toca responder al proveedor: la oferta vigente es del cliente.
  bool get esperaMiRespuesta =>
      estado == EstadoOferta.vigente && autor == AutorOferta.cliente;

  /// Espera al cliente: la oferta vigente es mía.
  bool get esperaAlCliente =>
      estado == EstadoOferta.vigente && autor == AutorOferta.proveedor;

  Duration restante(DateTime ahora) {
    final r = venceEn.difference(ahora);
    return r.isNegative ? Duration.zero : r;
  }
}

/// El trabajo que hoy limita lo que el operador puede tomar
/// (`trabajo_en_marcha`). Las fechas las calcula el servidor.
class TrabajoEnMarcha {
  const TrabajoEnMarcha({
    required this.solicitudId,
    this.inicio,
    this.puedeOfertarHasta,
  });

  final int solicitudId;
  final DateTime? inicio;

  /// Última fecha de fin que admite otro trabajo; `null` si ninguna.
  final DateTime? puedeOfertarHasta;
}

/// Una página del mapa de solicitudes abiertas y el cursor de la siguiente.
/// No es la página de «Mis solicitudes» del cliente: lista solicitudes
/// abiertas de otros, con cursor y sin resumen.
class PaginaSolicitudesAbiertas {
  const PaginaSolicitudesAbiertas({
    required this.solicitudes,
    this.siguienteCursor,
  });

  final List<SolicitudAbierta> solicitudes;
  final String? siguienteCursor;
}

/// «Solicitudes que quiero recibir» (`/api/notificaciones/preferencias`): si
/// el operador recibe las solicitudes nuevas y con qué filtros. Las
/// categorías de notificación de la cuenta viven en `/api/preferencias/avisos`
/// (ADR 0099 punto 5).
class PreferenciasAviso {
  const PreferenciasAviso({
    this.nuevasSolicitudes = true,
    this.macrorregiones = const [],
    this.hectareasMinimas,
    this.departamentosTrabajo = const [],
    this.tiposAplicacionExcluidos = const [],
  });

  final bool nuevasSolicitudes;

  /// Vacío: todas las regiones.
  final List<Macrorregion> macrorregiones;
  final Decimal? hectareasMinimas;

  /// Códigos de los departamentos donde trabaja el operador. Vacío: aún no
  /// los declaró. El servidor avisa de lo que está en ellos y de lo que el
  /// cliente amplió a otros.
  final List<String> departamentosTrabajo;

  /// Tipos de aplicación de los que no se avisa (`herbicida`, `desecante`...).
  final List<String> tiposAplicacionExcluidos;

  PreferenciasAviso copiarCon({
    bool? nuevasSolicitudes,
    List<Macrorregion>? macrorregiones,
    Decimal? Function()? hectareasMinimas,
    List<String>? departamentosTrabajo,
    List<String>? tiposAplicacionExcluidos,
  }) => PreferenciasAviso(
    nuevasSolicitudes: nuevasSolicitudes ?? this.nuevasSolicitudes,
    macrorregiones: macrorregiones ?? this.macrorregiones,
    hectareasMinimas: hectareasMinimas != null
        ? hectareasMinimas()
        : this.hectareasMinimas,
    departamentosTrabajo: departamentosTrabajo ?? this.departamentosTrabajo,
    tiposAplicacionExcluidos:
        tiposAplicacionExcluidos ?? this.tiposAplicacionExcluidos,
  );

  /// ¿Esta solicitud entra en lo que el operador pidió que le avisen?
  bool aplicaA(SolicitudAbierta s) {
    if (!nuevasSolicitudes) return false;
    if (macrorregiones.isNotEmpty &&
        (s.macrorregion == null || !macrorregiones.contains(s.macrorregion))) {
      return false;
    }
    final minimo = hectareasMinimas;
    if (minimo != null && s.hectareas < minimo) return false;
    return true;
  }
}
