import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/trabajo/domain/etapa_trabajo.dart';

/// Centinela de [Solicitud.copiarCon]: distingue «no tocar» de «dejar en
/// `null`».
const _sinCambio = Object();

/// Estado de una solicitud tal como lo ve el cliente (ADR 0016). El servidor
/// decide cada transición; la app solo lo muestra.
enum EstadoSolicitud {
  borrador('Borrador', 'Todavía no está publicada.'),
  abierta('Buscando operador', 'Los operadores ya pueden ver tu solicitud.'),
  conOfertas('Buscando operador', 'Ya tienes ofertas para comparar.'),
  adjudicada(EtapaTrabajo.enMarcha, _apoyoEnMarcha),
  enEjecucion(EtapaTrabajo.enMarcha, _apoyoEnMarcha),
  finalizada(
    EtapaTrabajo.terminado,
    'El operador marcó el trabajo como terminado. Paga lo acordado fuera de '
    'la app.',
  ),
  calificada('Calificada', 'Gracias por calificar el servicio.'),
  enReclamo('En reclamo', 'Soporte está revisando el caso.'),
  expirada('Expirada', 'Nadie la tomó a tiempo. Puedes volver a abrirla.'),
  cancelada('Cancelada', 'La solicitud se canceló.');

  const EstadoSolicitud(this.etiqueta, this.apoyo);
  final String etiqueta;
  final String apoyo;

  static const _apoyoEnMarcha =
      'Acuerda con tu operador cómo trabajar el lote.';

  /// Hay un trabajo acordado sin terminar: se puede rescindir.
  bool get enMarcha => this == adjudicada || this == enEjecucion;

  /// Se negocia: el cliente puede cambiar el precio o cancelar.
  bool get negociando => this == abierta || this == conOfertas;

  /// Sigue viva: no terminó ni se cerró.
  bool get activa => switch (this) {
    borrador ||
    abierta ||
    conOfertas ||
    adjudicada ||
    enEjecucion ||
    finalizada ||
    enReclamo => true,
    calificada || expirada || cancelada => false,
  };

  /// Ya hay operador elegido: aparecen el chat y el seguimiento.
  bool get conOperador => switch (this) {
    adjudicada || enEjecucion || finalizada || calificada || enReclamo => true,
    _ => false,
  };

  /// El servicio terminó y se muestra el precio final.
  bool get terminada =>
      this == finalizada || this == calificada || this == enReclamo;

  static EstadoSolicitud desdeApi(String? valor) => switch (valor) {
    'borrador' => borrador,
    'abierta' => abierta,
    'con_ofertas' => conOfertas,
    'adjudicada' => adjudicada,
    'en_ejecucion' => enEjecucion,
    'finalizada' => finalizada,
    'calificada' => calificada,
    'en_reclamo' => enReclamo,
    'expirada' => expirada,
    'cancelada' => cancelada,
    _ => abierta,
  };
}

/// Quién rescindió el contrato (`rescindida_por`).
enum RescindidaPor {
  cliente('Tú'),
  proveedor('El operador');

  const RescindidaPor(this.etiqueta);
  final String etiqueta;

  static RescindidaPor? desdeApi(String? valor) => switch (valor) {
    'cliente' => cliente,
    'proveedor' => proveedor,
    _ => null,
  };
}

/// Un cambio de estado de la solicitud, del historial del servidor.
class CambioEstado {
  const CambioEstado({required this.estado, required this.momento});

  final EstadoSolicitud estado;
  final DateTime momento;
}

/// Solicitud de fumigación del cliente: su propiedad, lo que quiere aplicar y
/// el precio por hectárea que propone. Importes y hectáreas son [Decimal]
/// (ADR 0002).
/// Si el cliente todavía puede calificar el trabajo, como lo dice el servidor
/// (`calificacion` de `GET /api/solicitudes`). La app no cuenta el plazo ni lo
/// deduce del estado: sin el bloque (servidor viejo) no se ofrece calificar.
class CalificacionDeSolicitud {
  const CalificacionDeSolicitud({
    this.puedeCalificar = false,
    this.venceEn,
    this.yaCalifico = false,
  });

  /// Sin el bloque del servidor: no se ofrece calificar.
  static const ninguna = CalificacionDeSolicitud();

  final bool puedeCalificar;
  final DateTime? venceEn;
  final bool yaCalifico;
}

/// Lo que el servidor deja hacer al cliente con una solicitud ahora mismo
/// (`acciones`). La app no lo deduce del estado: sin el bloque (servidor
/// viejo) no se ofrece nada.
class AccionesSolicitud {
  const AccionesSolicitud({
    this.puedeRepublicar = false,
    this.puedeEditar = false,
    this.camposEditables = const {},
  });

