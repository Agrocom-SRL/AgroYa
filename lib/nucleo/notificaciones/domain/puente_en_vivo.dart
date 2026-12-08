import 'dart:async';

import 'package:flutter/foundation.dart';

/// Lo que el revisor en primer plano necesita saber de las pantallas abiertas,
/// y cómo avisarles. Vive mientras dura la sesión; las pantallas se registran
/// al abrirse y se borran al cerrarse.
class PuenteEnVivo {
  /// Solicitud cuyo chat está en pantalla; ahí un mensaje nuevo no suena.
  final chatAbierto = ValueNotifier<int?>(null);

  /// Solicitud cuya negociación está en pantalla; ahí un aviso de la otra
  /// parte refresca la pantalla en vez de avisar.
  final negociacionAbierta = ValueNotifier<int?>(null);

  final _refrescos = StreamController<int>.broadcast();
  final _bandeja = StreamController<void>.broadcast();

  /// Ids de solicitud cuya negociación debe volver a leerse.
  Stream<int> get refrescos => _refrescos.stream;

  /// Llegaron avisos nuevos: la campana vuelve a leer su insignia.
  Stream<void> get bandejaCambio => _bandeja.stream;

  void refrescar(int solicitudId) {
    if (!_refrescos.isClosed) _refrescos.add(solicitudId);
  }

  void avisarBandeja() {
    if (!_bandeja.isClosed) _bandeja.add(null);
  }

  void cerrar() {
    chatAbierto.dispose();
    negociacionAbierta.dispose();
    unawaited(_refrescos.close());
    unawaited(_bandeja.close());
  }
}
