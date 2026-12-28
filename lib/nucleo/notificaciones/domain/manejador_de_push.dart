import 'dart:async';

import 'bus_de_cambios.dart';
import 'destino_aviso.dart';
import 'fuente_de_push.dart';

/// Conecta los push con la app: con la app abierta publica el cambio en el
/// [BusDeCambios] (las pantallas se refrescan y la campana relee) y deja que
/// el revisor presente el aviso del sistema una sola vez, respetando el chat
/// y la negociación abiertos; al tocar un push, en segundo plano o lanzando
/// la app, emite el [DestinoAviso] por [toques], el mismo que el toque de un
/// aviso local (el destino concreto lo resuelve cada app por estado).
///
/// Un push de la cuenta (aprobada, en espera, un documento o un dron
/// revisado...) además hace releer la cuenta, al llegar y al tocarlo: con el
/// socket caído es lo primero que avisa.
///
/// Si el mismo cambio ya llegó por el socket o por la consulta dentro de la
/// [ventana], el push no se vuelve a publicar.
class ManejadorDePush {
  ManejadorDePush({
    required FuenteDePush fuente,
    required BusDeCambios bus,
    DateTime Function()? reloj,
    this.ventana = const Duration(seconds: 30),
  }) : _fuente = fuente,
       _bus = bus,
       _reloj = reloj ?? DateTime.now;

  final FuenteDePush _fuente;
  final BusDeCambios _bus;
  final DateTime Function() _reloj;
  final Duration ventana;

  final _toques = StreamController<DestinoAviso>.broadcast();
  final _recientes = <_Reciente>[];
  final _avisosVistos = <int>{};
  final _suscripciones = <StreamSubscription<Object?>>[];
  bool _iniciado = false;
  bool _inicialAtendido = false;

  /// Destinos de los push tocados.
  Stream<DestinoAviso> get toques => _toques.stream;

  /// Empieza a escuchar; el push inicial se atiende una sola vez. Repetirlo
  /// no duplica nada. Una falla de la fuente no afecta a la app.
  Future<void> iniciar() async {
    if (_iniciado) return;
    _iniciado = true;
    _suscripciones.addAll([
      _bus.cambios.listen(_recordar),
      _fuente.enPrimerPlano.listen(_enPrimerPlano, onError: (Object _) {}),
      _fuente.alAbrir.listen(_tocado, onError: (Object _) {}),
    ]);
    try {
      await _fuente.preparar();
      if (_inicialAtendido) return;
      _inicialAtendido = true;
      final inicial = await _fuente.inicial();
      if (inicial != null) _tocado(inicial);
    } on Object {
      // Sin push no hay atajo; la app sigue funcionando.
    }
  }

  Future<void> detener() async {
    for (final s in _suscripciones) {
      await s.cancel();
    }
    _suscripciones.clear();
    _iniciado = false;
    await _toques.close();
  }

  void _recordar(CambioDeSolicitud c) {
    if (c.fuente == FuenteDeCambio.push) return;
    _recientes
      ..removeWhere((r) => _reloj().difference(r.cuando) > ventana)
      ..add(_Reciente(c, _reloj()));
  }

  bool _yaLlego(MensajePush m) {
    final ahora = _reloj();
    return _recientes.any(
      (r) =>
          ahora.difference(r.cuando) <= ventana &&
          r.cambio.solicitudId == m.recursoId &&
          r.cambio.esMensaje == m.esMensaje &&
          (r.cambio.tipoDeAviso == null || r.cambio.tipoDeAviso == m.tipo),
    );
  }

  void _enPrimerPlano(MensajePush m) {
    final id = m.avisoId;
    if (id != null && !_avisosVistos.add(id)) return;
    if (m.cambiaLaCuenta) _bus.publicarCuentaActualizada();
    if (m.recursoTipo != 'solicitud') {
      // La oferta o el ticket no son una solicitud: solo la campana.
      _bus.avisarBandeja();
      return;
    }
    if (_yaLlego(m)) return;
    if (m.esMensaje) {
      _bus.publicarMensaje(m.recursoId, fuente: FuenteDeCambio.push);
    } else {
      _bus.publicarCambio(
        m.recursoId,
        fuente: FuenteDeCambio.push,
        estado: m.estado,
        tipoDeAviso: m.tipo,
      );
    }
    _bus.avisarBandeja();
  }

  void _tocado(MensajePush m) {
    if (_toques.isClosed) return;
    if (m.cambiaLaCuenta) _bus.publicarCuentaActualizada();
    _toques.add(m.destino);
  }
}

class _Reciente {
  _Reciente(this.cambio, this.cuando);
  final CambioDeSolicitud cambio;
  final DateTime cuando;
}
