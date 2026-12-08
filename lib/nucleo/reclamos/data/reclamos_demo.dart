import 'package:decimal/decimal.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/reclamo.dart';

/// Reclamos en memoria para el modo demo (ADR 0010). Responde como el
/// servidor: un trabajo con reclamo da `409` al abrir otro y un reclamo
/// cerrado ya no admite mensajes.
class ReclamosDemo implements ReclamosRepositorio {
  ReclamosDemo({
    this.lado = LadoReclamo.cliente,
    this.latencia = const Duration(milliseconds: 400),
    DateTime Function()? reloj,
    Iterable<Reclamo> reclamos = const [],
  }) : _reloj = reloj ?? DateTime.now {
    for (final r in reclamos) {
      _porTrabajo[r.solicitudId] = r;
    }
  }

  /// Quién usa la app: firma lo que escribe y abre.
  final LadoReclamo lado;
  final Duration latencia;
  final DateTime Function() _reloj;
  final _porTrabajo = <int, Reclamo>{};

  /// Simula que no hay señal: todo falla con [SinConexion].
  bool sinRed = false;

  /// Si no es nulo, `abrir` lo rechaza con este mensaje (un `422`).
  String? rechazarAlAbrir;

  int _siguiente = 100;

  Future<void> _esperar() async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
  }

  @override
  Future<Reclamo?> delTrabajo(int solicitudId) async {
    await _esperar();
    return _porTrabajo[solicitudId];
  }

  @override
  Future<Reclamo> abrir(
    int solicitudId, {
    required MotivoReclamo motivo,
    required String detalle,
  }) async {
    await _esperar();
    if (_porTrabajo.containsKey(solicitudId)) {
      throw const OperacionRechazada(
        'Este trabajo ya tiene un reclamo.',
        codigo: 409,
      );
    }
    if (rechazarAlAbrir != null) {
      throw OperacionRechazada(rechazarAlAbrir!, codigo: 422);
    }
    final ahora = _reloj();
    final r = Reclamo(
      id: _siguiente++,
      solicitudId: solicitudId,
      abiertaPor: lado,
      motivo: motivo,
      detalle: detalle.trim(),
      montoEnReclamo: Decimal.parse('0'),
      estado: EstadoReclamo.abierta,
      ronda: 1,
      creadaEn: ahora,
      respondeAntesDe: ahora.add(const Duration(hours: 48)),
    );
    _porTrabajo[solicitudId] = r;
    return r;
  }

  @override
  Future<Reclamo> escribir(int reclamoId, String texto) async {
    await _esperar();
    final r = _buscar(reclamoId);
    if (!r.estado.vivo) {
      throw const OperacionRechazada(
        'Este reclamo ya no admite mensajes.',
        codigo: 409,
      );
    }
    final nuevo = _copiar(
      r,
      mensajes: [
        ...r.mensajes,
        MensajeReclamo(
          id: r.mensajes.length + 1,
          autor: AutorReclamo.values.byName(lado.valor),
          tipo: TipoMensajeReclamo.mensaje,
          texto: texto.trim(),
          creadoEn: _reloj(),
        ),
      ],
    );
    _porTrabajo[r.solicitudId] = nuevo;
    return nuevo;
  }

  @override
  Future<Reclamo> retirar(int reclamoId) async {
    await _esperar();
    final r = _buscar(reclamoId);
    final nuevo = r.estado.vivo
        ? _copiar(r, estado: EstadoReclamo.retirada)
        : r;
    _porTrabajo[r.solicitudId] = nuevo;
    return nuevo;
  }

  Reclamo _buscar(int id) => _porTrabajo.values.firstWhere(
    (r) => r.id == id,
    orElse: () => throw const OperacionRechazada(
      'No encontramos ese reclamo.',
      codigo: 404,
    ),
  );

  Reclamo _copiar(
    Reclamo r, {
    EstadoReclamo? estado,
    List<MensajeReclamo>? mensajes,
  }) => Reclamo(
    id: r.id,
    solicitudId: r.solicitudId,
    abiertaPor: r.abiertaPor,
    motivo: r.motivo,
    detalle: r.detalle,
    montoEnReclamo: r.montoEnReclamo,
    estado: estado ?? r.estado,
    ronda: r.ronda,
    creadaEn: r.creadaEn,
    respondeAntesDe: r.respondeAntesDe,
    apelableHasta: r.apelableHasta,
    mensajes: mensajes ?? r.mensajes,
    resoluciones: r.resoluciones,
  );
}
