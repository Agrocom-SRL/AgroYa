/// Motivos de un reporte del chat (`motivo` del contrato, ADR 0047).
enum MotivoReporte {
  acosoOInsultos('acoso_o_insultos'),
  amenazas('amenazas'),
  contenidoSexualOViolento('contenido_sexual_o_violento'),
  datosDeTerceros('datos_de_terceros'),
  estafaOPagoFuera('estafa_o_pago_fuera'),
  suplantacion('suplantacion'),
  otro('otro');

  const MotivoReporte(this.valor);

  /// Lo que viaja al servidor.
  final String valor;
}

/// Largo máximo del detalle de un reporte (`detalle` del contrato).
const int largoMaximoDetalleReporte = 280;

/// Un bloqueo vigente que hizo la cuenta (`BloqueoDeChat` del contrato).
class Bloqueo {
  const Bloqueo({
    required this.id,
    required this.solicitudId,
    required this.contraparte,
    required this.bloqueadoEn,
    this.desbloqueadoEn,
  });

  final int id;

  /// La solicitud desde la que se bloqueó.
  final int solicitudId;

  /// El nombre de la otra parte.
  final String contraparte;
  final DateTime bloqueadoEn;

  /// Solo en la respuesta de desbloquear.
  final DateTime? desbloqueadoEn;
}

/// Lo que el servidor dice del chat de una solicitud en cuanto a reportar y
/// bloquear (`GET /api/solicitudes/{id}/mensajes`). La app no replica reglas:
/// pinta estos indicadores. Los campos ausentes valen `false` / `null`.
class EstadoModeracionChat {
  const EstadoModeracionChat({
    this.cerradoPorBloqueo = false,
    this.bloqueaste = false,
    this.bloqueoId,
    this.puedeBloquear = false,
    this.puedeReportar = false,
  });

  /// Hay un bloqueo vigente entre las partes (de cualquiera): el chat está
  /// cerrado, sin decir quién lo cerró.
  final bool cerradoPorBloqueo;

  /// El bloqueo lo hizo la cuenta que consulta.
  final bool bloqueaste;

  /// Solo si [bloqueaste]: el bloqueo que se puede deshacer.
  final int? bloqueoId;
  final bool puedeBloquear;

  /// Se puede reportar la conversación.
  final bool puedeReportar;

  /// Lee los campos del cuerpo de la lista de mensajes; todos son opcionales.
  factory EstadoModeracionChat.deJson(Map<String, dynamic> json) {
    final id = json['bloqueo_id'];
    return EstadoModeracionChat(
      cerradoPorBloqueo: json['cerrado_por_bloqueo'] == true,
      bloqueaste: json['bloqueaste'] == true,
      bloqueoId: id is num ? id.toInt() : null,
      puedeBloquear: json['puede_bloquear'] == true,
      puedeReportar: json['puede_reportar'] == true,
    );
  }

  /// Se ofrece «Desbloquear»: el bloqueo es mío y se sabe cuál.
  bool get puedeDesbloquear =>
      cerradoPorBloqueo && bloqueaste && bloqueoId != null;
}

/// Reportar y bloquear en el chat (ADR 0025 y 0047). Todo es en línea: sin red
/// lanza `SinConexion`; un rechazo del servidor llega como `OperacionRechazada`
/// con su `codigo` HTTP y su `motivo` de negocio.
abstract interface class ModeracionRepositorio {
  /// Reporta un mensaje o una foto de la otra parte. [consentimiento] debe ser
  /// `true`. Repetir un reporte que sigue abierto no falla.
  Future<void> reportarMensaje(
    int mensajeId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  });

  /// Reporta la conversación de la solicitud.
  Future<void> reportarConversacion(
    int solicitudId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  });

  /// Bloquea a la otra parte del servicio.
  Future<Bloqueo> bloquear(int solicitudId);

  /// Los bloqueos vigentes que hizo la cuenta, del más reciente al más viejo.
  Future<List<Bloqueo>> bloqueos();

  /// Deshace un bloqueo propio.
  Future<Bloqueo> desbloquear(int bloqueoId);
}
