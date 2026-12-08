import 'package:decimal/decimal.dart';

/// De qué lado del trabajo está la cuenta. La app `cliente` es siempre
/// [cliente] y la app `operador` es siempre [proveedor]; el servidor decide
/// el lado de verdad (ADR 0058).
enum ParteTrabajo {
  cliente('cliente'),
  proveedor('proveedor');

  const ParteTrabajo(this.codigo);

  /// Valor del contrato de API.
  final String codigo;

  static ParteTrabajo? desdeApi(Object? valor) {
    for (final p in values) {
      if (p.codigo == valor) return p;
    }
    return null;
  }
}

/// Por qué se rescinde (`causa` de `POST /api/solicitudes/{id}/rescindir`).
/// La app solo la envía; si cuenta como firme o provisional lo dice el
/// servidor en la consecuencia.
enum CausaRescision {
  propia('propia'),
  fuerzaMayor('fuerza_mayor'),
  incumplimientoContraparte('incumplimiento_contraparte');

  const CausaRescision(this.codigo);

  final String codigo;

  static CausaRescision? desdeApi(Object? valor) {
    for (final c in values) {
      if (c.codigo == valor) return c;
    }
    return null;
  }
}

/// Tramo que calculó el servidor. La app lo nombra; no decide cuál toca.
enum TramoRescision {
  gracia('gracia'),
  anticipada('anticipada'),
  cercana('cercana'),
  iniciada('iniciada'),
  sinTramo('sin_tramo');

  const TramoRescision(this.codigo);

  final String codigo;

  static TramoRescision? desdeApi(Object? valor) {
    for (final t in values) {
      if (t.codigo == valor) return t;
    }
    return null;
  }
}

/// Nivel de reincidencia de la cuenta (`nivel_reincidencia`).
enum NivelReincidencia {
  ninguno('ninguno'),
  aviso('aviso'),
  prioridadBaja('prioridad_baja'),
  suspensionPropuesta('suspension_propuesta'),
  revision('revision');

  const NivelReincidencia(this.codigo);

  final String codigo;

  static NivelReincidencia desdeApi(Object? valor) {
    for (final n in values) {
      if (n.codigo == valor) return n;
    }
    return ninguno;
  }
}

/// Lo que pasa si se rescinde ahora con una causa, tal como lo calculó el
/// servidor (`GET /api/solicitudes/{id}/rescision/consecuencia`). La app lo
/// muestra tal cual y envía [version] al confirmar.
class ConsecuenciaRescision {
  const ConsecuenciaRescision({
    required this.causa,
    required this.tramo,
    required this.peso,
    required this.puntos,
    required this.provisional,
    required this.promedioActual,
    required this.promedioResultante,
    required this.puntos90dActual,
    required this.puntos90dResultante,
    required this.nivelActual,
    required this.nivelResultante,
    required this.proponeSuspension,
    required this.horasParaEvidencia,
    required this.version,
  });

  final CausaRescision causa;
  final TramoRescision tramo;

  /// Calificaciones de 1 estrella que suma al promedio de quien rescinde.
  final int peso;

  /// Puntos de reincidencia que suma si la penalización queda firme.
  final int puntos;

  /// Cuenta en el promedio pero no en los puntos hasta que un administrador
  /// decida; quien rescinde puede subir evidencia.
  final bool provisional;
  final Decimal promedioActual;
  final Decimal promedioResultante;
  final int puntos90dActual;
  final int puntos90dResultante;
  final NivelReincidencia nivelActual;
  final NivelReincidencia nivelResultante;

  /// El sistema propondría una suspensión; la confirma un administrador.
  final bool proponeSuspension;

  /// Horas para subir evidencia (0 si la penalización es firme).
  final int horasParaEvidencia;

  /// Se envía en `POST /rescindir` para que el servidor confirme que no
  /// cambió.
  final String version;

  /// No suma estrellas ni puntos.
  bool get sinPenalizacion => peso == 0 && puntos == 0;
}

/// La consecuencia de rescindir por cada causa, con el rango de inicio y si
/// ya se marcó «Trabajo iniciado».
class ConsecuenciasRescision {
  const ConsecuenciasRescision({
    required this.parte,
    required this.trabajoIniciado,
    required this.porCausa,
    this.inicioDesde,
    this.inicioHasta,
  });

  final ParteTrabajo? parte;
  final DateTime? inicioDesde;
  final DateTime? inicioHasta;
  final bool trabajoIniciado;
  final Map<CausaRescision, ConsecuenciaRescision> porCausa;

  ConsecuenciaRescision? de(CausaRescision causa) => porCausa[causa];

  /// Las causas que el servidor devolvió, en el orden del contrato.
  List<CausaRescision> get causas => [
    for (final c in CausaRescision.values)
      if (porCausa.containsKey(c)) c,
  ];

  /// Reemplaza la consecuencia de una causa (la vigente tras un
  /// `consecuencia_cambio`).
  ConsecuenciasRescision con(ConsecuenciaRescision nueva) =>
      ConsecuenciasRescision(
        parte: parte,
        trabajoIniciado: trabajoIniciado,
        inicioDesde: inicioDesde,
        inicioHasta: inicioHasta,
        porCausa: {...porCausa, nueva.causa: nueva},
      );
}

/// «Rescindir trabajo» con vista previa (ADR 0058): la app pide la
/// consecuencia, la muestra y solo entonces envía la rescisión. Todo es en
/// línea con confirmación del servidor, sin outbox: sin red lanzan
/// `SinConexion`; un rechazo llega como `OperacionRechazada` con su `motivo`
/// (por ejemplo `usar_rescindir` o `estado_no_permite_rescindir`).
abstract interface class TrabajoRepositorio {
  /// `GET /api/solicitudes/{id}/rescision/consecuencia`.
  Future<ConsecuenciasRescision> consecuencias(int solicitudId);

  /// `POST /api/solicitudes/{id}/rescindir`. Con `409 consecuencia_cambio`
  /// lanza [ConsecuenciaCambio] con la consecuencia vigente; no escribe nada.
  Future<void> rescindir(
    int solicitudId, {
    required String motivo,
    required CausaRescision causa,
    String? versionConsecuencia,
  });
}

/// La consecuencia cambió entre la vista previa y la confirmación
/// (`409 consecuencia_cambio`): no se escribió nada y [vigente] trae la
/// consecuencia de ahora.
class ConsecuenciaCambio implements Exception {
  const ConsecuenciaCambio(this.vigente);

  final ConsecuenciaRescision vigente;

  @override
  String toString() => 'ConsecuenciaCambio(${vigente.version})';
}

/// Largos que acepta el servidor para el motivo (lo valida también con `422`).
const int largoMinimoMotivoTrabajo = 10;
const int largoMaximoMotivoTrabajo = 500;
