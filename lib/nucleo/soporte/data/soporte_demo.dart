import 'dart:convert';
import 'dart:typed_data';

import '../../marketplace/dominio/falla.dart';
import '../domain/soporte.dart';

/// Soporte del modo demo (ADR 0010) y de las pruebas: tickets en memoria,
/// sin red. [reloj] fija «ahora» y [latencia] simula la espera de la red.
class SoporteDemo implements SoporteRepositorio {
  SoporteDemo({
    this.latencia = Duration.zero,
    DateTime Function()? reloj,
    List<TicketSoporte>? tickets,
    this.porPagina = 10,
    this.app = 'cliente',
  }) : _reloj = reloj ?? DateTime.now {
    _tickets = [...(tickets ?? _iniciales(_reloj()))];
    _siguienteId = _tickets.fold<int>(0, (m, t) => t.id > m ? t.id : m) + 1;
  }

  final Duration latencia;
  final int porPagina;
  final String app;
  final DateTime Function() _reloj;
  late List<TicketSoporte> _tickets;
  late int _siguienteId;

  /// Un PNG de 1×1: la «captura» de la demo.
  static final Uint8List pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  );

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
  }

  static List<TicketSoporte> _iniciales(DateTime ahora) => [
    TicketSoporte(
      id: 3,
      categoria: CategoriaTicket.problemaTecnico,
      asunto: 'No me carga el mapa',
      detalle: 'Desde ayer el mapa se queda en blanco al abrir la pantalla.',
      estado: EstadoTicket.respondido,
      app: 'cliente',
      versionApp: '2.0.1',
      creadoEn: ahora.subtract(const Duration(days: 2)),
      actualizadoEn: ahora.subtract(const Duration(hours: 3)),
      mensajes: [
        MensajeTicket(
          id: 1,
          autor: AutorTicket.soporte,
          texto:
              'Hola. ¿Puedes actualizar la app y decirnos si el mapa sigue '
              'en blanco?',
          creadoEn: ahora.subtract(const Duration(hours: 3)),
        ),
      ],
    ),
    TicketSoporte(
      id: 2,
      categoria: CategoriaTicket.sugerencia,
      asunto: 'Filtrar por cultivo',
      detalle: 'Me gustaría ver mis solicitudes por cultivo.',
      estado: EstadoTicket.abierto,
      app: 'cliente',
      versionApp: '2.0.1',
      creadoEn: ahora.subtract(const Duration(days: 1)),
      actualizadoEn: ahora.subtract(const Duration(days: 1)),
    ),
    TicketSoporte(
      id: 1,
      categoria: CategoriaTicket.consulta,
      asunto: 'Cómo cambio mi teléfono',
      detalle: 'No encuentro dónde cambiar el número de mi cuenta.',
      estado: EstadoTicket.cerrado,
      app: 'cliente',
      versionApp: '2.0.0',
      creadoEn: ahora.subtract(const Duration(days: 9)),
      actualizadoEn: ahora.subtract(const Duration(days: 8)),
      cerradoEn: ahora.subtract(const Duration(days: 8)),
      cerradoPor: 'cliente',
      reabribleHasta: ahora.add(const Duration(days: 6)),
    ),
  ];

  TicketSoporte _buscar(int id) => _tickets.firstWhere(
    (t) => t.id == id,
    orElse: () => throw const OperacionRechazada(
      'No encontramos lo que buscas. Puede haber cambiado.',
      codigo: 404,
    ),
  );

  void _poner(TicketSoporte nuevo) {
    _tickets = [for (final t in _tickets) t.id == nuevo.id ? nuevo : t];
  }

  TicketSoporte _resumen(TicketSoporte t) => TicketSoporte(
    id: t.id,
    categoria: t.categoria,
    asunto: t.asunto,
    detalle: t.detalle,
    estado: t.estado,
    creadoEn: t.creadoEn,
    actualizadoEn: t.actualizadoEn,
    app: t.app,
    versionApp: t.versionApp,
    solicitudId: t.solicitudId,
    cerradoEn: t.cerradoEn,
    cerradoPor: t.cerradoPor,
    reabribleHasta: t.reabribleHasta,
  );

  TicketSoporte _copiar(
    TicketSoporte t, {
    EstadoTicket? estado,
    DateTime? cerradoEn,
    String? cerradoPor,
    DateTime? reabribleHasta,
    List<MensajeTicket>? mensajes,
    bool sinCierre = false,
  }) => TicketSoporte(
    id: t.id,
    categoria: t.categoria,
    asunto: t.asunto,
    detalle: t.detalle,
    estado: estado ?? t.estado,
    creadoEn: t.creadoEn,
    actualizadoEn: _reloj(),
    app: t.app,
    versionApp: t.versionApp,
    solicitudId: t.solicitudId,
    cerradoEn: sinCierre ? null : cerradoEn ?? t.cerradoEn,
    cerradoPor: sinCierre ? null : cerradoPor ?? t.cerradoPor,
    reabribleHasta: sinCierre ? null : reabribleHasta ?? t.reabribleHasta,
    capturas: t.capturas,
    mensajes: mensajes ?? t.mensajes,
  );

  int get _sinCerrar => _tickets.where((t) => !t.cerrado).length;

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async {
    await _esperar();
    final todos = [
      for (final t in _tickets)
        if (estado == null || t.estado == estado) t,
    ]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    final paginas = todos.isEmpty ? 1 : (todos.length / porPagina).ceil();
    final desde = (pagina - 1) * porPagina;
    return PaginaTickets(
      tickets: [for (final t in todos.skip(desde).take(porPagina)) _resumen(t)],
      pagina: pagina,
      paginas: paginas,
      total: todos.length,
    );
  }

  @override
  Future<TicketSoporte> ver(int id) async {
    await _esperar();
    return _buscar(id);
  }

  @override
  Future<TicketSoporte> abrir(NuevoTicket nuevo) async {
    await _esperar();
    if (_sinCerrar >= 5) {
      throw const OperacionRechazada(
        'Ya tienes 5 tickets sin cerrar. Cierra alguno para abrir otro.',
        codigo: 429,
      );
    }
    final ahora = _reloj();
    final id = _siguienteId++;
    final ticket = TicketSoporte(
      id: id,
      categoria: nuevo.categoria,
      asunto: nuevo.asunto.trim(),
      detalle: nuevo.detalle.trim(),
      estado: EstadoTicket.abierto,
      app: nuevo.app,
      versionApp: nuevo.versionApp,
      solicitudId: nuevo.solicitudId,
      creadoEn: ahora,
      actualizadoEn: ahora,
      capturas: [
        for (var i = 0; i < nuevo.capturas.length; i++) _captura(id, i),
      ],
    );
    _tickets = [ticket, ..._tickets];
    return ticket;
  }

  CapturaTicket _captura(int ticket, int i) => CapturaTicket(
    id: ticket * 10 + i,
    mime: 'image/jpeg',
    peso: pixel.length,
    urlMiniatura: '/demo/captura/$ticket/$i',
    urlMedia: '/demo/captura/$ticket/$i',
  );

  @override
  Future<TicketSoporte> responder(
    int id, {
    required String texto,
    List<Uint8List> capturas = const [],
  }) async {
    await _esperar();
    final t = _buscar(id);
    if (t.cerrado) {
      throw const OperacionRechazada(
        'El ticket está cerrado. Reábrelo para escribir.',
        codigo: 409,
      );
    }
    final mensaje = MensajeTicket(
      id: t.mensajes.fold<int>(0, (m, x) => x.id > m ? x.id : m) + 1,
      autor: app == 'operador' ? AutorTicket.proveedor : AutorTicket.cliente,
      texto: texto.trim(),
      creadoEn: _reloj(),
      capturas: [
        for (var i = 0; i < capturas.length; i++) _captura(id * 100, i),
      ],
    );
    final nuevo = _copiar(
      t,
      estado: EstadoTicket.enAtencion,
      mensajes: [...t.mensajes, mensaje],
    );
    _poner(nuevo);
    return nuevo;
  }

  @override
  Future<TicketSoporte> cerrar(int id) async {
    await _esperar();
    final t = _buscar(id);
    if (t.cerrado) return t;
    final ahora = _reloj();
    final nuevo = _copiar(
      t,
      estado: EstadoTicket.cerrado,
      cerradoEn: ahora,
      cerradoPor: app == 'operador' ? 'proveedor' : 'cliente',
      reabribleHasta: ahora.add(const Duration(days: 14)),
    );
    _poner(nuevo);
    return nuevo;
  }

  @override
  Future<TicketSoporte> reabrir(int id) async {
    await _esperar();
    final t = _buscar(id);
    if (!t.cerrado) {
      throw const OperacionRechazada('El ticket no está cerrado.', codigo: 409);
    }
    if (!t.puedeReabrir(_reloj())) {
      throw const OperacionRechazada(
        'Pasó el plazo para reabrirlo: abre un ticket nuevo.',
        codigo: 422,
      );
    }
    if (_sinCerrar >= 5) {
      throw const OperacionRechazada(
        'Ya tienes 5 tickets sin cerrar. Cierra alguno para reabrir este.',
        codigo: 429,
      );
    }
    final nuevo = _copiar(t, estado: EstadoTicket.abierto, sinCierre: true);
    _poner(nuevo);
    return nuevo;
  }

  @override
  Future<LimitesCapturas> limites() async {
    await _esperar();
    return const LimitesCapturas();
  }

  @override
  Future<Uint8List> captura(String ruta) async {
    await _esperar();
    return pixel;
  }
}
