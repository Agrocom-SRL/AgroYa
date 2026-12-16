import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/textos_cuenta_seguridad.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';

sealed class AccesoEstado {
  const AccesoEstado();
}

/// Revisando si hay una sesión guardada.
final class AccesoVerificando extends AccesoEstado {
  const AccesoVerificando();
}

/// Nadie dentro: se muestra el ingreso. [mensaje] explica el último fallo.
final class AccesoSinSesion extends AccesoEstado {
  const AccesoSinSesion({
    this.mensaje,
    this.enviando = false,
    this.sesionVencida = false,
    this.esperaSegundos = 0,
    this.sinConexion = false,
  });

  final String? mensaje;
  final bool enviando;
  final bool sesionVencida;

  /// El último intento falló por falta de red: el ingreso lo muestra como
  /// aviso de señal (no como error) y conserva lo escrito.
  final bool sinConexion;

  /// Segundos que faltan para poder reintentar tras un `429`.
  final int esperaSegundos;

  bool get enEspera => esperaSegundos > 0;
}

/// Hay sesión guardada y el bloqueo biométrico está activo: no se lee el token
/// hasta reconocer a la persona (ADR 0026).
final class AccesoBloqueado extends AccesoEstado {
  const AccesoBloqueado({this.desbloqueando = false});

  final bool desbloqueando;
}

/// La cuenta está en los 7 días de gracia de su eliminación: la sesión solo
/// permite conservarla o cerrar sesión.
final class AccesoEnEliminacion extends AccesoEstado {
  const AccesoEnEliminacion(this.sesion);

  final SesionProveedor sesion;
}

/// Hay sesión guardada pero no se pudo leer (sin red al abrir): no se pide
/// ingreso; la pantalla ofrece reintentar (ADR 0049).
final class AccesoSinSenal extends AccesoEstado {
  const AccesoSinSenal({this.reintentando = false});

  final bool reintentando;
}

final class AccesoDentro extends AccesoEstado {
  const AccesoDentro(this.sesion);

  final SesionProveedor sesion;
}

/// La puerta de la app real: decide entre el ingreso y la superficie del
/// proveedor según haya o no una sesión válida.
class AccesoCubit extends Cubit<AccesoEstado> {
  AccesoCubit(
    this._acceso,
    this._l10n, {
    Stream<void>? sesionExpirada,
    BloqueoBiometrico? bloqueo,
    RenovadorSesion? renovarSesion,
    this.pasoEspera = const Duration(seconds: 1),
    this.esperaPorDefecto = const Duration(seconds: 60),
  }) : _bloqueo = bloqueo,
       _renovarSesion = renovarSesion,
       super(const AccesoVerificando()) {
    _sub = sesionExpirada?.listen((_) {
      if (state is AccesoDentro) {
        _bloqueo?.olvidar();
        emit(
          AccesoSinSesion(
            sesionVencida: true,
            mensaje: _l10n.proveedorAccesoSesionVencioEntraNuevo,
          ),
        );
      }
    });
  }

  final AppLocalizations _l10n;
  final AccesoProveedorRepositorio _acceso;
  final BloqueoBiometrico? _bloqueo;

  /// `POST /api/auth/renovar` cuando al token le quedan pocos días; se pide
  /// solo tras reconocer a la persona con la biometría.
  final RenovadorSesion? _renovarSesion;

  /// Cada cuánto baja un segundo la espera de un `429` (las pruebas lo acortan).
  final Duration pasoEspera;
  final Duration esperaPorDefecto;
  StreamSubscription<void>? _sub;
  Timer? _reloj;

  Future<void> iniciar() async {
    final bloqueo = _bloqueo;
    if (bloqueo != null && await bloqueo.activo()) {
      emit(const AccesoBloqueado());
      await desbloquear();
      return;
    }
    await _leerSesion();
  }

  /// Pide huella o rostro y, solo si coinciden, lee la sesión guardada. Si
  /// cancela, queda bloqueado y puede reintentar; si ya no hay biometría en el
  /// teléfono, pasa a la entrada con el celular.
  Future<void> desbloquear() async {
    final bloqueo = _bloqueo;
    if (bloqueo == null) return _leerSesion();
    emit(const AccesoBloqueado(desbloqueando: true));
    final resultado = await bloqueo.desbloquear(
      motivo: _l10n.biometriaMotivoDesbloqueo,
    );
    if (isClosed) return;
    switch (resultado) {
      case ResultadoDesbloqueo.noAplica:
        await _leerSesion();
      case ResultadoDesbloqueo.desbloqueado:
        // La biometría nunca llega al servidor: reutiliza el token guardado
        // y, si le quedan pocos días, lo renueva. Una falla no impide entrar.
        try {
          await _renovarSesion?.call();
        } on Object {
          // La sesión sigue con el token guardado.
        }
        if (isClosed) return;
        await _leerSesion();
      case ResultadoDesbloqueo.cancelado:
        emit(const AccesoBloqueado());
      case ResultadoDesbloqueo.entrarConCelular:
        await entrarConCelularTrasBloqueo(
          mensaje: _l10n.biometriaEntraConCelular,
        );
    }
  }

