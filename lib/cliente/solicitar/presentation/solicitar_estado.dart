import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/ui/componentes/fecha_en_cuadros.dart';
import '../../cultivos/domain/cultivo_sugerido.dart';
import '../../contactos/domain/contacto.dart';
import '../../cuenta/domain/cuenta_repositorio.dart' show EstadoCuentaCliente;
import '../../solicitudes/domain/solicitud.dart';
import '../domain/reglas_solicitud.dart';
import '../domain/solicitud_repositorio.dart'
    show DisposicionLotes, MotivoUrgencia, TipoProducto, TipoTerreno;

/// Pasos del flujo, uno por pantalla.
enum PasoSolicitud { lote, aplicacion, cuando, precio }

/// Cómo indica el cliente el terreno: uno ya registrado o una propiedad nueva
/// marcada con un punto en el mapa.
enum ModoLote { guardado, nueva }

enum CargaSolicitud { cargando, lista, error }

/// Por qué no salió la solicitud. [cuentaNoAprobada] no es una pantalla de
/// error: deja el formulario con la publicación bloqueada y su aviso.
/// [terrenoSinUbicacion]: el servidor pide completar el departamento y la
/// provincia de la propiedad.
enum FalloEnvio {
  sinConexion,
  rechazado,
  cuentaNoAprobada,
  terrenoSinUbicacion,
  desconocido,
}

const _sinCambio = Object();

/// Estado completo del formulario de solicitud. Vive en el cubit, no en los
/// widgets: un fallo de envío o un cambio de paso nunca pierde lo escrito.
@immutable
class SolicitarEstado {
  const SolicitarEstado({
    required this.claveIdempotencia,
    this.carga = CargaSolicitud.cargando,
    this.lotes = const [],
    this.catalogoProductos = const {},
    this.cultivos = const [],
    this.fechas = const [],
    this.fechasLimite = const [],
    this.paso = PasoSolicitud.lote,
    this.avanza = true,
    this.modoLote = ModoLote.guardado,
    this.loteGuardado,
    this.loteNuevo,
    this.tipoTerreno,
    this.hectareasTexto = '',
    this.cultivo,
    this.productosElegidos = const [],
    this.tipoProducto = TipoProducto.liquido,
    this.aplicaciones = 1,
    this.cuadrosFecha = FechaEnCuadros.vacia,
    this.errorFecha,
    this.urgente = false,
    this.cuadrosLimite = FechaEnCuadros.vacia,
    this.errorFechaLimite,
    this.motivoUrgencia,
    this.disposicionLotes,
    this.accesos = '',
    this.observaciones = '',
    this.precioTexto = '',
    this.justificacion = '',
    this.enviando = false,
    this.falloEnvio,
    this.mensajeRechazo,
    this.cuentaEnEspera = false,
    this.solicitud,
    this.contactos = const [],
    this.contactoId,
    this.estadoCuenta = EstadoCuentaCliente.aprobado,
  });

  /// Nace al abrir el formulario y viaja en cada reintento.
  final String claveIdempotencia;
  final CargaSolicitud carga;
  final List<Lote> lotes;

  /// Los productos que se pueden marcar, por presentación.
  final Map<TipoProducto, List<String>> catalogoProductos;
  final List<CultivoSugerido> cultivos;

  /// Fechas que se pueden elegir, de hoy a la anticipación máxima.
  final List<DateTime> fechas;

  /// Fechas límite que se pueden elegir para una urgente (de hoy al tope).
  final List<DateTime> fechasLimite;
  final PasoSolicitud paso;

  /// Sentido del último cambio de paso, para la transición.
  final bool avanza;
  final ModoLote modoLote;
  final Lote? loteGuardado;

  /// La propiedad nueva que el cliente agregó en su página (un punto en el
  /// mapa); se crea en el servidor al publicar.
  final Lote? loteNuevo;

  /// Obstáculos que eligió el cliente, o la sugerencia de una propiedad
  /// antigua; `null` mientras no elija.
  final TipoTerreno? tipoTerreno;

  /// Lo que hay escrito en el campo de hectáreas, tal cual.
  final String hectareasTexto;
  final String? cultivo;

  /// Productos marcados (se pueden aplicar varios), todos de la
  /// presentación elegida.
  final List<String> productosElegidos;

  /// La presentación elegida: se elige primero y decide [productos].
  final TipoProducto tipoProducto;

  /// Número de aplicaciones de la fumigación (1 a 3).
  final int aplicaciones;

