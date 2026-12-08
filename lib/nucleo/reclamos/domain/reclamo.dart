import 'package:decimal/decimal.dart';

/// De qué lado del trabajo está quien reclama. Cada app trae el suyo:
/// `cliente` abre reclamos como cliente y `operador` como proveedor.
enum LadoReclamo {
  cliente('cliente'),
  proveedor('proveedor');

  const LadoReclamo(this.valor);

  /// Lo que viaja en el contrato de API (`abierta_por`).
  final String valor;

  static LadoReclamo? desde(Object? valor) {
    for (final l in values) {
      if (l.valor == valor) return l;
    }
    return null;
  }
}

/// Por qué se reclama (`motivo` del contrato). El contrato fija qué motivos
/// puede elegir cada lado; el servidor rechaza con `422` el que no
/// corresponde.
enum MotivoReclamo {
  coberturaIncompleta('cobertura_incompleta', LadoReclamo.cliente),
  malaAplicacion('mala_aplicacion', LadoReclamo.cliente),
  danoACultivosOTerceros('dano_a_cultivos_o_terceros', LadoReclamo.cliente),
  productoDistinto('producto_distinto', LadoReclamo.cliente),
  equipoAusente('equipo_ausente', LadoReclamo.cliente),
  evidenciaFaltante('evidencia_faltante', LadoReclamo.cliente),
  cobroIndebido('cobro_indebido', LadoReclamo.cliente),
  tratoInadecuado('trato_inadecuado', LadoReclamo.cliente),
  cobroPendiente('cobro_pendiente', LadoReclamo.proveedor),
  accesoNegado('acceso_negado', LadoReclamo.proveedor),
  calificacionAbusiva('calificacion_abusiva', LadoReclamo.proveedor);

  const MotivoReclamo(this.valor, this.lado);

  final String valor;

  /// Quién puede elegirlo.
  final LadoReclamo lado;

  static MotivoReclamo? desde(Object? valor) {
    for (final m in values) {
      if (m.valor == valor) return m;
    }
    return null;
  }

  /// Los motivos que ofrece cada lado, en el orden del contrato.
  static List<MotivoReclamo> de(LadoReclamo lado) => [
    for (final m in values)
      if (m.lado == lado) m,
  ];
}

/// Estado del reclamo (`estado`). Lo decide el servidor.
enum EstadoReclamo {
  abierta('abierta'),
  enRevision('en_revision'),
  resuelta('resuelta'),
  retirada('retirada');

  const EstadoReclamo(this.valor);

  final String valor;

  static EstadoReclamo desde(Object? valor) => values.firstWhere(
    (e) => e.valor == valor,
    orElse: () => EstadoReclamo.abierta,
  );

  /// Admite mensajes y se puede retirar.
  bool get vivo => this == abierta || this == enRevision;
}

/// Quién escribió un mensaje del reclamo (`autor_rol`).
enum AutorReclamo {
  cliente,
  proveedor,
  soporte;

  static AutorReclamo desde(Object? valor) => values.firstWhere(
    (a) => a.name == valor,
    orElse: () => AutorReclamo.soporte,
  );
}

/// Qué tipo de mensaje es (`tipo`): una respuesta, un pedido de información
/// de soporte o una apelación.
enum TipoMensajeReclamo {
  mensaje,
  informacion,
  apelacion;

  static TipoMensajeReclamo desde(Object? valor) => values.firstWhere(
    (t) => t.name == valor,
    orElse: () => TipoMensajeReclamo.mensaje,
  );
}

/// Lo que decidió el administrador (`resultado`).
enum ResultadoReclamo {
  aFavorCliente('a_favor_cliente'),
  aFavorProveedor('a_favor_proveedor'),
  parcial('parcial'),
  sinLugar('sin_lugar');

  const ResultadoReclamo(this.valor);

  final String valor;

  static ResultadoReclamo? desde(Object? valor) {
    for (final r in values) {
      if (r.valor == valor) return r;
    }
    return null;
  }
}

class MensajeReclamo {
  const MensajeReclamo({
    required this.id,
    required this.autor,
    required this.tipo,
    required this.texto,
    required this.creadoEn,
  });

  final int id;
  final AutorReclamo autor;
  final TipoMensajeReclamo tipo;
  final String texto;
  final DateTime creadoEn;
}

/// La decisión del administrador sobre el reclamo. La última rige.
class ResolucionReclamo {
  const ResolucionReclamo({
    required this.ronda,
    required this.resultado,
    required this.montoReembolso,
    required this.motivo,
    required this.derivadaASeguro,
    required this.resueltaEn,
  });

  final int ronda;
  final ResultadoReclamo? resultado;
  final Decimal montoReembolso;
  final String motivo;
  final bool derivadaASeguro;
  final DateTime resueltaEn;
}

/// El reclamo de un trabajo terminado (`Reclamo` del contrato): uno por
/// solicitud. No es un ticket de soporte (`lib/nucleo/soporte`): es un
/// desacuerdo entre las dos partes del trabajo que revisa un administrador.
class Reclamo {
  const Reclamo({
    required this.id,
    required this.solicitudId,
    required this.abiertaPor,
    required this.motivo,
    required this.detalle,
    required this.montoEnReclamo,
    required this.estado,
    required this.ronda,
    required this.creadaEn,
    this.respondeAntesDe,
    this.apelableHasta,
    this.mensajes = const [],
    this.resoluciones = const [],
  });

  final int id;
  final int solicitudId;
  final LadoReclamo abiertaPor;

  /// Nulo si el servidor manda un motivo que esta versión no conoce.
  final MotivoReclamo? motivo;
  final String detalle;

  /// Decimal exacto: nunca `double`.
  final Decimal montoEnReclamo;
  final EstadoReclamo estado;

  /// 1 es el reclamo original; 2, la apelación.
  final int ronda;
  final DateTime creadaEn;

  /// Hasta cuándo responde la contraparte, según el servidor.
  final DateTime? respondeAntesDe;
  final DateTime? apelableHasta;
  final List<MensajeReclamo> mensajes;
  final List<ResolucionReclamo> resoluciones;

  /// La resolución vigente (la última).
  ResolucionReclamo? get resolucion =>
      resoluciones.isEmpty ? null : resoluciones.last;

  /// [lado] abrió este reclamo.
  bool loAbrio(LadoReclamo lado) => abiertaPor == lado;
}

/// Reclamos de un trabajo, en línea (ADR 0016 y 0025): sin red lanzan
/// `SinConexion` y no se encola nada.
abstract interface class ReclamosRepositorio {
  /// `GET /api/solicitudes/{id}/reclamo`: el reclamo del trabajo, o `null`
  /// si todavía no tiene.
  Future<Reclamo?> delTrabajo(int solicitudId);

  /// `POST /api/solicitudes/{id}/reclamos`. El plazo y el motivo los valida
  /// el servidor: un `422` llega como `OperacionRechazada` con su mensaje y
  /// un `409`, si el trabajo ya tiene reclamo.
  Future<Reclamo> abrir(
    int solicitudId, {
    required MotivoReclamo motivo,
    required String detalle,
  });

  /// `POST /api/reclamos/{id}/mensajes`: devuelve el reclamo con la
  /// conversación.
  Future<Reclamo> escribir(int reclamoId, String texto);

  /// `POST /api/reclamos/{id}/retirar`. Quien lo abrió lo retira mientras
  /// está vivo.
  Future<Reclamo> retirar(int reclamoId);
}
