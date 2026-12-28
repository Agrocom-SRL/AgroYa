import 'dart:async';

import 'package:flutter/foundation.dart';

/// De dónde viene un cambio. Es extensible: el socket y el push se suman
/// después sin tocar a quienes se suscriben.
enum FuenteDeCambio { consulta, primerPlano, socket, push }

/// «La solicitud [solicitudId] cambió» o «hay un mensaje nuevo en su chat».
/// No trae datos: quien lo recibe vuelve a leer por la API, que decide.
@immutable
class CambioDeSolicitud {
  const CambioDeSolicitud({
    required this.solicitudId,
    required this.fuente,
    this.estado,
    this.tipoDeAviso,
    this.esMensaje = false,
  });

  final int solicitudId;
  final FuenteDeCambio fuente;

  /// Estado nuevo de la solicitud, si la fuente lo trae (el servidor aún no
  /// lo manda en todos los avisos).
  final String? estado;

  /// Tipo del aviso que originó el cambio (`oferta_recibida`...), si lo hay.
  final String? tipoDeAviso;

  /// `true` si es un mensaje nuevo de chat y no un cambio de la solicitud.
  final bool esMensaje;
}

/// Único bus de cambios de la sesión: recibe cambios de cualquier fuente y
/// los reparte a las pantallas abiertas, que se suscriben por id de
/// solicitud. También lleva qué chat y qué negociación están en pantalla (para
/// no avisar de lo que ya se está viendo) y el aviso a la campana.
class BusDeCambios {
  /// Solicitud cuyo chat está en pantalla; ahí un mensaje nuevo no suena.
  final chatAbierto = ValueNotifier<int?>(null);

  /// Solicitud cuya negociación está en pantalla; ahí un aviso de la otra
  /// parte refresca la pantalla en vez de avisar.
  final negociacionAbierta = ValueNotifier<int?>(null);

  final _trabajosAbiertos = <int, int>{};

  /// Marca que una pantalla del trabajo de [solicitudId] (el seguimiento o su
  /// calificación) está en pantalla. Se cuenta por pantalla: al reemplazar una
  /// por otra el trabajo sigue marcado.
  void abrirTrabajo(int solicitudId) =>
      _trabajosAbiertos.update(solicitudId, (n) => n + 1, ifAbsent: () => 1);

  void cerrarTrabajo(int solicitudId) {
    final n = (_trabajosAbiertos[solicitudId] ?? 1) - 1;
    if (n <= 0) {
      _trabajosAbiertos.remove(solicitudId);
    } else {
      _trabajosAbiertos[solicitudId] = n;
    }
  }

  /// Si el trabajo de [solicitudId] se está mirando (o su calificación).
  bool trabajoAbierto(int solicitudId) =>
      (_trabajosAbiertos[solicitudId] ?? 0) > 0;

  final _cambios = StreamController<CambioDeSolicitud>.broadcast();
  final _primerPlano = StreamController<void>.broadcast();
  final _bandeja = StreamController<void>.broadcast();
  final _avisosRetirados = StreamController<int>.broadcast();
  final _cuentaActualizada = StreamController<void>.broadcast();
  final _consultaPeriodica = StreamController<void>.broadcast();

  /// Todos los cambios, de cualquier solicitud.
  Stream<CambioDeSolicitud> get cambios => _cambios.stream;

  /// Los cambios de una sola solicitud.
  Stream<CambioDeSolicitud> cambiosDe(int solicitudId) =>
      _cambios.stream.where((c) => c.solicitudId == solicitudId);

  /// La app volvió a primer plano: lo que se muestra pudo cambiar.
  Stream<void> get alVolverAPrimerPlano => _primerPlano.stream;

  /// Llegaron avisos nuevos: la campana vuelve a leer su insignia.
  Stream<void> get bandejaCambio => _bandeja.stream;

  void publicarCambio(
    int solicitudId, {
    required FuenteDeCambio fuente,
    String? estado,
    String? tipoDeAviso,
  }) => _publicar(
    CambioDeSolicitud(
      solicitudId: solicitudId,
      fuente: fuente,
      estado: estado,
      tipoDeAviso: tipoDeAviso,
    ),
  );

  void publicarMensaje(int solicitudId, {required FuenteDeCambio fuente}) =>
      _publicar(
        CambioDeSolicitud(
          solicitudId: solicitudId,
          fuente: fuente,
          esMensaje: true,
        ),
      );

  /// El servidor retiró de la bandeja los avisos de «nueva solicitud» de una
  /// solicitud que ya no está disponible (`avisos.retirados`). Es silencioso:
  /// no hay aviso nuevo. Quien lo escucha descarta sus alertas en cola de esa
  /// solicitud, y la campana y la bandeja vuelven a leer por la API.
  Stream<int> get avisosRetirados => _avisosRetirados.stream;

  /// La cuenta pudo cambiar (aprobación, espera, documentos, drones): lo dicen
  /// el `cuenta.actualizada` del socket, un push o un aviso nuevo de la
  /// bandeja, el que llegue primero. No trae datos: quien lo recibe relee por
  /// la API y junta los avisos cercanos.
  Stream<void> get cuentaActualizada => _cuentaActualizada.stream;

  void publicarCuentaActualizada() {
    if (!_cuentaActualizada.isClosed) _cuentaActualizada.add(null);
  }

  /// Cada vuelta de la consulta periódica con la app al frente. La usa quien
  /// necesita una red de seguridad sin un temporizador propio.
  Stream<void> get consultaPeriodica => _consultaPeriodica.stream;

  void publicarConsultaPeriodica() {
    if (!_consultaPeriodica.isClosed) _consultaPeriodica.add(null);
  }

  void publicarAvisosRetirados(int solicitudId) {
    if (!_avisosRetirados.isClosed) _avisosRetirados.add(solicitudId);
    avisarBandeja();
  }

  void publicarPrimerPlano() {
    if (!_primerPlano.isClosed) _primerPlano.add(null);
  }

  void avisarBandeja() {
    if (!_bandeja.isClosed) _bandeja.add(null);
  }

  void _publicar(CambioDeSolicitud cambio) {
    if (!_cambios.isClosed) _cambios.add(cambio);
  }

  void cerrar() {
    chatAbierto.dispose();
    negociacionAbierta.dispose();
    unawaited(_cambios.close());
    unawaited(_primerPlano.close());
    unawaited(_bandeja.close());
    unawaited(_avisosRetirados.close());
    unawaited(_cuentaActualizada.close());
    unawaited(_consultaPeriodica.close());
  }
}
