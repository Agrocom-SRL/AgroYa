/// Seguridad de la cuenta que comparten los dos flavors: verificar el
/// correo, renovar la sesión y eliminar la cuenta. El celular es solo un dato
/// de contacto: no se verifica (ADR 0089 de `agroya-web`). Todo es en línea y lo decide el servidor (ADR 0046 y 0047 de
/// `agroya-web`); la app muestra, envía y explica.
library;

/// Por dónde llega el código de 6 dígitos: solo el correo (el SMS se retiró,
/// ADR 0089 de `agroya-web`).
enum CanalCodigo {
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
/// (`a•••@correo.com`); la app nunca conoce el destino completo.
class CodigoEnviado {
  const CodigoEnviado({this.destino});

  final String? destino;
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

/// Por qué no se puede eliminar la cuenta hoy (`pendientes[].motivo`).
enum MotivoPendiente {
  servicioEnCurso('servicio_en_curso'),
  reclamoPropioAbierto('reclamo_propio_abierto'),
  reclamoDeContraparteAbierto('reclamo_de_contraparte_abierto'),
  operadoresVinculados('operadores_vinculados');

  const MotivoPendiente(this.codigo);
  final String codigo;

  static MotivoPendiente? deCodigo(Object? codigo) {
    for (final m in values) {
      if (m.codigo == codigo) return m;
    }
    return null;
  }
}

/// Qué resuelve un pendiente (`pendientes[].accion`, ADR 0099 §D de
/// `agroya-web`). Solo [darDeBajaTrabajos] tiene una acción propia en la
/// API desde esta pantalla; las demás se explican.
enum AccionPendiente {
  darDeBajaTrabajos('dar_de_baja_trabajos'),
  finalizarORescindirServicio('finalizar_o_rescindir_servicio'),
  retirarReclamo('retirar_reclamo'),
  esperarReclamo('esperar_reclamo'),
  pedirCambioDeEncargado('pedir_cambio_de_encargado');

  const AccionPendiente(this.codigo);
  final String codigo;

  static AccionPendiente? deCodigo(Object? codigo) {
    for (final a in values) {
      if (a.codigo == codigo) return a;
    }
    return null;
  }
}

/// Un impedimento para eliminar la cuenta con la acción que lo resuelve
/// (`PendienteDeEliminacion` del contrato).
class PendienteEliminacion {
  const PendienteEliminacion({required this.motivo, required this.accion});

  final MotivoPendiente motivo;

  /// `null` si el servidor envía una acción que esta versión no conoce: se
  /// muestra el motivo sin botón.
  final AccionPendiente? accion;

  /// Lee `pendientes` del cuerpo de `GET /api/cuenta/eliminacion` o del
  /// `409 eliminacion_bloqueada`. Descarta los motivos desconocidos.
  static List<PendienteEliminacion> listaDe(Object? json) => [
    if (json is List)
      for (final p in json)
        if (p is Map && MotivoPendiente.deCodigo(p['motivo']) != null)
          PendienteEliminacion(
            motivo: MotivoPendiente.deCodigo(p['motivo'])!,
            accion: AccionPendiente.deCodigo(p['accion']),
          ),
  ];

  @override
  bool operator ==(Object other) =>
      other is PendienteEliminacion &&
      other.motivo == motivo &&
      other.accion == accion;

  @override
  int get hashCode => Object.hash(motivo, accion);
}

/// `GET /api/cuenta/trabajos-en-curso/baja`: la consecuencia sumada de
/// «Dar de baja todos mis trabajos», antes de confirmar.
class VistaPreviaBaja {
  const VistaPreviaBaja({
    required this.trabajos,
    required this.puntos,
    required this.peso,
  });

  factory VistaPreviaBaja.deJson(Map<String, dynamic> json) => VistaPreviaBaja(
    trabajos: (json['trabajos'] as num?)?.toInt() ?? 0,
    puntos: (json['puntos'] as num?)?.toInt() ?? 0,
    peso: (json['peso'] as num?)?.toInt() ?? 0,
  );

  /// Trabajos adjudicados o en ejecución que se darían de baja.
  final int trabajos;

  /// Puntos de reincidencia que sumaría si quedan firmes (ADR 0058).
  final int puntos;

  /// Calificaciones de 1 estrella que sumaría si quedan firmes.
  final int peso;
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
/// impediría pedirla hoy, con la acción que lo resuelve.
class ConsultaEliminacion {
  const ConsultaEliminacion({this.eliminacion, this.pendientes = const []});

  final EliminacionCuenta? eliminacion;
  final List<PendienteEliminacion> pendientes;

  bool get enGracia => eliminacion?.vigente ?? false;
  bool get bloqueada => pendientes.isNotEmpty;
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

/// `409 eliminacion_bloqueada`: trae la misma lista de `pendientes` que
/// `GET /api/cuenta/eliminacion`.
final class CuentaEliminacionBloqueada extends CuentaFalla {
  const CuentaEliminacionBloqueada(this.pendientes);
  final List<PendienteEliminacion> pendientes;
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
  /// `POST /api/cuenta/correo/verificacion`: código al [correo] que la cuenta
  /// quiere agregar, cambiar o verificar.
  Future<CodigoEnviado> pedirCodigoCorreo(String correo);

  /// `POST /api/cuenta/correo/verificacion/confirmar`.
  Future<void> confirmarCorreo({
    required String correo,
    required String codigo,
  });

  /// `GET /api/auth/sesion`: el celular de contacto, el correo y su
  /// verificación, y cuándo caduca el token.
  Future<PerfilSeguridad> perfil();

  /// `POST /api/auth/renovar` cuando al token le quedan menos de [margen].
  /// Devuelve `true` si lo renovó. Nunca lanza: una falla de red se ignora y
  /// la sesión sigue con el token guardado.
  Future<bool> renovarSiCorresponde({
    Duration margen = const Duration(days: 7),
  });

  /// `GET /api/cuenta/eliminacion`.
  Future<ConsultaEliminacion> consultarEliminacion();

  /// `POST /api/cuenta/eliminacion/codigo` (`canal: correo`): el código va
  /// al correo verificado de la cuenta.
  Future<CodigoEnviado> pedirCodigoEliminacion(CanalCodigo canal);

  /// `POST /api/cuenta/eliminacion` con el [codigo] de
  /// [pedirCodigoEliminacion]; las cuentas no tienen contraseña (ADR 0045).
  /// Si prospera, el servidor revoca todos los tokens: quien llama cierra la
  /// sesión local.
  Future<EliminacionCuenta> eliminarCuenta({required String codigo});

  /// `POST /api/cuenta/eliminacion/cancelar`: «Conservar mi cuenta».
  Future<EliminacionCuenta> conservarCuenta();

  /// `GET /api/cuenta/trabajos-en-curso/baja`: solo lee, no registra nada.
  Future<VistaPreviaBaja> vistaPreviaBajaTrabajos();

  /// `POST /api/cuenta/trabajos-en-curso/baja` con un [motivo] común (10 a
  /// 500 caracteres). Todo o nada: devuelve los ids dados de baja (vacío si
  /// no había ninguno).
  Future<List<int>> darDeBajaTrabajos({required String motivo});
}

/// Renueva la sesión al abrir la app con sesión guardada. Lo implementa
/// [CuentaSeguridadRepositorio].
typedef RenovadorSesion = Future<bool> Function();
