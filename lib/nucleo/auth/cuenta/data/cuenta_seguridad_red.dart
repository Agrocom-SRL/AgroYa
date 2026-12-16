import 'package:dio/dio.dart' show Response;

import '../../../api/api_client.dart';
import '../../../api/api_excepcion.dart';
import '../../token_store.dart';
import '../domain/cuenta_seguridad.dart';
import '../domain/verificacion_codigo.dart';
import '../domain/verificador_sms.dart';

/// Seguridad de la cuenta contra la API (`/api/auth/renovar`,
/// `/api/cuenta/*`). Es en línea y sin outbox: la persona espera la respuesta del servidor (ADR 0016).
class CuentaSeguridadRed implements CuentaSeguridadRepositorio {
  CuentaSeguridadRed({
    required ApiClient api,
    required TokenStore tokenStore,
    VerificadorSms? sms,
    DateTime Function()? ahora,
  }) : _api = api,
       _tokenStore = tokenStore,
       _sms = sms,
       _ahora = ahora ?? DateTime.now;

  final ApiClient _api;
  final TokenStore _tokenStore;

  /// El SMS de Firebase (ADR 0050); sin él, el SMS no está disponible.
  final VerificadorSms? _sms;
  final DateTime Function() _ahora;

  /// Id de Firebase del último SMS enviado para cambiar el celular y para
  /// eliminar la cuenta. Solo en memoria.
  String? _idSmsCelular;
  String? _idSmsEliminacion;

  @override
  Future<CodigoEnviado> pedirCodigoCorreo(String correo) async {
    final c = await _llamar(
      () => _api.post(
        '/api/cuenta/correo/verificacion',
        data: {'correo': correo.trim()},
      ),
      canal: CanalCodigo.correo,
    );
    return CodigoEnviado(destino: c['destino'] as String?);
  }

  @override
  Future<void> confirmarCorreo({
    required String correo,
    required String codigo,
  }) async {
    await _llamar(
      () => _api.post(
        '/api/cuenta/correo/verificacion/confirmar',
        data: {'correo': correo.trim(), 'codigo': codigo.trim()},
      ),
      canal: CanalCodigo.correo,
    );
  }

  @override
  Future<CodigoEnviado> enviarSmsCelular(String telefono) async {
    final envio = await _enviarSms(telefono.trim());
    _idSmsCelular = envio.id;
    return CodigoEnviado(
      destino: telefono.trim(),
      codigoAutomatico: envio.codigoAutomatico,
    );
  }

  @override
  Future<void> confirmarCelular(String codigo) async {
    final id = _idSmsCelular;
    if (id == null) throw const CuentaVerificacionInexistente();
    final idToken = await _idToken(id, codigo);
    await _llamar(
      () => _api.post(
        '/api/cuenta/telefono/verificacion/firebase',
        data: {'firebase_id_token': idToken},
      ),
      canal: CanalCodigo.sms,
    );
    _idSmsCelular = null;
  }

  Future<EnvioSms> _enviarSms(String telefono) async {
    final sms = _sms;
    if (sms == null) throw const CuentaCanalNoDisponible(CanalCodigo.sms);
    try {
      return await sms.enviar(telefono);
    } on VerificacionCodigoFalla catch (e) {
      throw _deVerificacion(e);
    }
  }

  Future<String> _idToken(String id, String codigo) async {
    final sms = _sms;
    if (sms == null) throw const CuentaCanalNoDisponible(CanalCodigo.sms);
    try {
      return await sms.idToken(id: id, codigo: codigo.trim());
    } on VerificacionCodigoFalla catch (e) {
      throw _deVerificacion(e);
    }
  }

  static CuentaFalla _deVerificacion(VerificacionCodigoFalla e) => switch (e) {
    VerificacionSinConexion() => const CuentaSinConexion(),
    VerificacionCodigoInvalido() => const CuentaCodigoInvalido(),
    VerificacionDemasiadosIntentos(:final espera) => CuentaLimiteExcedido(
      espera: espera,
    ),
    VerificacionCanalNoDisponible() => const CuentaCanalNoDisponible(
      CanalCodigo.sms,
    ),
    VerificacionErrorDesconocido() => const CuentaErrorDesconocido(),
  };

