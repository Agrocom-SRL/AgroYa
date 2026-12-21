import '../../../marketplace/dominio/dominio.dart' show EstadoAprobacion;
import '../domain/estado_cuenta.dart';

/// `datos` de `GET /api/cuenta/mis-datos` al [EstadoCuenta]. Sin `permisos`
/// (servidor anterior) no se bloquea nada; sin `ve_solicitudes` ni
/// `puede_ofertar` (servidor anterior al ADR 0058) valen lo que
/// `recibe_solicitudes`.
///
/// [pasos] es la lectura de qué sigue del registro, si la app la aporta:
/// `siguiente_paso` y `documentos_por_subir` o, en su lugar, `requisitos`
/// con el `estado` de cada foto. Si `mis-datos` ya los trae, mandan ellos.
EstadoCuenta mapearEstadoCuenta(
  Map<dynamic, dynamic> datos, {
  Map<dynamic, dynamic>? pasos,
}) {
  final espera = datos['en_espera'];
  final permisos = datos['permisos'];
  final faltantes = datos['documentos_faltantes'];
  final aprobacion = datos['aprobacion'];
  final recibe = permisos is Map
      ? permisos['recibe_solicitudes'] != false
      : true;
  final motivoEspera = espera is Map ? '${espera['motivo'] ?? ''}'.trim() : '';
  final motivo = aprobacion is Map
      ? '${aprobacion['motivo'] ?? ''}'.trim()
      : '';
  final fuentePasos = datos.containsKey('siguiente_paso') ? datos : pasos;
  final siguiente = fuentePasos?['siguiente_paso'];
  return EstadoCuenta(
    aprobacion: _aprobacion(
      datos['estado'] ?? (aprobacion is Map ? aprobacion['estado'] : null),
    ),
    motivo: motivo.isEmpty ? null : motivo,
    enEspera: espera is Map,
    motivoEspera: motivoEspera.isEmpty ? null : motivoEspera,
    documentosFaltantes: [
      if (faltantes is List)
        for (final f in faltantes) '$f',
    ],
    documentosPorSubir: fuentePasos == null ? null : _porSubir(fuentePasos),
    siguientePaso: siguiente is String ? siguiente : null,
    verificadaPorOficina: datos['verificada_por_oficina'] == true,
    puedePublicar: permisos is Map ? permisos['puede_publicar'] != false : true,
    recibeSolicitudes: recibe,
    veSolicitudes: permisos is Map && permisos.containsKey('ve_solicitudes')
        ? permisos['ve_solicitudes'] != false
        : recibe,
    puedeOfertar: permisos is Map && permisos.containsKey('puede_ofertar')
        ? permisos['puede_ofertar'] != false
        : recibe,
  );
}

/// `baja` se muestra como la suspensión; un valor que la app no conoce no
/// bloquea (el servidor frena cada acción).
EstadoAprobacion? _aprobacion(Object? estado) => switch (estado) {
  'pendiente' => EstadoAprobacion.pendiente,
  'aprobado' => EstadoAprobacion.aprobado,
  'rechazado' => EstadoAprobacion.rechazado,
  'suspendido' || 'baja' => EstadoAprobacion.suspendido,
  _ => null,
};

/// `documentos_por_subir` o, sin él, los `requisitos` sin subir, rechazados
/// o vencidos (`GET /api/verificacion`). `null` si no se sabe.
List<String>? _porSubir(Map<dynamic, dynamic> pasos) {
  final lista = pasos['documentos_por_subir'];
  if (lista is List) return [for (final d in lista) '$d'];
  final requisitos = pasos['requisitos'];
  if (requisitos is! List || requisitos.isEmpty) {
    // Todo enviado: lo que falta lo revisa la oficina.
    return pasos['siguiente_paso'] == 'en_revision' ? const [] : null;
  }
  return [
    for (final r in requisitos)
      if (r is Map &&
          r['obligatorio'] != false &&
          const {'sin_subir', 'rechazado', 'vencido'}.contains(r['estado']))
        '${r['tipo']}',
  ];
}

/// Lee `mis-datos` con la función [leer] de cada app (devuelve el JSON con la
/// clave `datos`) y, si la app la aporta, qué sigue del registro con
/// [leerPasos] (el operador, `GET /api/proveedores/mi`; el cliente, la
/// `verificacion` de `GET /api/verificacion`). Si esa segunda lectura falla,
/// vale lo de `mis-datos`.
class EstadoCuentaRed implements EstadoCuentaRepositorio {
  EstadoCuentaRed(
    this._leer, {
    Future<Map<dynamic, dynamic>?> Function()? leerPasos,
  }) : _leerPasos = leerPasos;

  final Future<Map<String, dynamic>> Function() _leer;
  final Future<Map<dynamic, dynamic>?> Function()? _leerPasos;

  @override
  Future<EstadoCuenta> cargar() async {
    final datos = (await _leer())['datos'];
    if (datos is! Map) return const EstadoCuenta();
    Map<dynamic, dynamic>? pasos;
    final leerPasos = _leerPasos;
    if (leerPasos != null && !datos.containsKey('siguiente_paso')) {
      try {
        pasos = await leerPasos();
      } on Object {
        pasos = null;
      }
    }
    return mapearEstadoCuenta(datos, pasos: pasos);
  }
}
