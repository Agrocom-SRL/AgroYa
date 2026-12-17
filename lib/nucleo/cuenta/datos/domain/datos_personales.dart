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

/// Los datos que cubren la edición única y las solicitudes de cambio
/// (ADR 0088 de `agroya-web`). En una solicitud viajan solo los que cambian,
/// así que cada uno puede faltar.
class DatosEditables {
  const DatosEditables({this.nombres, this.apellidos, this.documento});

  final String? nombres;
  final String? apellidos;
  final DocumentoIdentidad? documento;

  bool get vacio => nombres == null && apellidos == null && documento == null;
}

/// Datos personales vigentes de la cuenta (cliente o proveedor). El correo y
/// el celular son solo de lectura: se cambian verificándolos en «Recuperar tu
/// cuenta».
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
      telefono: telefono,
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
    this.edicionUsadaEn,
    this.solicitud,
  });

  final DatosPersonales datos;

  /// `true` mientras le queda la edición única.
  final bool puedeEditar;

  /// `true` si puede enviar una solicitud de cambio.
  final bool puedeSolicitar;

  final DateTime? edicionUsadaEn;

  /// La pendiente o la última resuelta; `null` si nunca pidió un cambio.
  final SolicitudCambio? solicitud;
}
