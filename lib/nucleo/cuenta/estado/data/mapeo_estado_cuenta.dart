import '../../../marketplace/dominio/dominio.dart' show Dron, EstadoAprobacion;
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
  final rechazos = _rechazosDeRequisitos(datos['requisitos']);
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
    rechazos: rechazos ?? const {},
    rechazosLeidos: rechazos != null,
    resumenDrones: _drones(datos['drones']),
    aptitud: _aptitud(datos['aptitud']),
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

/// Los `requisitos` rechazados de `mis-datos` con su motivo; `null` si el
/// servidor no los envía.
Map<String, String?>? _rechazosDeRequisitos(Object? requisitos) {
  if (requisitos is! List) return null;
  return {
    for (final r in requisitos)
      if (r is Map && r['estado'] == 'rechazado')
        '${r['codigo']}': _texto(r['motivo_rechazo']),
  };
}

/// `drones` de `mis-datos`; `null` si el servidor no los envía.
List<DronDeCuenta>? _drones(Object? drones) => drones is! List
    ? null
    : [
        for (final d in drones)
          if (d is Map)
            DronDeCuenta(
              id: '${d['id']}',
              nombre: '${d['nombre'] ?? ''}',
              // Un estado que la app no conoce se muestra en revisión.
              aprobacion:
                  _aprobacion(d['estado']) ?? EstadoAprobacion.pendiente,
              faltanFotos: d['faltan_fotos'] == true,
              principal: d['principal'] == true,
            ),
      ];

/// `aptitud` de `mis-datos`; `null` en el cliente o si no llega.
AptitudCuenta? _aptitud(Object? aptitud) {
  if (aptitud is! Map || aptitud['apto'] is! bool) return null;
  final motivos = aptitud['motivos'];
  return AptitudCuenta(
    apto: aptitud['apto'] as bool,
    motivos: [
      if (motivos is List)
        for (final m in motivos) '$m',
    ],
  );
}

String? _texto(Object? valor) {
  final texto = '${valor ?? ''}'.trim();
  return texto.isEmpty ? null : texto;
}

/// `documentos_por_subir` o, sin él, los `requisitos` sin subir, rechazados
/// o vencidos (`GET /api/verificacion`). `null` si no se sabe.
List<String>? _porSubir(Map<dynamic, dynamic> pasos) {
  final lista = pasos['documentos_por_subir'];
  if (lista is List) return [for (final d in lista) '$d'];
  final requisitos = pasos['requisitos'];
  if (requisitos is! List || requisitos.isEmpty) {
    // Todo enviado: lo que falta lo revisa la oficina.
    return const {
          'en_revision',
          RequisitoCuenta.registrarDron,
          RequisitoCuenta.subirFotosDron,
          RequisitoCuenta.esperarRevisionDron,
        }.contains(pasos['siguiente_paso'])
        ? const []
        : null;
  }
  return [
    for (final r in requisitos)
      if (r is Map &&
          r['obligatorio'] != false &&
          const {'sin_subir', 'rechazado', 'vencido'}.contains(r['estado']))
        '${r['tipo'] ?? r['codigo']}',
  ];
}

/// Los documentos rechazados de `GET /api/verificacion` (el objeto
/// `verificacion`) con su motivo. Manda la foto más reciente de cada tipo
/// (`documentos` llega con la más reciente primero): una rechazada ya
/// reemplazada no cuenta.
Map<String, String?> mapearRechazos(Map<dynamic, dynamic> verificacion) {
  final documentos = verificacion['documentos'];
  final vistos = <String>{};
  final rechazos = <String, String?>{};
  if (documentos is! List) return rechazos;
  for (final d in documentos) {
    if (d is! Map || !vistos.add('${d['tipo']}')) continue;
    if (d['estado'] != 'rechazado') continue;
    final motivo = '${d['motivo_rechazo'] ?? ''}'.trim();
    rechazos['${d['tipo']}'] = motivo.isEmpty ? null : motivo;
  }
  return rechazos;
}

