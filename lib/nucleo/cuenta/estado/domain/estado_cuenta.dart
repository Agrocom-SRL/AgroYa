/// Lo que el servidor dice de la cuenta (`GET /api/cuenta/mis-datos`: `estado`,
/// `en_espera`, `permisos`, `documentos_faltantes`; ADR 0066 de la API). La app
/// no deduce nada: habilita o deshabilita según [puedePublicar],
/// [recibeSolicitudes], [veSolicitudes] y [puedeOfertar].
class EstadoCuenta {
  const EstadoCuenta({
    this.enEspera = false,
    this.motivoEspera,
    this.documentosFaltantes = const [],
    this.puedePublicar = true,
    this.recibeSolicitudes = true,
    this.veSolicitudes = true,
    this.puedeOfertar = true,
  });

  /// Sin dato (sin red o sin lectura): no se bloquea nada; si la cuenta no
  /// puede, el servidor responde `403` con su motivo.
  static const sinDato = EstadoCuenta();

  final bool enEspera;

  /// Lo que escribió el administrador; se puede mostrar.
  final String? motivoEspera;

  /// `selfie`, `documento_identidad`.
  final List<String> documentosFaltantes;
  final bool puedePublicar;
  final bool recibeSolicitudes;

  /// Ve el mapa y el detalle de las solicitudes (`ve_solicitudes`): también
  /// la cuenta en revisión (ADR 0058).
  final bool veSolicitudes;

  /// Puede ofertar (`puede_ofertar`): solo la cuenta aprobada (ADR 0058).
  final bool puedeOfertar;

  bool get faltanDocumentos => documentosFaltantes.isNotEmpty;

  /// Hay algo que decirle a la persona en el Inicio.
  bool get conAviso => enEspera || faltanDocumentos;

  @override
  bool operator ==(Object other) =>
      other is EstadoCuenta &&
      other.enEspera == enEspera &&
      other.motivoEspera == motivoEspera &&
      other.puedePublicar == puedePublicar &&
      other.recibeSolicitudes == recibeSolicitudes &&
      other.veSolicitudes == veSolicitudes &&
      other.puedeOfertar == puedeOfertar &&
      other.documentosFaltantes.join(',') == documentosFaltantes.join(',');

  @override
  int get hashCode => Object.hash(
    enEspera,
    motivoEspera,
    puedePublicar,
    recibeSolicitudes,
    veSolicitudes,
    puedeOfertar,
    documentosFaltantes.join(','),
  );
}

abstract interface class EstadoCuentaRepositorio {
  Future<EstadoCuenta> cargar();
}

/// Modo demo: la cuenta en espera se puede ver (usuario `demo.espera`).
class EstadoCuentaDemo implements EstadoCuentaRepositorio {
  const EstadoCuentaDemo({this.enEspera = false, this.usuarioActual});

  /// Siempre en espera, sea quien sea la sesión.
  final bool enEspera;

  /// Usuario de la sesión demo; `demo.espera` entra con la cuenta en espera.
  final String? Function()? usuarioActual;

  static const usuarioEnEspera = 'demo.espera';

  @override
  Future<EstadoCuenta> cargar() async =>
      (enEspera || usuarioActual?.call() == usuarioEnEspera)
      ? const EstadoCuenta(
          enEspera: true,
          motivoEspera: 'Faltan tus documentos de identidad.',
          documentosFaltantes: ['selfie', 'cedula_anverso', 'cedula_reverso'],
          puedePublicar: false,
          recibeSolicitudes: false,
          veSolicitudes: false,
          puedeOfertar: false,
        )
      : EstadoCuenta.sinDato;
}
