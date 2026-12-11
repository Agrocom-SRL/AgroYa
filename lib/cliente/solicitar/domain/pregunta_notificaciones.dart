/// Si ya se ofreció activar las notificaciones del sistema tras publicar.
///
/// La oferta sale una sola vez por teléfono, después de la primera solicitud
/// publicada: es cuando la persona espera ofertas y entiende para qué sirve.
/// Si dice «Ahora no» o el sistema lo niega, no se vuelve a insistir: puede
/// activarlas en los ajustes del teléfono.
abstract interface class PreguntaNotificacionesStore {
  Future<bool> yaPreguntada();

  Future<void> marcar();
}

/// En memoria, para pruebas.
class PreguntaNotificacionesMemoria implements PreguntaNotificacionesStore {
  PreguntaNotificacionesMemoria({this.preguntada = false});

  bool preguntada;

  @override
  Future<bool> yaPreguntada() async => preguntada;

  @override
  Future<void> marcar() async => preguntada = true;
}