  /// Los productos que se ofrecen para la presentación elegida.
  List<String> get productos => catalogoProductos[tipoProducto] ?? const [];

  /// Los productos marcados como un solo texto, o `null` si no hay ninguno.
  String? get producto =>
      productosElegidos.isEmpty ? null : productosElegidos.join(', ');

  /// La fecha deseada como se eligió en los cuadros «Año | Mes | Día»;
  /// puede estar a medias mientras el cliente la arma.
  final FechaEnCuadros cuadrosFecha;

  /// La fecha deseada completa, o `null` mientras falte algún cuadro.
  DateTime? get fecha => cuadrosFecha.fecha;
  final String? errorFecha;

  /// La declaró el cliente con «Es urgente»; la app nunca la marca sola.
  final bool urgente;

  /// La fecha límite de la urgente en sus cuadros (puede estar a medias).
  final FechaEnCuadros cuadrosLimite;

  /// Fecha límite de la urgente: obligatoria mientras [urgente].
  DateTime? get fechaLimite => cuadrosLimite.fecha;

  /// Primer día que se ofrece como fecha límite: de hoy en adelante y nunca
  /// antes de la fecha deseada; `null` sin fechas límite posibles.
  DateTime? get primerDiaLimite {
    if (fechasLimite.isEmpty) return null;
    final f = fecha;
    return f != null && f.isAfter(fechasLimite.first) ? f : fechasLimite.first;
  }

  /// Hoy según el reloj del cubit: la primera fecha límite posible (las
  /// fechas límite van de hoy al tope). Los calendarios lo marcan.
  DateTime? get hoy => fechasLimite.isEmpty ? null : fechasLimite.first;

  /// Último día que se ofrece como fecha límite (el tope de la urgencia).
  DateTime? get ultimoDiaLimite =>
      fechasLimite.isEmpty ? null : fechasLimite.last;
  final ErrorFechaLimite? errorFechaLimite;

  /// Motivo opcional de la urgencia.
  final MotivoUrgencia? motivoUrgencia;

  /// Disposición de los lotes, opcional; un segundo toque la quita.
  final DisposicionLotes? disposicionLotes;

  /// Cómo se llega al lote, para los operadores que lo evalúan.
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

  /// Con `falloEnvio` cuentaNoAprobada: el servidor dijo `cuenta_en_espera`.
  final bool cuentaEnEspera;

  /// La solicitud publicada; con valor, el flujo terminó.
  final Solicitud? solicitud;

  /// Contactos de referencia de un cliente empresa; vacío si es persona.
  final List<ContactoCliente> contactos;

  /// El contacto elegido para esta solicitud; por defecto, el principal.
  final int? contactoId;

  /// Estado de aprobación conocido al abrir el flujo. Lo decide el servidor;
  /// la app solo bloquea «Publicar solicitud» y explica por qué.
  final EstadoCuentaCliente estadoCuenta;

  /// La publicación está bloqueada porque la cuenta no está aprobada: lo
  /// sabía al abrir el flujo o lo dijo el servidor al publicar (`403`).
  bool get bloqueadaPorCuenta =>
      !estadoCuenta.aprobada || falloEnvio == FalloEnvio.cuentaNoAprobada;

  /// La fecha límite elegida no sirve para la fecha deseada: es anterior.
  bool get _fechaLimiteValida =>
      fechaLimite != null &&
      errorFechaLimite == null &&
      (fecha == null || !fechaLimite!.isBefore(fecha!));

  /// Superficie que sale del lote guardado; una propiedad nueva no la trae y
  /// el cliente la declara.
  Decimal? get hectareasCalculadas => switch (modoLote) {
    ModoLote.guardado => loteGuardado?.hectareas,
    ModoLote.nueva => loteNuevo?.hectareas,
  };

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

  /// El cultivo es obligatorio: un texto vacío no cuenta como elegido.
  bool get tieneCultivo => cultivo?.trim().isNotEmpty ?? false;

  bool get puedeAvanzar => switch (paso) {
    PasoSolicitud.lote => lote != null,
    PasoSolicitud.aplicacion =>
      hectareas != null &&
          tieneCultivo &&
          tipoTerreno != null &&
          producto != null,
    PasoSolicitud.cuando => fecha != null && (!urgente || _fechaLimiteValida),
    PasoSolicitud.precio => precio != null && !enviando && !bloqueadaPorCuenta,
  };

