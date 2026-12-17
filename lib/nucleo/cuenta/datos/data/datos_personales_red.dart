import '../../../api/marketplace_http.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';

/// Contra la API (`GET`/`PUT /api/cuenta/datos` y
/// `POST /api/cuenta/datos/solicitudes`, ADR 0093 de `agroya-web`). Los
/// errores llegan como `OperacionRechazada` con el `codigo` del servidor en
/// `motivo` (`requiere_solicitud`, `solicitud_abierta`, `sin_cambios`...).
class DatosPersonalesRed implements DatosPersonalesRepositorio {
  const DatosPersonalesRed(this._http);

  final MarketplaceHttp _http;

  static const _ruta = '/api/cuenta/datos';

  @override
  bool get disponible => true;

  @override
  Future<EstadoDatosPersonales> cargar() async =>
      estadoDeJson(await _http.obtener(_ruta));

  @override
  Future<EstadoDatosPersonales> guardar(DatosEditables datos) async =>
      estadoDeJson(await _http.guardar(_ruta, datos: editablesAJson(datos)));

  @override
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  }) async {
    final r = await _http.enviar(
      '$_ruta/solicitudes',
      datos: {'motivo': motivo, 'datos': editablesAJson(datos)},
    );
    return solicitudDeJson(r['solicitud'] as Map<String, dynamic>);
  }

  static Map<String, dynamic> editablesAJson(DatosEditables d) => {
    if (d.nombres != null) 'nombres': d.nombres,
    if (d.apellidos != null) 'apellidos': d.apellidos,
    if (d.documento != null)
      'documento_identidad': {
        'tipo': d.documento!.tipo.api,
        'numero': d.documento!.numero,
      },
    if (d.telefono != null) 'telefono': d.telefono,
  };

  static DocumentoIdentidad? _documento(Object? json) {
    if (json is! Map) return null;
    final tipo = TipoDocumentoIdentidad.deApi(json['tipo']);
    final numero = json['numero'];
    if (tipo == null || numero is! String) return null;
    return DocumentoIdentidad(tipo: tipo, numero: numero);
  }

  static DatosEditables _editables(Object? json) {
    if (json is! Map) return const DatosEditables();
    return DatosEditables(
      nombres: json['nombres'] as String?,
      apellidos: json['apellidos'] as String?,
      documento: _documento(json['documento_identidad']),
    );
  }

  static DateTime? _fecha(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;

  static SolicitudCambio solicitudDeJson(Map<String, dynamic> j) =>
      SolicitudCambio(
        id: '${j['id']}',
        estado: switch (j['estado']) {
          'aprobada' => EstadoSolicitudCambio.aprobada,
          'rechazada' => EstadoSolicitudCambio.rechazada,
          _ => EstadoSolicitudCambio.pendiente,
        },
        motivo: j['motivo'] as String? ?? '',
        datosAnteriores: _editables(j['datos_anteriores']),
        datosPropuestos: _editables(j['datos_propuestos']),
        motivoRechazo: j['motivo_rechazo'] as String?,
        creada: _fecha(j['creada_en']) ?? DateTime.now(),
        resuelta: _fecha(j['resuelta_en']),
      );

  static EstadoDatosPersonales estadoDeJson(Map<String, dynamic> j) {
    final d = (j['datos'] as Map?) ?? const {};
    final solicitud = j['solicitud'];
    return EstadoDatosPersonales(
      datos: DatosPersonales(
        nombres: d['nombres'] as String?,
        apellidos: d['apellidos'] as String?,
        documento: _documento(d['documento_identidad']),
        nombreCompleto: d['nombre_completo'] as String? ?? '',
        correo: d['correo'] as String?,
        correoVerificado: d['correo_verificado'] == true,
        telefono: d['telefono'] as String?,
        telefonoVerificado: d['telefono_verificado'] == true,
      ),
      puedeEditar: j['puede_editar'] == true,
      puedeSolicitar: j['puede_solicitar'] == true,
      datosIncompletos: j['datos_incompletos'] == true,
      solicitud: solicitud is Map<String, dynamic>
          ? solicitudDeJson(solicitud)
          : null,
    );
  }
}
