import 'package:agroya/nucleo/notificaciones/domain/destino_por_estado.dart';

import 'solicitud.dart';

/// La pantalla del cliente a la que lleva el estado de una solicitud.
enum PantallaDestino {
  /// El comparador de ofertas.
  comparador,

  /// «Trabajo en marcha»; con la solicitud terminada o rescindida ofrece
  /// calificar.
  seguimiento,

  /// El detalle de la solicitud (cancelada, rescindida, en reclamo...).
  detalle,
}

/// El estado tal como lo entrega el servidor.
String claveDeEstado(EstadoSolicitud estado) => switch (estado) {
  EstadoSolicitud.borrador => 'borrador',
  EstadoSolicitud.abierta => 'abierta',
  EstadoSolicitud.conOfertas => 'con_ofertas',
  EstadoSolicitud.adjudicada => 'adjudicada',
  EstadoSolicitud.enEjecucion => 'en_ejecucion',
  EstadoSolicitud.finalizada => 'finalizada',
  EstadoSolicitud.calificada => 'calificada',
  EstadoSolicitud.enReclamo => 'disputada',
  EstadoSolicitud.expirada => 'expirada',
  EstadoSolicitud.cancelada => 'cancelada',
};

/// Mapea el destino por estado de núcleo a la pantalla del cliente. El
/// servidor decide el estado; aquí solo se elige la pantalla.
PantallaDestino pantallaPorDestino(DestinoDeSolicitud destino) =>
    switch (destino) {
      DestinoDeSolicitud.negociacion => PantallaDestino.comparador,
      DestinoDeSolicitud.trabajo ||
      DestinoDeSolicitud.trabajoParaCalificar => PantallaDestino.seguimiento,
      DestinoDeSolicitud.detalle => PantallaDestino.detalle,
    };

/// La pantalla que corresponde a un estado del servidor (`null`: detalle).
PantallaDestino pantallaPorEstado(String? estado) =>
    pantallaPorDestino(destinoPorEstado(estado));

/// La pantalla que corresponde a una solicitud ya leída.
PantallaDestino pantallaDeSolicitud(Solicitud solicitud) =>
    pantallaPorEstado(claveDeEstado(solicitud.estado));
