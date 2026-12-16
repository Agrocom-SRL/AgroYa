/// Seguridad de la cuenta que comparten los dos flavors: verificar el
/// teléfono, renovar la sesión y eliminar la cuenta. Todo es en línea y lo decide el servidor (ADR 0046 y 0047 de
/// `agroya-web`); la app muestra, envía y explica.
library;

/// Por dónde llega el código de 6 dígitos.
enum CanalCodigo {
  sms('sms'),
  correo('correo');

  const CanalCodigo(this.codigo);

  /// Valor del contrato (`canal`).
  final String codigo;

  static CanalCodigo? deCodigo(Object? codigo) {
    for (final c in values) {
      if (c.codigo == codigo) return c;
    }
    return null;
  }

  /// Canales que sirven para verificar el teléfono: el correo no prueba la
  /// posesión del teléfono.
  static const paraTelefono = [sms];
}

/// Desde qué app se escribe: el mismo teléfono puede estar en una cuenta de
/// cada tipo, así que el servidor lo necesita para recuperar la correcta.
enum AppCuenta {
  cliente('cliente'),
  proveedor('proveedor');

  const AppCuenta(this.codigo);
  final String codigo;
}

/// El servidor envió el código. [destino] ya viene enmascarado
/// (`+591 ••••• 45`); la app nunca conoce el número completo.
class CodigoEnviado {
  const CodigoEnviado({this.destino, this.codigoAutomatico});

  final String? destino;

  /// Android: el código que Play Services leyó del SMS de Firebase
  /// (autorrecuperación). Emite a lo más una vez; `null` si no aplica.
  final Stream<String>? codigoAutomatico;
}

/// Cómo se confirma la eliminación (`modo` de
/// `POST /api/cuenta/eliminacion/codigo`).
enum ModoConfirmacion {
  /// El servidor envió un código.
  codigo,

  /// La app envía el SMS con Firebase y confirma con el ID token (ADR 0050).
  firebase;

  static ModoConfirmacion deCodigo(Object? valor) =>
      valor == 'firebase' ? firebase : codigo;
}

/// Lo que dice la sesión sobre la seguridad de la cuenta.
class PerfilSeguridad {
  const PerfilSeguridad({
    required this.telefonoVerificado,
    this.telefono,
    this.correo,
    this.correoVerificado = false,
    this.expiraEn,
    this.fotoUrl,
  });

  final bool telefonoVerificado;

  /// Celular de la cuenta (E.164); `null` si no tiene.
  final String? telefono;

  /// Correo de la cuenta; `null` si no tiene.
  final String? correo;
  final bool correoVerificado;

  /// Cuándo caduca el token de este dispositivo; `null` si no caduca.
  final DateTime? expiraEn;
  final String? fotoUrl;
}

/// Qué impide hoy eliminar la cuenta (`409 eliminacion_bloqueada`).
enum ImpedimentoEliminacion {
  servicioEnCurso('servicio_en_curso'),
  reclamoAbierto('reclamo_abierto'),
  operadoresVinculados('operadores_vinculados');

  const ImpedimentoEliminacion(this.codigo);
  final String codigo;

  static ImpedimentoEliminacion? deCodigo(Object? codigo) {
    for (final i in values) {
      if (i.codigo == codigo) return i;
    }
    return null;
  }
}

enum EstadoEliminacion {
  /// Dentro de la gracia: se puede conservar la cuenta.
  solicitada,

  /// Vencida la gracia, algo la impide todavía y se reintenta cada día.
  pospuesta,
  cancelada,
  ejecutada;

  static EstadoEliminacion deCodigo(Object? codigo) => switch (codigo) {
    'pospuesta' => pospuesta,
    'cancelada' => cancelada,
    'ejecutada' => ejecutada,
    _ => solicitada,
  };
}

/// Una solicitud de eliminación de la cuenta.
class EliminacionCuenta {
  const EliminacionCuenta({
    required this.estado,
    required this.solicitadaEn,
    required this.ejecutarDesde,
  });

  final EstadoEliminacion estado;
  final DateTime solicitadaEn;

  /// Hasta esta fecha la persona puede arrepentirse.
  final DateTime ejecutarDesde;

  /// La cuenta sigue en gracia o pospuesta: la sesión es restringida.
  bool get vigente =>
      estado == EstadoEliminacion.solicitada ||
      estado == EstadoEliminacion.pospuesta;

  /// Días enteros que faltan para `ejecutarDesde` (0 si ya pasó).
  int diasRestantes(DateTime ahora) {
    final falta = ejecutarDesde.difference(ahora);
    if (falta.isNegative) return 0;
    return (falta.inHours / 24).ceil();
  }
}

/// `GET /api/cuenta/eliminacion`: la solicitud vigente (si hay) y lo que
/// impediría pedirla hoy.
class ConsultaEliminacion {
  const ConsultaEliminacion({this.eliminacion, this.impedimentos = const []});

  final EliminacionCuenta? eliminacion;
  final List<ImpedimentoEliminacion> impedimentos;

  bool get enGracia => eliminacion?.vigente ?? false;
  bool get bloqueada => impedimentos.isNotEmpty;
}

/// Por qué falló una operación de cuenta. Cada caso tiene su texto y su
/// salida en `textos_cuenta_seguridad.dart`.
sealed class CuentaFalla implements Exception {
  const CuentaFalla();
}

/// Sin red o el servidor no respondió; lo escrito se conserva.
final class CuentaSinConexion extends CuentaFalla {
  const CuentaSinConexion();
}

/// `422 codigo_invalido`: errado, vencido, usado o con los intentos agotados
/// (el servidor no los distingue).
final class CuentaCodigoInvalido extends CuentaFalla {
  const CuentaCodigoInvalido();
}

