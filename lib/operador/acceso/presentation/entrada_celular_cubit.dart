import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/textos_cuenta_seguridad.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';

/// El ingreso del operador mientras no hay sesión. [mensaje] explica el
/// último fallo.
final class EntradaEstado {
  const EntradaEstado({
    this.mensaje,
    this.enviando = false,
    this.esperaSegundos = 0,
    this.sinConexion = false,
  });

  final String? mensaje;
  final bool enviando;

  /// El último intento falló por falta de red: el ingreso lo muestra como
  /// aviso de señal (no como error) y conserva lo escrito.
  final bool sinConexion;

  /// Segundos que faltan para poder reintentar tras un `429`.
  final int esperaSegundos;

  bool get enEspera => esperaSegundos > 0;
}

/// La entrada del operador con el celular verificado (ADR 0045): pide la
/// sesión, traduce sus fallas y lleva la espera de un `429`. Con la sesión
/// abierta avisa a la puerta común ([alEntrar]); qué ve la persona después
/// lo decide la puerta (ADR 0060, fase 1b).
class EntradaCelularCubit extends Cubit<EntradaEstado> {
  EntradaCelularCubit(
    this._acceso,
    this._l10n, {
    required this.alEntrar,
    bool sesionVencida = false,
    this.pasoEspera = const Duration(seconds: 1),
    this.esperaPorDefecto = const Duration(seconds: 60),
  }) : super(
         EntradaEstado(
           mensaje: sesionVencida
               ? _l10n.proveedorAccesoSesionVencioEntraNuevo
               : null,
         ),
       );

  final AppLocalizations _l10n;
  final AccesoOperador _acceso;

  /// La sesión quedó abierta.
  final ValueChanged<SesionProveedor> alEntrar;

  /// Cada cuánto baja un segundo la espera de un `429` (las pruebas lo acortan).
  final Duration pasoEspera;
  final Duration esperaPorDefecto;
  Timer? _reloj;

  /// Entra con el celular ya verificado (ADR 0045, etapa 2): `POST
  /// /api/sesion/por-celular` con el [token] de la verificación. Devuelve
  /// `true` si el número no tiene cuenta: la pantalla sigue al registro con
  /// el mismo token, que no se gastó. Qué falta y por qué falló lo dice el
  /// servidor.
  Future<bool> entrarConCelular(String token) async {
    emit(const EntradaEstado(enviando: true));
    final resultado = await _acceso.entrarConCelular(
      TokenDeVerificacion(token),
    );
    if (isClosed) return false;
    switch (resultado) {
      case EntradaConCelularAbierta(:final sesion):
        emit(const EntradaEstado());
        alEntrar(sesion);
        return false;
      case EntradaConCelularSinCuenta():
        emit(const EntradaEstado());
        return true;
      case EntradaConCelularFallida(:final motivo, :final esperaSegundos):
        if (motivo == MotivoFallaEntradaConCelular.demasiadosIntentos) {
          _esperar(esperaSegundos ?? esperaPorDefecto.inSeconds);
          return false;
        }
        emit(
          EntradaEstado(
            mensaje: _mensajeEntrada(motivo),
            sinConexion: motivo == MotivoFallaEntradaConCelular.sinConexion,
          ),
        );
        return false;
    }
  }

  void _esperar(int segundos) {
    _reloj?.cancel();
    EntradaEstado conEspera(int resto) => EntradaEstado(
      esperaSegundos: resto,
      mensaje: _l10n.cuentaDemasiadosIntentosEn(
        TextosCuentaSeguridad.espera(resto),
      ),
    );
    emit(conEspera(segundos));
    _reloj = Timer.periodic(pasoEspera, (t) {
      if (isClosed) return t.cancel();
      final resto = state.esperaSegundos - 1;
      if (resto <= 0) {
        t.cancel();
        emit(const EntradaEstado());
      } else {
        emit(conEspera(resto));
      }
    });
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
    return super.close();
  }
}
