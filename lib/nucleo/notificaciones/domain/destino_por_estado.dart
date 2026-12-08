/// A dónde lleva el estado de una solicitud. Es abstracto: cada app resuelve
/// la ruta concreta (en el cliente, la negociación es el comparador).
enum DestinoDeSolicitud {
  negociacion,
  trabajo,
  trabajoParaCalificar,
  detalle,
}

/// Mapea el estado que entrega el servidor al destino. No replica reglas: un
/// estado desconocido o ausente lleva al detalle.
DestinoDeSolicitud destinoPorEstado(String? estado) => switch (estado) {
  'abierta' || 'con_ofertas' || 'en_acuerdo' => DestinoDeSolicitud.negociacion,
  'adjudicada' || 'en_ejecucion' => DestinoDeSolicitud.trabajo,
  'finalizada' || 'calificada' => DestinoDeSolicitud.trabajoParaCalificar,
  _ => DestinoDeSolicitud.detalle,
};
