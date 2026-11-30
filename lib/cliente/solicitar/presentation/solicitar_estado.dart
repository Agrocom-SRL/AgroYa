import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../contactos/domain/contacto.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/reglas_solicitud.dart';
import '../domain/solicitud_repositorio.dart' show TipoProducto, TipoTerreno;

/// Pasos del flujo, uno por pantalla.
enum PasoSolicitud { lote, aplicacion, cuando, precio }

/// Cómo indica el cliente el terreno: uno ya registrado o una propiedad nueva
/// marcada con un punto en el mapa.
enum ModoLote { guardado, nueva }

enum CargaSolicitud { cargando, lista, error }

/// Por qué no salió la solicitud.
enum FalloEnvio { sinConexion, rechazado, desconocido }

const _sinCambio = Object();

/// Estado completo del formulario de solicitud. Vive en el cubit, no en los
/// widgets: un fallo de envío o un cambio de paso nunca pierde lo escrito.
@immutable
class SolicitarEstado {
  const SolicitarEstado({
    required this.claveIdempotencia,
    this.carga = CargaSolicitud.cargando,
    this.lotes = const [],
    this.productos = const [],
    this.cultivos = const [],
    this.fechas = const [],
    this.paso = PasoSolicitud.lote,
    this.avanza = true,
    this.modoLote = ModoLote.guardado,
    this.loteGuardado,
    this.loteNuevo,
    this.tipoTerreno = TipoTerreno.limpio,
    this.distanciaTexto = '',
    this.hectareasTexto = '',
    this.cultivo,
    this.productosElegidos = const [],
    this.tipoProducto = TipoProducto.liquido,
    this.aplicaciones = 1,
    this.fecha,
    this.errorFecha,
    this.accesos = '',
    this.observaciones = '',
    this.precioTexto = '',
    this.justificacion = '',
    this.enviando = false,
    this.falloEnvio,
    this.mensajeRechazo,
    this.solicitud,
    this.contactos = const [],
    this.contactoId,
  });

  /// Nace al abrir el formulario y viaja en cada reintento.
  final String claveIdempotencia;
  final CargaSolicitud carga;
  final List<Lote> lotes;
  final List<String> productos;
  final List<String> cultivos;

  /// Fechas que se pueden elegir (anticipación mínima ya aplicada).
  final List<DateTime> fechas;
  final PasoSolicitud paso;

  /// Sentido del último cambio de paso, para la transición.
  final bool avanza;
  final ModoLote modoLote;
  final Lote? loteGuardado;

  /// La propiedad nueva que el cliente agregó en su página (un punto en el
  /// mapa); se crea en el servidor al publicar.
  final Lote? loteNuevo;

  final TipoTerreno tipoTerreno;

  /// Distancia en km desde la hacienda hasta el terreno, tal cual se escribió.
  final String distanciaTexto;

  /// Lo que hay escrito en el campo de hectáreas, tal cual.
  final String hectareasTexto;
  final String? cultivo;

  /// Productos marcados (se pueden aplicar varios).
  final List<String> productosElegidos;
  final TipoProducto tipoProducto;

  /// Número de aplicaciones de la fumigación (1 a 10).
  final int aplicaciones;

  /// Los productos marcados como un solo texto, o `null` si no hay ninguno.
  String? get producto =>
      productosElegidos.isEmpty ? null : productosElegidos.join(', ');
  final DateTime? fecha;
  final String? errorFecha;

  /// Cómo se llega al lote, para los pilotos que lo evalúan.
  final String accesos;
  final String observaciones;

  /// Lo que hay escrito en el campo de precio por hectárea, tal cual.
  final String precioTexto;

  /// La justificación opcional del precio, tal cual se escribió.
  final String justificacion;
  final bool enviando;
  final FalloEnvio? falloEnvio;

  /// Lo que dijo el servidor cuando rechazó la solicitud.
  final String? mensajeRechazo;

  /// La solicitud publicada; con valor, el flujo terminó.
  final Solicitud? solicitud;

  /// Contactos de referencia de un cliente empresa; vacío si es persona.
  final List<ContactoCliente> contactos;

  /// El contacto elegido para esta solicitud; por defecto, el principal.
  final int? contactoId;

  /// Superficie que sale del lote guardado; una propiedad nueva no la trae y
  /// el cliente la declara.
  Decimal? get hectareasCalculadas => switch (modoLote) {
    ModoLote.guardado => loteGuardado?.hectareas,
    ModoLote.nueva => loteNuevo?.hectareas,
  };

  /// Distancia desde la hacienda en km; `null` si está vacía o no sirve (es
  /// un dato opcional).
  Decimal? get distanciaKm {
    final limpio = distanciaTexto.trim().replaceAll(',', '.');
    if (limpio.isEmpty) return null;
    final valor = Decimal.tryParse(limpio);
    return valor == null || valor < Decimal.zero ? null : valor;
  }

  /// Lo escrito en la distancia no es un número válido.
  bool get errorDistancia =>
      distanciaTexto.trim().isNotEmpty && distanciaKm == null;