  /// Sin el bloque del servidor: no se ofrece ninguna acción.
  static const ninguna = AccionesSolicitud();

  /// Se puede volver a publicar (`POST /api/solicitudes/{id}/republicar`).
  final bool puedeRepublicar;

  /// Se puede editar (`PATCH /api/solicitudes/{id}`, ADR 0065).
  final bool puedeEditar;

  /// Los campos del contrato que el servidor deja enviar al editar. La app
  /// solo habilita lo que esta lista diga.
  final Set<String> camposEditables;

  /// El servidor deja editar [campo] (nombre del contrato).
  bool edita(String campo) => puedeEditar && camposEditables.contains(campo);
}

class Solicitud {
  const Solicitud({
    required this.id,
    required this.lote,
    required this.hectareas,
    required this.cultivo,
    required this.producto,
    required this.ventanaDesde,
    required this.ventanaHasta,
    required this.precioHaPropuesto,
    required this.estado,
    this.tipoAplicacion = 'otro',
    this.observaciones,
    this.detalleHectareas,
    this.contactosDelOperador = const [],
    this.accesos,
    this.precioHaAcordado,
    this.montoEstimado,
    this.montoFinal,
    this.proveedorId,
    this.ofertaAdjudicadaId,
    this.venceEn,
    this.publicadaEn,
    this.motivoCancelacion,
    this.historial = const [],
    this.puntajeDelCliente,
    this.nombreProveedor,
    this.fotoProveedorUrl,
    this.ofertasVigentes,
    this.telefonoProveedor,
    this.dronProveedor,
    this.rescindidaPor,
    this.motivoRescision,
    this.rescindidaEn,
    this.calificacion = CalificacionDeSolicitud.ninguna,
    this.acciones = AccionesSolicitud.ninguna,
    this.republicadaDeId,
    this.republicadaEnId,
    this.tipoInsumo,
    this.productos = const [],
    this.numeroAplicaciones,
    this.aportaProducto = 'cliente',
    this.urgente = false,
    this.fechaLimite,
    this.motivoUrgencia,
    this.limpieza,
    this.disposicionLotes,
  });

  final String id;
  final Lote lote;

  /// Superficie a fumigar (puede ser menor a la del lote).
  final Decimal hectareas;
  final String cultivo;
  final String producto;
  final String tipoAplicacion;
  final DateTime ventanaDesde;
  final DateTime ventanaHasta;
  final String? observaciones;

  /// Lo que el cliente contó de sus hectáreas (lotes, caminos).
  final String? detalleHectareas;

  /// Los otros números del operador; el servidor los entrega solo después de
  /// adjudicar.
  final List<PersonaContacto> contactosDelOperador;

  /// Cómo se llega al lote (referencias de acceso del terreno).
  final String? accesos;

  /// Lo que propone el cliente, por hectárea.
  final Decimal precioHaPropuesto;

  /// Lo que quedó acordado al adjudicar; nulo mientras se negocia.
  final Decimal? precioHaAcordado;
  final Decimal? montoEstimado;

  /// Lo acordado, congelado por el servidor al finalizar.
  final Decimal? montoFinal;
  final EstadoSolicitud estado;
  final String? proveedorId;
  final String? ofertaAdjudicadaId;
  final DateTime? venceEn;
  final DateTime? publicadaEn;
  final String? motivoCancelacion;
  final List<CambioEstado> historial;

  /// Estrellas que el cliente dio al proveedor, si ya calificó.
  final int? puntajeDelCliente;

  /// Nombre del operador o proveedor adjudicado, cuando se conoce.
  final String? nombreProveedor;

  /// Foto de perfil del operador adjudicado. Solo existe después de adjudicar
  /// (antes el cliente no ve la foto del operador); hoy la llena solo el modo
  /// demo (`docs/gestion/brechas-api.md`).
  final String? fotoProveedorUrl;

  /// Cuántas ofertas vigentes tiene; solo lo informa la lista de ofertas.
  final int? ofertasVigentes;

  /// Celular del operador adjudicado; el servidor lo entrega solo después de
  /// adjudicar.
  final String? telefonoProveedor;

  /// Dron del operador adjudicado («Marca Modelo»), si el servidor lo informa.
  final String? dronProveedor;

  /// Quién rescindió el contrato; nulo si no se rescindió.
  final RescindidaPor? rescindidaPor;
  final String? motivoRescision;
  final DateTime? rescindidaEn;

