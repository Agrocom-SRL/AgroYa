import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart'
    show describirFalla;
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Qué guardó el envío: sirve para el mensaje de éxito.
enum ResultadoGestionDron { registrado, guardado, reenviado }

class DronGestionEstado {
  const DronGestionEstado({
    this.enviando = false,
    this.mensaje,
    this.erroresPorCampo = const {},
    this.resultado,
    this.registrado,
  });

  final bool enviando;

  /// Error general del envío (sin red, `409`, `403`...).
  final String? mensaje;

  /// Mensajes por campo de un `422` (`marca`, `capacidad_tanque_l`...).
  final Map<String, String> erroresPorCampo;
  final ResultadoGestionDron? resultado;

  /// El dron recién creado, al que ya se le pueden subir fotos.
  final Dron? registrado;

  bool get terminado => resultado != null;
}

/// Registrar un dron, o corregir los datos de uno `pendiente` o `rechazado`.
/// Las fotos van aparte (`FotosDronCubit`): el dron se crea primero y nunca
/// las espera (ADR 0063). Cada paso (datos, reenvío) se hace una sola vez: si
/// la red se corta a medias, reintentar retoma desde ahí.
class DronGestionCubit extends Cubit<DronGestionEstado> {
  DronGestionCubit(this._repositorio, this._l10n, {this.dron})
    : super(const DronGestionEstado());

  final DronesRepositorio _repositorio;
  final AppLocalizations _l10n;

  /// El dron que se corrige; `null` al registrar uno nuevo.
  final Dron? dron;

  var _datosGuardados = false;

  /// Un dron rechazado se corrige y se devuelve a revisión.
  bool get reenvia => dron?.aprobacion == EstadoAprobacion.rechazado;

  Future<void> enviar(DatosDron datos) async {
    if (state.enviando || state.terminado) return;
    emit(const DronGestionEstado(enviando: true));
    try {
      final d = dron;
      if (d == null) {
        final registrado = await _repositorio.registrar(datos);
        if (isClosed) return;
        emit(
          DronGestionEstado(
            resultado: ResultadoGestionDron.registrado,
            registrado: registrado,
          ),
        );
        return;
      }
      if (!_datosGuardados) {
        await _repositorio.actualizar(d.id, datos);
        _datosGuardados = true;
      }
      if (reenvia) await _repositorio.reenviar(d.id);
      if (isClosed) return;
      emit(
        DronGestionEstado(
          resultado: reenvia
              ? ResultadoGestionDron.reenviado
              : ResultadoGestionDron.guardado,
        ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      // Los mensajes por campo solo valen para el paso de los datos.
      final porCampo =
          !_datosGuardados && e is OperacionRechazada && e.codigo == 422
          ? e.errores
          : const <String, String>{};
      emit(
        DronGestionEstado(
          erroresPorCampo: porCampo,
          mensaje: porCampo.isEmpty
              ? describirFalla(
                  e,
                  l10n: _l10n,
                  porDefecto: _l10n.proveedorDronNoPudimosGuardar,
                ).mensaje
              : null,
        ),
      );
    }
  }
}
