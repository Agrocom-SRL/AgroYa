/// Tipo del documento de identidad, con el valor que viaja en la API.
enum TipoDocumentoIdentidad {
  ci('ci'),
  pasaporte('pasaporte'),
  licenciaConducir('licencia_conducir');

  const TipoDocumentoIdentidad(this.api);

  final String api;

  static TipoDocumentoIdentidad? deApi(Object? valor) {
    for (final t in values) {
      if (t.api == valor) return t;
    }
    return null;
  }
}

class DocumentoIdentidad {
  const DocumentoIdentidad({required this.tipo, required this.numero});

  final TipoDocumentoIdentidad tipo;
  final String numero;

  @override
  bool operator ==(Object other) =>
      other is DocumentoIdentidad &&
      other.tipo == tipo &&
      other.numero == numero;

  @override
  int get hashCode => Object.hash(tipo, numero);
}

/// Un bloque de datos que se guarda (ADR 0093 de `agroya-web`): solo viajan
/// los que cambian, así que cada uno puede faltar. El [telefono] se edita
/// siempre directo; en una solicitud de cambio nunca viaja.
class DatosEditables {
  const DatosEditables({
    this.nombres,
    this.apellidos,
    this.documento,
    this.telefono,
  });

  final String? nombres;
  final String? apellidos;
  final DocumentoIdentidad? documento;
  final String? telefono;

  bool get vacio =>
      nombres == null &&
      apellidos == null &&
      documento == null &&
      telefono == null;
}

/// Datos personales vigentes de la cuenta (cliente o proveedor). El correo
/// no se edita aquí: se cambia con un código en su propio flujo.
class DatosPersonales {
  const DatosPersonales({
    required this.nombreCompleto,
    this.nombres,
    this.apellidos,
    this.documento,
    this.correo,
    this.correoVerificado = false,
    this.telefono,
    this.telefonoVerificado = false,
  });

  final String? nombres;
  final String? apellidos;
  final DocumentoIdentidad? documento;
  final String nombreCompleto;
  final String? correo;
  final bool correoVerificado;
  final String? telefono;
  final bool telefonoVerificado;

  DatosEditables get editables => DatosEditables(
    nombres: nombres,
    apellidos: apellidos,
    documento: documento,
  );

  /// Aplica [cambios] como lo haría el servidor (para el modo demo).
  DatosPersonales aplicar(DatosEditables cambios) {
    final n = cambios.nombres ?? nombres;
    final a = cambios.apellidos ?? apellidos;
    return DatosPersonales(
      nombres: n,
      apellidos: a,
      documento: cambios.documento ?? documento,
      nombreCompleto: [n, a].whereType<String>().join(' '),
      correo: correo,
      correoVerificado: correoVerificado,
      telefono: cambios.telefono ?? telefono,
      telefonoVerificado: telefonoVerificado,
    );
  }
}

/// Estado de una solicitud de cambio, tal como lo entrega el servidor.
enum EstadoSolicitudCambio { pendiente, aprobada, rechazada }

class SolicitudCambio {
  const SolicitudCambio({
    required this.id,
    required this.estado,
    required this.motivo,
    required this.datosAnteriores,
    required this.datosPropuestos,
    required this.creada,
    this.motivoRechazo,
    this.resuelta,
  });

  final String id;
  final EstadoSolicitudCambio estado;
  final String motivo;
  final DatosEditables datosAnteriores;
  final DatosEditables datosPropuestos;

  /// Lo que escribió el administrador al rechazarla, listo para mostrar.
  final String? motivoRechazo;
  final DateTime creada;
  final DateTime? resuelta;
}

/// Lo que la pantalla necesita para decidir qué mostrar. Todo lo decide el
/// servidor: la app solo lee [puedeEditar], [puedeSolicitar] y [solicitud].
class EstadoDatosPersonales {
  const EstadoDatosPersonales({
    required this.datos,
    required this.puedeEditar,
    required this.puedeSolicitar,
    this.datosIncompletos = false,
    this.solicitud,
  });

  final DatosPersonales datos;

  /// `true` mientras la cuenta no está aprobada: nombre y documento se
  /// guardan directo, sin límite. Aprobada, van por solicitud de cambio.
  final bool puedeEditar;

  /// `true` si puede enviar una solicitud de cambio.
  final bool puedeSolicitar;

  /// Cuenta vieja sin persona: nombres, apellidos y documento van juntos.
  final bool datosIncompletos;

  bool get solicitudPendiente =>
      solicitud?.estado == EstadoSolicitudCambio.pendiente;

  /// La pendiente o la última resuelta; `null` si nunca pidió un cambio.
  final SolicitudCambio? solicitud;
}