  /// Sale del bloqueo por la entrada normal: cierra la sesión guardada
  /// (revoca el dispositivo si hay red) y pide el celular.
  Future<void> entrarConCelularTrasBloqueo({String? mensaje}) async {
    await salir();
    if (!isClosed && mensaje != null) emit(AccesoSinSesion(mensaje: mensaje));
  }

  Future<void> _leerSesion() async {
    try {
      final sesion = await _acceso.sesionActual();
      if (isClosed) return;
      emit(
        sesion == null
            ? const AccesoSinSesion()
            : sesion.enEliminacion
            ? AccesoEnEliminacion(sesion)
            : AccesoDentro(sesion),
      );
    } on Object {
      // Sin red al abrir: hay un token guardado, pero no se puede validar. La
      // sesión sigue abierta (solo un `401` la cierra): «Sin señal» con
      // reintento, sin pedir ingreso.
      if (!isClosed) emit(const AccesoSinSenal());
    }
  }

  /// «Reintentar» de [AccesoSinSenal]: vuelve a leer la sesión guardada.
  Future<void> reintentarSesion() async {
    if (state is! AccesoSinSenal) return;
    emit(const AccesoSinSenal(reintentando: true));
    await _leerSesion();
  }

  /// Entra con el celular ya verificado (ADR 0045, etapa 2): `POST
  /// /api/sesion/por-celular` con el [token] de la verificación. Devuelve
  /// `true` si el número no tiene cuenta: la pantalla sigue al registro con
  /// el mismo token, que no se gastó. Qué falta y por qué falló lo dice el
  /// servidor.
  Future<bool> entrarConCelular(String token) async {
    emit(const AccesoSinSesion(enviando: true));
    final resultado = await _acceso.entrarConCelular(
      TokenDeVerificacion(token),
    );
    if (isClosed) return false;
    switch (resultado) {
      case EntradaConCelularAbierta(:final sesion):
        emit(
          sesion.enEliminacion
              ? AccesoEnEliminacion(sesion)
              : AccesoDentro(sesion),
        );
        return false;
      case EntradaConCelularSinCuenta():
        emit(const AccesoSinSesion());
        return true;
      case EntradaConCelularFallida(:final motivo, :final esperaSegundos):
        if (motivo == MotivoFallaEntradaConCelular.demasiadosIntentos) {
          _esperar(esperaSegundos ?? esperaPorDefecto.inSeconds);
          return false;
        }
        emit(
          AccesoSinSesion(
            mensaje: _mensajeEntrada(motivo),
            sinConexion: motivo == MotivoFallaEntradaConCelular.sinConexion,
          ),
        );
        return false;
    }
  }

  void _esperar(int segundos) {
    _reloj?.cancel();
    AccesoSinSesion conEspera(int resto) => AccesoSinSesion(
      esperaSegundos: resto,
      mensaje: _l10n.cuentaDemasiadosIntentosEn(
        TextosCuentaSeguridad.espera(resto),
      ),
    );
    emit(conEspera(segundos));
    _reloj = Timer.periodic(pasoEspera, (t) {
      final actual = state;
      if (isClosed || actual is! AccesoSinSesion) return t.cancel();
      final resto = actual.esperaSegundos - 1;
      if (resto <= 0) {
        t.cancel();
        emit(const AccesoSinSesion());
      } else {
        emit(conEspera(resto));
      }
    });
  }

  /// «Conservar mi cuenta» funcionó: se vuelve a leer la sesión, ya sin
  /// restricción.
  Future<void> cuentaConservada() => _leerSesion();

  /// Después del alta, la sesión ya quedó iniciada.
  Future<void> alRegistrarse() => iniciar();

  Future<void> salir() async {
    await _bloqueo?.olvidar();
    await _acceso.cerrarSesion();
    if (!isClosed) emit(const AccesoSinSesion());
  }

  String _mensajeEntrada(MotivoFallaEntradaConCelular motivo) =>
      switch (motivo) {
        MotivoFallaEntradaConCelular.tokenInvalido =>
          _l10n.proveedorEntradaVerificacionVencida,
        MotivoFallaEntradaConCelular.cuentaDeshabilitada =>
          _l10n.proveedorEntradaCuentaDeshabilitada,
        MotivoFallaEntradaConCelular.telefonoEnConflicto =>
          _l10n.proveedorEntradaTelefonoEnConflicto,
        MotivoFallaEntradaConCelular.cuentaAjena =>
          _l10n.proveedorAccesoEstaCuentaEstaApp,
        MotivoFallaEntradaConCelular.noDisponible =>
          _l10n.proveedorEntradaNoDisponible,
        MotivoFallaEntradaConCelular.sinConexion =>
          _l10n.proveedorAccesoSinConexionNecesitasSenal,
        MotivoFallaEntradaConCelular.demasiadosIntentos =>
          _l10n.cuentaDemasiadosIntentosBreve,
        MotivoFallaEntradaConCelular.desconocido =>
          _l10n.proveedorAccesoPudimosEntrarIntentaNuevo,
      };

  @override
  Future<void> close() {
    _reloj?.cancel();
    _sub?.cancel();
    return super.close();
  }
}