/// `422 sin_destino`: la cuenta no tiene teléfono o correo para ese canal.
final class CuentaSinDestino extends CuentaFalla {
  const CuentaSinDestino(this.canal);
  final CanalCodigo? canal;
}

/// `503 canal_no_disponible`: ese medio no está configurado en el servidor.
/// No es culpa de la persona; se ofrece otro canal.
final class CuentaCanalNoDisponible extends CuentaFalla {
  const CuentaCanalNoDisponible(this.canal);
  final CanalCodigo? canal;
}

/// `429`: demasiados intentos; reintentar tras [espera] (`Retry-After`).
final class CuentaLimiteExcedido extends CuentaFalla {
  const CuentaLimiteExcedido({this.espera});
  final Duration? espera;
}

/// `404` al sondear una verificación de teléfono: ya no existe (se limpian
/// las vencidas); la app la trata como vencida.
final class CuentaVerificacionInexistente extends CuentaFalla {
  const CuentaVerificacionInexistente();
}

/// `409 telefono_ya_verificado`.
final class CuentaTelefonoYaVerificado extends CuentaFalla {
  const CuentaTelefonoYaVerificado();
}

/// `409 correo_en_uso` o `telefono_en_uso`: ese contacto es de otra cuenta
/// del mismo tipo (el servidor no dice cuál).
final class CuentaContactoEnUso extends CuentaFalla {
  const CuentaContactoEnUso(this.canal);
  final CanalCodigo canal;
}

/// `409 correo_ya_verificado`: ese correo ya es el verificado de la cuenta.
final class CuentaCorreoYaVerificado extends CuentaFalla {
  const CuentaCorreoYaVerificado();
}

/// `409 eliminacion_bloqueada`.
final class CuentaEliminacionBloqueada extends CuentaFalla {
  const CuentaEliminacionBloqueada(this.motivos);
  final List<ImpedimentoEliminacion> motivos;
}

/// `422` con errores por campo (falta el `codigo`, por ejemplo).
final class CuentaDatosInvalidos extends CuentaFalla {
  const CuentaDatosInvalidos({this.mensaje, this.porCampo = const {}});
  final String? mensaje;
  final Map<String, String> porCampo;
}

/// `401`: el token venció o lo revocaron.
final class CuentaSesionVencida extends CuentaFalla {
  const CuentaSesionVencida();
}

/// `403 cuenta_en_eliminacion`: la sesión solo puede ver el estado, cancelar
/// y cerrar sesión.
final class CuentaEnEliminacion extends CuentaFalla {
  const CuentaEnEliminacion();
}

final class CuentaErrorDesconocido extends CuentaFalla {
  const CuentaErrorDesconocido();
}

/// Operaciones de seguridad de la cuenta. Las pantallas solo conocen esta
/// interfaz. Todas lanzan una [CuentaFalla].
abstract interface class CuentaSeguridadRepositorio {
  /// `POST /api/cuenta/telefono/verificacion` (solo SMS).
  Future<CodigoEnviado> pedirCodigoTelefono(CanalCodigo canal);

  /// `POST /api/cuenta/telefono/verificacion/confirmar`.
  Future<void> confirmarTelefono(String codigo);

  /// `POST /api/cuenta/correo/verificacion`: código al [correo] que la cuenta
  /// quiere agregar, cambiar o verificar.
  Future<CodigoEnviado> pedirCodigoCorreo(String correo);

  /// `POST /api/cuenta/correo/verificacion/confirmar`.
  Future<void> confirmarCorreo({
    required String correo,
    required String codigo,
  });

  /// Envía el SMS de Firebase a [telefono] (E.164) para agregar, cambiar o
  /// verificar el celular de la cuenta (ADR 0050).
  Future<CodigoEnviado> enviarSmsCelular(String telefono);

  /// Confirma [codigo] con Firebase y envía el ID token a
  /// `POST /api/cuenta/telefono/verificacion/firebase`.
  Future<void> confirmarCelular(String codigo);

  /// `GET /api/auth/sesion`: si el teléfono ya está verificado y cuándo
  /// caduca el token.
  Future<PerfilSeguridad> perfil();

  /// `POST /api/auth/renovar` cuando al token le quedan menos de [margen].
  /// Devuelve `true` si lo renovó. Nunca lanza: una falla de red se ignora y
  /// la sesión sigue con el token guardado.
  Future<bool> renovarSiCorresponde({
    Duration margen = const Duration(days: 7),
  });

  /// `GET /api/cuenta/eliminacion`.
  Future<ConsultaEliminacion> consultarEliminacion();

  /// `POST /api/cuenta/eliminacion/codigo`. Con `modo: firebase` el SMS lo
  /// envía la app con Firebase al celular de la cuenta.
  Future<CodigoEnviado> pedirCodigoEliminacion(CanalCodigo canal);

  /// `POST /api/cuenta/eliminacion` con el [codigo] de
  /// [pedirCodigoEliminacion] (o, en `modo: firebase`, con el ID token que
  /// Firebase da por ese código); las cuentas no tienen contraseña (ADR 0045).
  /// Si prospera, el servidor revoca todos los tokens: quien llama cierra la
  /// sesión local.
  Future<EliminacionCuenta> eliminarCuenta({required String codigo});

  /// `POST /api/cuenta/eliminacion/cancelar`: «Conservar mi cuenta».
  Future<EliminacionCuenta> conservarCuenta();
}

/// Renueva la sesión al desbloquear con biometría. Lo implementa
/// [CuentaSeguridadRepositorio].
typedef RenovadorSesion = Future<bool> Function();