  ErrorHectareas? get errorHectareas {
    final base = ReglasSolicitud.errorDeHectareas(hectareasTexto);
    if (base != null) return base;
    // Un terreno ya registrado limita la superficie que se puede pedir.
    final tope = modoLote == ModoLote.guardado ? loteGuardado?.hectareas : null;
    final pedidas = ReglasSolicitud.parsearHectareas(hectareasTexto);
    if (tope != null && pedidas != null && pedidas > tope) {
      return ErrorHectareas.sobreLote;
    }
    return null;
  }

  /// Superficie a fumigar, o `null` si lo escrito no es válido.
  Decimal? get hectareas => errorHectareas == null
      ? ReglasSolicitud.parsearHectareas(hectareasTexto)
      : null;

  /// El terreno de la solicitud: el guardado, o la propiedad nueva marcada
  /// con un punto.
  Lote? get lote => switch (modoLote) {
    ModoLote.guardado => loteGuardado,
    ModoLote.nueva => loteNuevo,
  };

  /// El precio por hectárea escrito, o `null` si no sirve.
  Decimal? get precio => ReglasSolicitud.errorDePrecio(precioTexto) == null
      ? ReglasSolicitud.parsearPrecio(precioTexto)
      : null;

  /// El precio escrito dice algo incorrecto; `null` mientras el campo está
  /// vacío (no se regaña antes de escribir).
  ErrorPrecio? get errorPrecio => precioTexto.trim().isEmpty
      ? null
      : ReglasSolicitud.errorDePrecio(precioTexto);

  /// Total estimado con el precio propuesto.
  Decimal? get total {
    final ha = hectareas;
    final p = precio;
    return ha == null || p == null ? null : ha * p;
  }

  bool get puedeAvanzar => switch (paso) {
    PasoSolicitud.lote => lote != null,
    PasoSolicitud.aplicacion =>
      hectareas != null &&
          cultivo != null &&
          producto != null &&
          !errorDistancia,
    PasoSolicitud.cuando => fecha != null,
    PasoSolicitud.precio => precio != null && !enviando,
  };

  SolicitarEstado copiarCon({
    CargaSolicitud? carga,
    List<Lote>? lotes,
    List<String>? productos,
    List<String>? cultivos,
    List<DateTime>? fechas,
    PasoSolicitud? paso,
    bool? avanza,
    ModoLote? modoLote,
    Object? loteGuardado = _sinCambio,
    Object? loteNuevo = _sinCambio,
    TipoTerreno? tipoTerreno,
    String? distanciaTexto,
    String? hectareasTexto,
    Object? cultivo = _sinCambio,
    List<String>? productosElegidos,
    TipoProducto? tipoProducto,
    int? aplicaciones,
    Object? fecha = _sinCambio,
    Object? errorFecha = _sinCambio,
    String? accesos,
    String? observaciones,
    String? precioTexto,
    String? justificacion,
    bool? enviando,
    Object? falloEnvio = _sinCambio,
    Object? mensajeRechazo = _sinCambio,
    Solicitud? solicitud,
    List<ContactoCliente>? contactos,
    Object? contactoId = _sinCambio,
  }) => SolicitarEstado(
    claveIdempotencia: claveIdempotencia,
    carga: carga ?? this.carga,
    lotes: lotes ?? this.lotes,
    productos: productos ?? this.productos,
    cultivos: cultivos ?? this.cultivos,
    fechas: fechas ?? this.fechas,
    paso: paso ?? this.paso,
    avanza: avanza ?? this.avanza,
    modoLote: modoLote ?? this.modoLote,
    loteGuardado: identical(loteGuardado, _sinCambio)
        ? this.loteGuardado
        : loteGuardado as Lote?,
    loteNuevo: identical(loteNuevo, _sinCambio)
        ? this.loteNuevo
        : loteNuevo as Lote?,
    tipoTerreno: tipoTerreno ?? this.tipoTerreno,
    distanciaTexto: distanciaTexto ?? this.distanciaTexto,
    hectareasTexto: hectareasTexto ?? this.hectareasTexto,
    cultivo: identical(cultivo, _sinCambio) ? this.cultivo : cultivo as String?,
    productosElegidos: productosElegidos ?? this.productosElegidos,
    tipoProducto: tipoProducto ?? this.tipoProducto,
    aplicaciones: aplicaciones ?? this.aplicaciones,
    fecha: identical(fecha, _sinCambio) ? this.fecha : fecha as DateTime?,
    errorFecha: identical(errorFecha, _sinCambio)
        ? this.errorFecha
        : errorFecha as String?,
    accesos: accesos ?? this.accesos,
    observaciones: observaciones ?? this.observaciones,
    precioTexto: precioTexto ?? this.precioTexto,
    justificacion: justificacion ?? this.justificacion,
    enviando: enviando ?? this.enviando,
    falloEnvio: identical(falloEnvio, _sinCambio)
        ? this.falloEnvio
        : falloEnvio as FalloEnvio?,
    mensajeRechazo: identical(mensajeRechazo, _sinCambio)
        ? this.mensajeRechazo
        : mensajeRechazo as String?,
    solicitud: solicitud ?? this.solicitud,
    contactos: contactos ?? this.contactos,
    contactoId: identical(contactoId, _sinCambio)
        ? this.contactoId
        : contactoId as int?,
  );
}