  @override
  Future<CodigoEnviado> pedirCodigoTelefono(CanalCodigo canal) async {
    final c = await _llamar(
      () => _api.post(
        '/api/cuenta/telefono/verificacion',
        data: {'canal': canal.codigo},
      ),
      canal: canal,
    );
    return CodigoEnviado(destino: c['destino'] as String?);
  }

  @override
  Future<void> confirmarTelefono(String codigo) async {
    await _llamar(
      () => _api.post(
        '/api/cuenta/telefono/verificacion/confirmar',
        data: {'codigo': codigo.trim()},
      ),
    );
  }

  @override
  Future<PerfilSeguridad> perfil() async {
    final c = await _llamar(() => _api.get('/api/auth/sesion'));
    return _perfilDe(c);
  }

  PerfilSeguridad _perfilDe(Map<String, dynamic> cuerpo) {
    final usuario = cuerpo['usuario'];
    final dispositivo = cuerpo['dispositivo'];
    return PerfilSeguridad(
      telefonoVerificado:
          usuario is Map && usuario['telefono_verificado'] == true,
      telefono: usuario is Map ? usuario['telefono'] as String? : null,
      correo: usuario is Map ? usuario['correo'] as String? : null,
      correoVerificado: usuario is Map && usuario['correo_verificado'] == true,
      fotoUrl: usuario is Map ? usuario['foto_url'] as String? : null,
      expiraEn: dispositivo is Map && dispositivo['expira_en'] is String
          ? DateTime.tryParse(dispositivo['expira_en'] as String)
          : null,
    );
  }

  @override
  Future<bool> renovarSiCorresponde({
    Duration margen = const Duration(days: 7),
  }) async {
    try {
      final actual = await perfil();
      final expira = actual.expiraEn;
      if (expira == null || expira.difference(_ahora()) > margen) return false;
      final c = await _llamar(() => _api.post('/api/auth/renovar'));
      final token = c['token'];
      if (token is! String || token.isEmpty) return false;
      // El anterior ya dejó de valer: se guarda el nuevo antes que nada.
      await _tokenStore.guardarToken(token);
      return true;
    } on Object {
      // Sin red o con un fallo del servidor la sesión sigue con el token
      // guardado; un `401` ya lo atendió el cliente HTTP (vuelve al ingreso).
      return false;
    }
  }

  @override
  Future<ConsultaEliminacion> consultarEliminacion() async {
    final c = await _llamar(() => _api.get('/api/cuenta/eliminacion'));
    return ConsultaEliminacion(
      eliminacion: _eliminacionDe(c['eliminacion']),
      impedimentos: _impedimentosDe(c['impedimentos']),
    );
  }

  @override
  Future<CodigoEnviado> pedirCodigoEliminacion(CanalCodigo canal) async {
    final c = await _llamar(
      () => _api.post(
        '/api/cuenta/eliminacion/codigo',
        data: {'canal': canal.codigo},
      ),
      canal: canal,
    );
    _idSmsEliminacion = null;
    if (ModoConfirmacion.deCodigo(c['modo']) == ModoConfirmacion.firebase) {
      // El SMS lo envía Firebase al celular de la cuenta (ADR 0050).
      final telefono = (await perfil()).telefono;
      if (telefono == null || telefono.isEmpty) {
        throw const CuentaSinDestino(CanalCodigo.sms);
      }
      final envio = await _enviarSms(telefono);
      _idSmsEliminacion = envio.id;
      return CodigoEnviado(
        destino: c['destino'] as String?,
        codigoAutomatico: envio.codigoAutomatico,
      );
    }
    return CodigoEnviado(destino: c['destino'] as String?);
  }

  @override
  Future<EliminacionCuenta> eliminarCuenta({required String codigo}) async {
    final idSms = _idSmsEliminacion;
    final datos = idSms != null
        ? {'firebase_id_token': await _idToken(idSms, codigo)}
        : {'codigo': codigo.trim()};
    final c = await _llamar(
      () => _api.post('/api/cuenta/eliminacion', data: datos),
    );
    _idSmsEliminacion = null;
    return _eliminacionDe(c['eliminacion']) ?? _sinFecha();
  }