  /// La solicitud se canceló porque una de las partes rescindió el contrato
  /// ya adjudicado.
  bool get rescindida =>
      estado == EstadoSolicitud.cancelada && rescindidaPor != null;

  /// El estado de la calificación según el servidor.
  final CalificacionDeSolicitud calificacion;

  /// Lo que el servidor deja hacer ahora (volver a publicar...).
  final AccionesSolicitud acciones;

  /// Si es la copia de una cancelada, el id de la cancelada.
  final String? republicadaDeId;

  /// Si ya se volvió a publicar, el id de la solicitud nueva.
  final String? republicadaEnId;

  /// Lo que el cliente declaró al publicar, con los códigos del contrato
  /// (`tipo_insumo`, `productos`, `numero_aplicaciones`, `aporta_producto`,
  /// `urgente`, `fecha_limite`, `motivo_urgencia`, `limpieza`). El formulario
  /// de edición los precarga.
  final String? tipoInsumo;
  final List<String> productos;
  final int? numeroAplicaciones;
  final String aportaProducto;
  final bool urgente;
  final DateTime? fechaLimite;
  final String? motivoUrgencia;
  final String? limpieza;

  /// Cómo están dispuestos los lotes a fumigar (`disposicion_lotes`:
  /// `continuos`, `separados` o `distantes`); nula si el cliente no la dio.
  final String? disposicionLotes;

  /// Lo acordado: hectáreas solicitadas por el precio acordado. Nulo mientras
  /// no hay precio acordado.
  Decimal? get montoAcordado =>
      precioHaAcordado == null ? null : hectareas * precioHaAcordado!;

  /// Precio por hectárea que rige hoy: el acordado, o el propuesto.
  Decimal get precioHaVigente => precioHaAcordado ?? precioHaPropuesto;

  /// Total estimado con el precio que rige.
  Decimal get totalEstimado => montoEstimado ?? hectareas * precioHaVigente;

  DateTime? momentoDe(EstadoSolicitud e) {
    for (final c in historial.reversed) {
      if (c.estado == e) return c.momento;
    }
    return null;
  }

  Solicitud copiarCon({
    EstadoSolicitud? estado,
    Decimal? precioHaPropuesto,
    Decimal? hectareas,
    String? cultivo,
    String? producto,
    DateTime? ventanaDesde,
    DateTime? ventanaHasta,
    String? observaciones,
    String? detalleHectareas,
    int? puntajeDelCliente,
    String? nombreProveedor,
    String? fotoProveedorUrl,
    int? ofertasVigentes,
    Decimal? montoFinal,
    RescindidaPor? rescindidaPor,
    String? motivoRescision,
    DateTime? rescindidaEn,
    CalificacionDeSolicitud? calificacion,
    AccionesSolicitud? acciones,
    String? republicadaEnId,
    Lote? lote,
    String? tipoAplicacion,
    String? tipoInsumo,
    List<String>? productos,
    int? numeroAplicaciones,
    String? aportaProducto,
    bool? urgente,
    DateTime? fechaLimite,
    String? motivoUrgencia,
    String? limpieza,
    Object? disposicionLotes = _sinCambio,
  }) => Solicitud(
    id: id,
    lote: lote ?? this.lote,
    hectareas: hectareas ?? this.hectareas,
    cultivo: cultivo ?? this.cultivo,
    producto: producto ?? this.producto,
    tipoAplicacion: tipoAplicacion ?? this.tipoAplicacion,
    ventanaDesde: ventanaDesde ?? this.ventanaDesde,
    ventanaHasta: ventanaHasta ?? this.ventanaHasta,
    observaciones: observaciones ?? this.observaciones,
    detalleHectareas: detalleHectareas ?? this.detalleHectareas,
    contactosDelOperador: contactosDelOperador,
    accesos: accesos,
    precioHaPropuesto: precioHaPropuesto ?? this.precioHaPropuesto,
    precioHaAcordado: precioHaAcordado,
    montoEstimado: montoEstimado,
    montoFinal: montoFinal ?? this.montoFinal,
    estado: estado ?? this.estado,
    proveedorId: proveedorId,
    ofertaAdjudicadaId: ofertaAdjudicadaId,
    venceEn: venceEn,
    publicadaEn: publicadaEn,
    motivoCancelacion: motivoCancelacion,
    historial: historial,
    puntajeDelCliente: puntajeDelCliente ?? this.puntajeDelCliente,
    nombreProveedor: nombreProveedor ?? this.nombreProveedor,
    fotoProveedorUrl: fotoProveedorUrl ?? this.fotoProveedorUrl,
    ofertasVigentes: ofertasVigentes ?? this.ofertasVigentes,
    telefonoProveedor: telefonoProveedor,
    dronProveedor: dronProveedor,
    rescindidaPor: rescindidaPor ?? this.rescindidaPor,
    motivoRescision: motivoRescision ?? this.motivoRescision,
    rescindidaEn: rescindidaEn ?? this.rescindidaEn,
    calificacion: calificacion ?? this.calificacion,
    acciones: acciones ?? this.acciones,
    republicadaDeId: republicadaDeId,
    republicadaEnId: republicadaEnId ?? this.republicadaEnId,
    tipoInsumo: tipoInsumo ?? this.tipoInsumo,
    productos: productos ?? this.productos,
    numeroAplicaciones: numeroAplicaciones ?? this.numeroAplicaciones,
    aportaProducto: aportaProducto ?? this.aportaProducto,
    urgente: urgente ?? this.urgente,
    fechaLimite: fechaLimite ?? this.fechaLimite,
    motivoUrgencia: motivoUrgencia ?? this.motivoUrgencia,
    limpieza: limpieza ?? this.limpieza,
    disposicionLotes: identical(disposicionLotes, _sinCambio)
        ? this.disposicionLotes
        : disposicionLotes as String?,
  );
}

