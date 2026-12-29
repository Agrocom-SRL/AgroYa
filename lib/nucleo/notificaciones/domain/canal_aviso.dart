/// Qué tan fuerte avisa un canal: define la importancia del canal de Android
/// y si la categoría de iOS interrumpe.
enum NivelAviso { alto, medio }

/// Los canales de aviso de las dos apps. Cada tipo de aviso del servidor
/// (`GET /api/notificaciones`, campo `tipo`) pertenece a un solo canal, y cada
/// canal tiene su canal de Android, su categoría de iOS y sus preferencias.
enum CanalAviso {
  /// Solicitudes nuevas que llegan por oleadas al proveedor.
  nuevasSolicitudes('nuevas_solicitudes', NivelAviso.alto, soloProveedor: true),

  /// Ofertas, contraofertas, la adjudicación y el cierre del contrato
  /// (finalizado o rescindido).
  ofertas('ofertas', NivelAviso.alto),

  /// Mensajes del chat con la otra parte.
  mensajes('mensajes', NivelAviso.alto),

  /// Cuenta, documentos, calificaciones y avisos del sistema. Son
  /// obligatorios: no se apagan.
  cuenta('cuenta', NivelAviso.medio, obligatorio: true);

  const CanalAviso(
    this.codigo,
    this.nivel, {
    this.soloProveedor = false,
    this.obligatorio = false,
  });

  /// Identificador estable: es el id del canal de Android y de la categoría
  /// de iOS, y la clave de sus preferencias.
  final String codigo;
  final NivelAviso nivel;

  /// Solo lo reciben las cuentas de proveedor.
  final bool soloProveedor;

  /// No se puede apagar ni silenciar por horario.
  final bool obligatorio;

  /// Canal al que pertenece un tipo de aviso del servidor. Un tipo que la app
  /// no conoce cae en [cuenta]: se muestra, nunca se pierde.
  static CanalAviso deTipo(String tipo) => switch (tipo) {
    'nueva_solicitud_abierta' => nuevasSolicitudes,
    'oferta_creada' ||
    'oferta_recibida' ||
    'operador_no_disponible' ||
    'oferta_vencida' ||
    'oferta_retirada' ||
    'oferta_rechazada' ||
    'oferta_retirada_por_autor' ||
    'oferta_no_adjudicada' ||
    'solicitud_cancelada' ||
    'precio_cambiado' ||
    'solicitud_asignada' ||
    'solicitud_reasignada' ||
    'solicitud_adjudicada' ||
    'solicitud_reabierta' ||
    'solicitud_rescindida' ||
    'solicitud_republicada' ||
    'solicitud_finalizada' ||
    'solicitud_sin_proveedor' => ofertas,
    'mensaje_nuevo' => mensajes,
    _ => cuenta,
  };

  static CanalAviso? deCodigo(String codigo) {
    for (final c in values) {
      if (c.codigo == codigo) return c;
    }
    return null;
  }
}