  @override
  Future<EliminacionCuenta> conservarCuenta() async {
    final c = await _llamar(
      () => _api.post('/api/cuenta/eliminacion/cancelar'),
    );
    return _eliminacionDe(c['eliminacion']) ?? _sinFecha();
  }

  EliminacionCuenta _sinFecha() => EliminacionCuenta(
    estado: EstadoEliminacion.solicitada,
    solicitadaEn: _ahora(),
    ejecutarDesde: _ahora().add(const Duration(days: 7)),
  );

  static EliminacionCuenta? _eliminacionDe(Object? json) {
    if (json is! Map) return null;
    final solicitada = DateTime.tryParse('${json['solicitada_en']}');
    final desde = DateTime.tryParse('${json['ejecutar_desde']}');
    if (solicitada == null || desde == null) return null;
    return EliminacionCuenta(
      estado: EstadoEliminacion.deCodigo(json['estado']),
      solicitadaEn: solicitada,
      ejecutarDesde: desde,
    );
  }

  static List<ImpedimentoEliminacion> _impedimentosDe(Object? json) => [
    if (json is List)
      for (final m in json) ?ImpedimentoEliminacion.deCodigo(m),
  ];

  /// Ejecuta [llamada] y traduce cualquier fallo a una [CuentaFalla].
  Future<Map<String, dynamic>> _llamar(
    Future<Response<dynamic>> Function() llamada, {
    CanalCodigo? canal,
  }) async {
    try {
      final r = await llamada();
      final datos = r.data;
      return datos is Map ? Map<String, dynamic>.from(datos) : {};
    } on ApiExcepcionRed {
      throw const CuentaSinConexion();
    } on ApiExcepcionServidor catch (e) {
      throw traducirFalla(e, canal: canal);
    } on ApiExcepcionDesconocida {
      throw const CuentaErrorDesconocido();
    }
  }

  /// Contrato de errores de las rutas de cuenta, en un solo lugar.
  static CuentaFalla traducirFalla(
    ApiExcepcionServidor e, {
    CanalCodigo? canal,
  }) {
    final cuerpo = e.cuerpo is Map ? e.cuerpo as Map : const {};
    final codigo = cuerpo['codigo'];
    switch (e.codigo) {
      case 401:
        return const CuentaSesionVencida();
      case 404:
        return const CuentaVerificacionInexistente();
      case 403 when codigo == 'cuenta_en_eliminacion':
        return const CuentaEnEliminacion();
      case 409 when codigo == 'correo_en_uso':
        return const CuentaContactoEnUso(CanalCodigo.correo);
      case 409 when codigo == 'telefono_en_uso':
        return const CuentaContactoEnUso(CanalCodigo.sms);
      case 409 when codigo == 'correo_ya_verificado':
        return const CuentaCorreoYaVerificado();
      case 409 when codigo == 'telefono_ya_verificado':
        return const CuentaTelefonoYaVerificado();
      case 409 when codigo == 'eliminacion_bloqueada':
        return CuentaEliminacionBloqueada(_impedimentosDe(cuerpo['motivos']));
      case 422:
        return switch (codigo) {
          'codigo_invalido' => const CuentaCodigoInvalido(),
          // El ID token de Firebase no sirvió (vencido o de otro proyecto):
          // se reintenta; no es culpa del código escrito.
          'firebase_token_invalido' => const CuentaErrorDesconocido(),
          'sin_destino' => CuentaSinDestino(canal),
          _ => CuentaDatosInvalidos(
            mensaje: cuerpo['message'] as String?,
            porCampo: _errores(cuerpo['errors']),
          ),
        };
      case 429:
        return CuentaLimiteExcedido(espera: e.reintentarEn);
      case 503 when codigo == 'canal_no_disponible':
        return CuentaCanalNoDisponible(
          CanalCodigo.deCodigo(cuerpo['canal']) ?? canal,
        );
      default:
        return const CuentaErrorDesconocido();
    }
  }

  static Map<String, String> _errores(Object? json) {
    final salida = <String, String>{};
    if (json is Map) {
      json.forEach((campo, mensajes) {
        if (mensajes is List && mensajes.isNotEmpty) {
          salida['$campo'] = '${mensajes.first}';
        }
      });
    }
    return salida;
  }
}