enum EstadoHito { hecho, actual, pendiente }

/// Un punto de la línea de tiempo de la solicitud.
class HitoSolicitud {
  const HitoSolicitud({
    required this.clave,
    required this.estado,
    required this.titulo,
    required this.detalle,
    this.momento,
  });

  final String clave;
  final EstadoHito estado;
  final String titulo;
  final String detalle;
  final DateTime? momento;
}

/// Arma la línea de tiempo de una solicitud: publicada, ofertas, trabajo en
/// marcha, trabajo terminado y calificación (ADR 0061). Una solicitud cancelada o
/// expirada se detiene donde quedó: nada queda «en curso».
List<HitoSolicitud> lineaDeTiempo(Solicitud s) {
  // Índice del punto en curso y cuántos puntos ya pasaron.
  final (int actual, int hechos) = switch (s.estado) {
    EstadoSolicitud.borrador => (0, 0),
    EstadoSolicitud.abierta || EstadoSolicitud.conOfertas => (1, 1),
    EstadoSolicitud.adjudicada || EstadoSolicitud.enEjecucion => (2, 2),
    EstadoSolicitud.finalizada || EstadoSolicitud.enReclamo => (3, 3),
    EstadoSolicitud.calificada => (-1, 5),
    EstadoSolicitud.cancelada || EstadoSolicitud.expirada => (
      -1,
      s.rescindida ||
              s.historial.any((c) => c.estado == EstadoSolicitud.adjudicada)
          ? 3
          : 1,
    ),
  };
  EstadoHito de(int i) => i == actual
      ? EstadoHito.actual
      : i < hechos
      ? EstadoHito.hecho
      : EstadoHito.pendiente;

  final proveedor = s.nombreProveedor ?? 'El operador';
  return [
    HitoSolicitud(
      clave: 'publicada',
      estado: de(0),
      titulo: 'Solicitud publicada',
      detalle: 'Los operadores ven tu precio por hectárea.',
      momento: s.publicadaEn ?? s.momentoDe(EstadoSolicitud.abierta),
    ),
    HitoSolicitud(
      clave: 'ofertas',
      estado: de(1),
      titulo: 'Ofertas de operadores',
      detalle:
          'Aceptan tu precio o proponen el suyo. Compara y elige a quien '
          'prefieras.',
      momento: s.momentoDe(EstadoSolicitud.conOfertas),
    ),
    HitoSolicitud(
      clave: 'en-marcha',
      estado: de(2),
      titulo: EtapaTrabajo.enMarcha,
      detalle:
          '$proveedor ya tiene tu contacto. Acuerda en persona cómo '
          'trabajar el lote.',
      momento:
          s.momentoDe(EstadoSolicitud.adjudicada) ??
          s.momentoDe(EstadoSolicitud.enEjecucion),
    ),
    HitoSolicitud(
      clave: 'finalizada',
      estado: de(3),
      titulo: EtapaTrabajo.terminado,
      detalle: s.estado.terminada
          ? 'El operador terminó. Paga lo acordado fuera de la app.'
          : 'Lo marca el operador cuando termina.',
      momento: s.momentoDe(EstadoSolicitud.finalizada),
    ),
    HitoSolicitud(
      clave: 'calificada',
      estado: de(4),
      titulo: 'Calificación',
      detalle: 'Cuenta cómo te fue con el operador.',
      momento: s.momentoDe(EstadoSolicitud.calificada),
    ),
  ];
}
