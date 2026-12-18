import 'dart:typed_data';

/// De qué trata un ticket (`categoria` del contrato). No es el reclamo de un
/// servicio entre cliente y operador: ese vive en el servicio. [reclamo] ya no
/// se puede elegir al escribir (ver [seleccionables]), pero los tickets viejos
/// que el servidor devuelve con esa categoría se siguen mostrando.
enum CategoriaTicket {
  reclamo('reclamo'),
  queja('queja'),
  sugerencia('sugerencia'),
  consulta('consulta'),
  problemaTecnico('problema_tecnico');

  const CategoriaTicket(this.valor);

  /// Lo que viaja en el cuerpo de la API.
  final String valor;

  /// Las categorías que la persona puede elegir al escribir a soporte.
  static List<CategoriaTicket> get seleccionables => [
    for (final c in values)
      if (c != reclamo) c,
  ];

  static CategoriaTicket desde(Object? valor) => values.firstWhere(
    (c) => c.valor == valor,
    orElse: () => CategoriaTicket.consulta,
  );
}

/// Estado de un ticket (`estado` del contrato). Lo decide el servidor.
enum EstadoTicket {
  abierto('abierto'),
  enAtencion('en_atencion'),
  respondido('respondido'),
  cerrado('cerrado');

  const EstadoTicket(this.valor);

  final String valor;

  static EstadoTicket desde(Object? valor) => values.firstWhere(
    (e) => e.valor == valor,
    orElse: () => EstadoTicket.abierto,
  );
}

/// Quién escribió un mensaje del hilo: soporte o la propia persona (como
/// cliente o como proveedor).
enum AutorTicket {
  cliente,
  proveedor,
  soporte;

  static AutorTicket desde(Object? valor) => values.firstWhere(
    (a) => a.name == valor,
    orElse: () => AutorTicket.soporte,
  );

  bool get esSoporte => this == AutorTicket.soporte;
}

/// Una captura adjunta. Las rutas son relativas a la API y se piden con el
/// token de la cuenta (`SoporteRepositorio.captura`); nunca son públicas.
class CapturaTicket {
  const CapturaTicket({
    required this.id,
    required this.mime,
    required this.peso,
    required this.urlMiniatura,
    required this.urlMedia,
  });

  final int id;
  final String mime;

  /// Bytes.
  final int peso;
  final String urlMiniatura;
  final String urlMedia;
}

class MensajeTicket {
  const MensajeTicket({
    required this.id,
    required this.autor,
    required this.texto,
    required this.creadoEn,
    this.capturas = const [],
  });

  final int id;
  final AutorTicket autor;
  final String texto;
  final DateTime creadoEn;
  final List<CapturaTicket> capturas;
}

/// Un ticket de soporte. [mensajes] y [capturas] solo vienen completos en el
/// detalle; la lista trae el resumen.
class TicketSoporte {
  const TicketSoporte({
    required this.id,
    required this.categoria,
    required this.asunto,
    required this.detalle,
    required this.estado,
    required this.creadoEn,
    required this.actualizadoEn,
    this.app,
    this.versionApp,
    this.solicitudId,
    this.cerradoEn,
    this.cerradoPor,
    this.reabribleHasta,
    this.capturas = const [],
    this.mensajes = const [],
  });

  final int id;
  final CategoriaTicket categoria;
  final String asunto;
  final String detalle;
  final EstadoTicket estado;
  final DateTime creadoEn;

  /// Última actividad del hilo.
  final DateTime actualizadoEn;
  final String? app;
  final String? versionApp;
  final int? solicitudId;
  final DateTime? cerradoEn;

  /// `cliente`, `proveedor`, `soporte` o `sistema`.
  final String? cerradoPor;

  /// Hasta cuándo la persona puede reabrirlo; nulo si no está cerrado.
  final DateTime? reabribleHasta;
  final List<CapturaTicket> capturas;
  final List<MensajeTicket> mensajes;

  bool get cerrado => estado == EstadoTicket.cerrado;

  /// Si el plazo para reabrir sigue corriendo en [ahora]. La decisión final
  /// es del servidor: si ya venció, responde `422` y la pantalla lo dice.
  bool puedeReabrir(DateTime ahora) =>
      cerrado && reabribleHasta != null && ahora.isBefore(reabribleHasta!);
}

/// Lo que la persona escribe para abrir un ticket.
class NuevoTicket {
  const NuevoTicket({
    required this.categoria,
    required this.asunto,
    required this.detalle,
    required this.app,
    this.versionApp,
    this.solicitudId,
    this.capturas = const [],
  });

  final CategoriaTicket categoria;
  final String asunto;
  final String detalle;

  /// `cliente` u `operador`, según el flavor instalado.
  final String app;
  final String? versionApp;
  final int? solicitudId;

  /// Capturas ya comprimidas.
  final List<Uint8List> capturas;
}

/// Cuántas capturas y de qué peso admite el servidor
/// (`GET /api/medios/limites`, `soporte_ticket`). La app no fija los números:
/// estos valores son solo los de reserva si no se pudieron leer.
class LimitesCapturas {
  const LimitesCapturas({this.maximo = 5, this.pesoMaximoKb = 300});

  final int maximo;
  final int pesoMaximoKb;
}

/// Una página de la lista (`page`); [paginas] y [total] los dice el servidor.
class PaginaTickets {
  const PaginaTickets({
    required this.tickets,
    required this.pagina,
    required this.paginas,
    required this.total,
  });

  final List<TicketSoporte> tickets;
  final int pagina;
  final int paginas;
  final int total;

  bool get hayMas => pagina < paginas;
}

/// Tickets de soporte (ADR 0057). Todo es en línea y sin outbox: sin red,
/// las operaciones lanzan `SinConexion`; un rechazo del servidor (`404`,
/// `409`, `422`, `429`) llega como `OperacionRechazada` con su mensaje.
abstract interface class SoporteRepositorio {
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1});

  Future<TicketSoporte> ver(int id);

  Future<TicketSoporte> abrir(NuevoTicket nuevo);

  /// Responde en un ticket que no está cerrado; devuelve el ticket con su hilo.
  Future<TicketSoporte> responder(
    int id, {
    required String texto,
    List<Uint8List> capturas = const [],
  });

  Future<TicketSoporte> cerrar(int id);

  Future<TicketSoporte> reabrir(int id);

  Future<LimitesCapturas> limites();

  /// Bytes de una captura (`url_miniatura` o `url_media`), con la sesión.
  Future<Uint8List> captura(String ruta);
}