/// Lee `mis-datos` con la función [leer] de cada app (devuelve el JSON con la
/// clave `datos`). Un servidor que ya informa `siguiente_paso` y
/// `documentos_por_subir` (agroya-web #666) basta: no hay segunda lectura.
/// Con un servidor anterior (v1.0.3, sin esos campos), [leerPasos] completa
/// qué sigue del registro como antes (el operador, `GET /api/proveedores/mi`;
/// el cliente, la `verificacion` de `GET /api/verificacion`).
///
/// [leerPasosDelDron] (solo el operador) se lee únicamente cuando `mis-datos`
/// dice `en_revision` con la cuenta pendiente: los pasos del dron
/// (`registrar_dron`, `subir_fotos_dron`) solo los da `GET /api/proveedores/mi`.
/// Si una lectura extra falla, vale lo de `mis-datos`.
///
/// El detalle ([completar]) sale de [leerVerificacion]
/// (`GET /api/verificacion`: el motivo de cada documento rechazado, solo si
/// queda algo por subir y `mis-datos` no lo trajo en `requisitos`) y de [leerDrones] (solo el operador: sus drones con
/// el estado de cada foto).
class EstadoCuentaRed implements EstadoCuentaConDetalle {
  EstadoCuentaRed(
    this._leer, {
    Future<Map<dynamic, dynamic>?> Function()? leerPasos,
    Future<Map<dynamic, dynamic>?> Function()? leerPasosDelDron,
    Future<Map<dynamic, dynamic>?> Function()? leerVerificacion,
    Future<List<Dron>> Function()? leerDrones,
  }) : _leerPasos = leerPasos,
       _leerPasosDelDron = leerPasosDelDron,
       _leerVerificacion = leerVerificacion,
       _leerDrones = leerDrones;

  final Future<Map<String, dynamic>> Function() _leer;
  final Future<Map<dynamic, dynamic>?> Function()? _leerPasos;
  final Future<Map<dynamic, dynamic>?> Function()? _leerPasosDelDron;
  final Future<Map<dynamic, dynamic>?> Function()? _leerVerificacion;
  final Future<List<Dron>> Function()? _leerDrones;

  static const _pasosDelDron = {
    RequisitoCuenta.registrarDron,
    RequisitoCuenta.subirFotosDron,
    RequisitoCuenta.esperarRevisionDron,
  };

  @override
  Future<EstadoCuenta> cargar() async {
    final datos = (await _leer())['datos'];
    if (datos is! Map) return const EstadoCuenta();
    if (datos.containsKey('siguiente_paso')) {
      final estado = mapearEstadoCuenta(datos);
      final leerDron = _leerPasosDelDron;
      if (leerDron == null ||
          datos['siguiente_paso'] != 'en_revision' ||
          estado.aprobacion != EstadoAprobacion.pendiente) {
        return estado;
      }
      final paso = (await _intentar(leerDron))?['siguiente_paso'];
      return _pasosDelDron.contains(paso)
          ? mapearEstadoCuenta({...datos, 'siguiente_paso': paso})
          : estado;
    }
    final leerPasos = _leerPasos;
    final pasos = leerPasos == null ? null : await _intentar(leerPasos);
    return mapearEstadoCuenta(datos, pasos: pasos);
  }

  @override
  Future<EstadoCuenta> completar(EstadoCuenta estado) async {
    final leerVerificacion = _leerVerificacion;
    final leerDrones = _leerDrones;
    final (verificacion, drones) = await (
      leerVerificacion == null ||
              estado.rechazosLeidos ||
              estado.porSubir.isEmpty
          ? Future<Map<dynamic, dynamic>?>.value()
          : _intentar(leerVerificacion),
      leerDrones == null
          ? Future<List<Dron>?>.value()
          : _intentar<List<Dron>>(leerDrones),
    ).wait;
    return estado.conDetalle(
      rechazos: verificacion == null ? null : mapearRechazos(verificacion),
      drones: drones,
    );
  }

  static Future<T?> _intentar<T>(Future<T?> Function() leer) async {
    try {
      return await leer();
    } on Object {
      return null;
    }
  }
}
