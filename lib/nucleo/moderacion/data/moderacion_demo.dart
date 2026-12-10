import '../../marketplace/dominio/falla.dart';
import '../domain/moderacion.dart';

/// Reportar y bloquear en memoria para el modo demo (ADR 0010).
class ModeracionDemo implements ModeracionRepositorio {
  ModeracionDemo({this.latencia = const Duration(milliseconds: 300)});

  final Duration latencia;

  /// Simula que no hay señal: todo falla con [SinConexion].
  bool sinRed = false;

  final reportes = <String>[];
  final _bloqueos = <Bloqueo>[];
  var _siguiente = 1;

  Future<void> _esperar() async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
  }

  @override
  Future<void> reportarMensaje(
    int mensajeId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) async {
    await _esperar();
    reportes.add('mensaje:$mensajeId');
  }

  @override
  Future<void> reportarConversacion(
    int solicitudId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) async {
    await _esperar();
    reportes.add('conversacion:$solicitudId');
  }

  @override
  Future<Bloqueo> bloquear(int solicitudId) async {
    await _esperar();
    final previo = _bloqueos.where((b) => b.solicitudId == solicitudId);
    if (previo.isNotEmpty) return previo.first;
    final b = Bloqueo(
      id: _siguiente++,
      solicitudId: solicitudId,
      contraparte: 'Contraparte demo',
      bloqueadoEn: DateTime.now(),
    );
    _bloqueos.insert(0, b);
    return b;
  }

  @override
  Future<List<Bloqueo>> bloqueos() async {
    await _esperar();
    return List.unmodifiable(_bloqueos);
  }

  @override
  Future<Bloqueo> desbloquear(int bloqueoId) async {
    await _esperar();
    final i = _bloqueos.indexWhere((b) => b.id == bloqueoId);
    if (i < 0) {
      throw const OperacionRechazada(
        'No encontramos lo que buscas.',
        codigo: 404,
      );
    }
    final b = _bloqueos.removeAt(i);
    return Bloqueo(
      id: b.id,
      solicitudId: b.solicitudId,
      contraparte: b.contraparte,
      bloqueadoEn: b.bloqueadoEn,
      desbloqueadoEn: DateTime.now(),
    );
  }
}
