import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;

/// Si el estado ya se leyó del servidor. Lo marca el `EstadoCuentaCubit`; el
/// repositorio no lo decide.
enum LecturaEstadoCuenta {
  /// Todavía no llegó la primera lectura.
  sinLeer,
  leida,

  /// La primera lectura falló sin red.
  sinRed,

  /// La primera lectura falló por otra causa.
  fallida,
}

/// Los requisitos que no son documentos: los pasos del registro que el
/// servidor pide por `siguiente_paso` (los mismos códigos del contrato).
abstract final class RequisitoCuenta {
  static const registrarDron = 'registrar_dron';
  static const subirFotosDron = 'subir_fotos_dron';
}

/// Lo que el servidor dice de la cuenta (`GET /api/cuenta/mis-datos`:
/// `estado`, `aprobacion.motivo`, `en_espera`, `permisos`,
/// `documentos_faltantes`, `verificada_por_oficina`; ADR 0066 de la API) y,
/// si el servidor lo informa, qué sigue del registro (`siguiente_paso`) y lo
/// que falta subir (`documentos_por_subir`). La app no deduce nada: habilita
/// o deshabilita según [puedePublicar], [recibeSolicitudes],
/// [veSolicitudes] y [puedeOfertar], y la página del estado muestra
/// [requisitos] (ADR 0060, fase 2).
class EstadoCuenta {
  const EstadoCuenta({
    this.aprobacion,
    this.motivo,
    this.enEspera = false,
    this.motivoEspera,
    this.documentosFaltantes = const [],
    this.documentosPorSubir,
    this.siguientePaso,
    this.verificadaPorOficina = false,
    this.puedePublicar = true,
    this.recibeSolicitudes = true,
    this.veSolicitudes = true,
    this.puedeOfertar = true,
    this.lectura = LecturaEstadoCuenta.leida,
  });

  /// Sin dato (sin red o sin lectura): no se bloquea nada; si la cuenta no
  /// puede, el servidor responde `403` con su motivo.
  static const sinDato = EstadoCuenta(lectura: LecturaEstadoCuenta.sinLeer);

  /// Estado de aprobación (`estado`); `null` si la cuenta no tiene ficha o
  /// no se leyó.
  final EstadoAprobacion? aprobacion;

  /// Motivo del rechazo, la suspensión o la baja (`aprobacion.motivo`).
  final String? motivo;

  final bool enEspera;

  /// Lo que escribió el administrador; se puede mostrar.
  final String? motivoEspera;

  /// Tipos obligatorios sin una foto aprobada y vigente (`selfie`,
  /// `cedula_anverso`, `cedula_reverso`): incluye los ya enviados que la
  /// oficina todavía no revisó.
  final List<String> documentosFaltantes;

  /// Lo que la persona todavía tiene que subir (`documentos_por_subir`): los
  /// faltantes sin una foto en revisión. `null` si el servidor no lo
  /// informó.
  final List<String>? documentosPorSubir;

  /// Qué sigue del registro (`siguiente_paso`); `null` si no se informó.
  final String? siguientePaso;

  /// La oficina aprobó la cuenta sin todos sus documentos.
  final bool verificadaPorOficina;

  final bool puedePublicar;
  final bool recibeSolicitudes;

  /// Ve el mapa y el detalle de las solicitudes (`ve_solicitudes`): también
  /// la cuenta en revisión (ADR 0058).
  final bool veSolicitudes;

  /// Puede ofertar (`puede_ofertar`): solo la cuenta aprobada (ADR 0058).
  final bool puedeOfertar;

  final LecturaEstadoCuenta lectura;

  bool get faltanDocumentos => documentosFaltantes.isNotEmpty;

  /// Hay algo que decirle a la persona en el Inicio.
  bool get conAviso => enEspera || faltanDocumentos;

  bool get aprobada => aprobacion == EstadoAprobacion.aprobado;

  /// Los documentos que la persona tiene que subir: lo que el servidor dice
  /// que falta subir o, si no lo informó, los faltantes.
  List<String> get porSubir => documentosPorSubir ?? documentosFaltantes;