  SolicitarEstado copiarCon({
    CargaSolicitud? carga,
    List<Lote>? lotes,
    Map<TipoProducto, List<String>>? catalogoProductos,
    List<CultivoSugerido>? cultivos,
    List<DateTime>? fechas,
    List<DateTime>? fechasLimite,
    PasoSolicitud? paso,
    bool? avanza,
    ModoLote? modoLote,
    Object? loteGuardado = _sinCambio,
    Object? loteNuevo = _sinCambio,
    Object? tipoTerreno = _sinCambio,
    String? hectareasTexto,
    Object? cultivo = _sinCambio,
    List<String>? productosElegidos,
    TipoProducto? tipoProducto,
    int? aplicaciones,
    Object? fecha = _sinCambio,
    FechaEnCuadros? cuadrosFecha,
    Object? errorFecha = _sinCambio,
    bool? urgente,
    Object? fechaLimite = _sinCambio,
    FechaEnCuadros? cuadrosLimite,
    Object? errorFechaLimite = _sinCambio,
    Object? motivoUrgencia = _sinCambio,
    Object? disposicionLotes = _sinCambio,
    String? accesos,
    String? observaciones,
    String? precioTexto,
    String? justificacion,
    bool? enviando,
    Object? falloEnvio = _sinCambio,
    Object? mensajeRechazo = _sinCambio,
    bool? cuentaEnEspera,
    Solicitud? solicitud,
    List<ContactoCliente>? contactos,
    Object? contactoId = _sinCambio,
    EstadoCuentaCliente? estadoCuenta,
  }) => SolicitarEstado(
    claveIdempotencia: claveIdempotencia,
    carga: carga ?? this.carga,
    lotes: lotes ?? this.lotes,
    catalogoProductos: catalogoProductos ?? this.catalogoProductos,
    cultivos: cultivos ?? this.cultivos,
    fechas: fechas ?? this.fechas,
    fechasLimite: fechasLimite ?? this.fechasLimite,
    paso: paso ?? this.paso,
    avanza: avanza ?? this.avanza,
    modoLote: modoLote ?? this.modoLote,
    loteGuardado: identical(loteGuardado, _sinCambio)
        ? this.loteGuardado
        : loteGuardado as Lote?,
    loteNuevo: identical(loteNuevo, _sinCambio)
        ? this.loteNuevo
        : loteNuevo as Lote?,
    tipoTerreno: identical(tipoTerreno, _sinCambio)
        ? this.tipoTerreno
        : tipoTerreno as TipoTerreno?,
    hectareasTexto: hectareasTexto ?? this.hectareasTexto,
    cultivo: identical(cultivo, _sinCambio) ? this.cultivo : cultivo as String?,
    productosElegidos: productosElegidos ?? this.productosElegidos,
    tipoProducto: tipoProducto ?? this.tipoProducto,
    aplicaciones: aplicaciones ?? this.aplicaciones,
    cuadrosFecha:
        cuadrosFecha ??
        (identical(fecha, _sinCambio)
            ? this.cuadrosFecha
            : _cuadros(fecha as DateTime?)),
    errorFecha: identical(errorFecha, _sinCambio)
        ? this.errorFecha
        : errorFecha as String?,
    urgente: urgente ?? this.urgente,
    cuadrosLimite:
        cuadrosLimite ??
        (identical(fechaLimite, _sinCambio)
            ? this.cuadrosLimite
            : _cuadros(fechaLimite as DateTime?)),
    errorFechaLimite: identical(errorFechaLimite, _sinCambio)
        ? this.errorFechaLimite
        : errorFechaLimite as ErrorFechaLimite?,
    motivoUrgencia: identical(motivoUrgencia, _sinCambio)
        ? this.motivoUrgencia
        : motivoUrgencia as MotivoUrgencia?,
    disposicionLotes: identical(disposicionLotes, _sinCambio)
        ? this.disposicionLotes
        : disposicionLotes as DisposicionLotes?,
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
    cuentaEnEspera: cuentaEnEspera ?? this.cuentaEnEspera,
    solicitud: solicitud ?? this.solicitud,
    contactos: contactos ?? this.contactos,
    contactoId: identical(contactoId, _sinCambio)
        ? this.contactoId
        : contactoId as int?,
    estadoCuenta: estadoCuenta ?? this.estadoCuenta,
  );
}

FechaEnCuadros _cuadros(DateTime? fecha) =>
    fecha == null ? FechaEnCuadros.vacia : FechaEnCuadros.de(fecha);