  /// Los documentos ya enviados que espera revisar la oficina: faltan (no
  /// están aprobados) pero no hay que subirlos.
  List<String> get enviadosEnRevision => [
    for (final d in documentosFaltantes)
      if (!porSubir.contains(d)) d,
  ];

  /// Lo que la persona tiene que hacer, en orden: cada documento por subir y
  /// el paso del registro que no es un documento. Con la cuenta aprobada no
  /// se pide nada para operar (los documentos de una cuenta verificada por la
  /// oficina se recuerdan en el Inicio).
  List<String> get requisitos => aprobada
      ? const []
      : [
          ...porSubir,
          if (siguientePaso == RequisitoCuenta.registrarDron)
            RequisitoCuenta.registrarDron,
          if (siguientePaso == RequisitoCuenta.subirFotosDron)
            RequisitoCuenta.subirFotosDron,
        ];

  /// Rechazada: se corrige y se vuelve a enviar a revisión.
  bool get debeCorregir =>
      siguientePaso == 'corregir' ||
      (siguientePaso == null && aprobacion == EstadoAprobacion.rechazado);

  /// La cuenta pendiente que ya envió todo: la revisa la oficina y la
  /// persona no tiene nada que hacer.
  bool get enRevisionPorLaOficina =>
      aprobacion == EstadoAprobacion.pendiente && requisitos.isEmpty;

  /// La página del estado es la raíz de la app mientras a la persona le
  /// falte algo por hacer para operar (ADR 0060, fase 2; ADR 0058): un
  /// requisito, corregir tras un rechazo o una suspensión. La cuenta
  /// aprobada, la que está en revisión con todo enviado y la que no se pudo
  /// leer van al inicio de su app (el servidor frena cada acción).
  bool get faltaAlgoParaOperar => switch (aprobacion) {
    null || EstadoAprobacion.aprobado => false,
    EstadoAprobacion.pendiente => requisitos.isNotEmpty,
    EstadoAprobacion.rechazado || EstadoAprobacion.suspendido => true,
  };

  EstadoCuenta conLectura(LecturaEstadoCuenta lectura) => EstadoCuenta(
    aprobacion: aprobacion,
    motivo: motivo,
    enEspera: enEspera,
    motivoEspera: motivoEspera,
    documentosFaltantes: documentosFaltantes,
    documentosPorSubir: documentosPorSubir,
    siguientePaso: siguientePaso,
    verificadaPorOficina: verificadaPorOficina,
    puedePublicar: puedePublicar,
    recibeSolicitudes: recibeSolicitudes,
    veSolicitudes: veSolicitudes,
    puedeOfertar: puedeOfertar,
    lectura: lectura,
  );

  @override
  bool operator ==(Object other) =>
      other is EstadoCuenta &&
      other.aprobacion == aprobacion &&
      other.motivo == motivo &&
      other.enEspera == enEspera &&
      other.motivoEspera == motivoEspera &&
      other.siguientePaso == siguientePaso &&
      other.verificadaPorOficina == verificadaPorOficina &&
      other.puedePublicar == puedePublicar &&
      other.recibeSolicitudes == recibeSolicitudes &&
      other.veSolicitudes == veSolicitudes &&
      other.puedeOfertar == puedeOfertar &&
      other.lectura == lectura &&
      other.documentosFaltantes.join(',') == documentosFaltantes.join(',') &&
      other.documentosPorSubir?.join(',') == documentosPorSubir?.join(',');

  @override
  int get hashCode => Object.hash(
    aprobacion,
    motivo,
    enEspera,
    motivoEspera,
    siguientePaso,
    verificadaPorOficina,
    puedePublicar,
    recibeSolicitudes,
    veSolicitudes,
    puedeOfertar,
    lectura,
    documentosFaltantes.join(','),
    documentosPorSubir?.join(','),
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
          // Una cuenta aprobada que la oficina puso en espera (ADR 0066):
          // entra a su inicio y ve el aviso.
          aprobacion: EstadoAprobacion.aprobado,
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
