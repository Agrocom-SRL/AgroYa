import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';

/// Por qué no se guardó la edición, según lo que respondió el servidor. La
/// app no decide nada: traduce el código a una salida clara.
enum FalloEdicion {
  sinConexion,

  /// `409 estado_no_permite_edicion`: ya se adjudicó o terminó.
  noPermitida,

  /// `404`: la solicitud (o el terreno) ya no existe o no es del cliente.
  noEncontrada,

  /// `403`: la cuenta no puede gestionar solicitudes.
  cuentaNoAprobada,

  /// `422`: un valor no cumple las reglas; [EditarSolicitudEstado.mensaje]
  /// trae lo que dijo el servidor.
  regla,
  rechazada,

  /// `403 cuenta_restringida`: con lo que dijo el servidor y salida.
  bloqueada,
}

FalloEdicion falloDeEditar(Object error) {
  if (error is SinConexion) return FalloEdicion.sinConexion;
  if (error is! OperacionRechazada) return FalloEdicion.rechazada;
  if (esBloqueoDeCuenta(error.motivo)) return FalloEdicion.bloqueada;
  return switch (error.codigo) {
    409 => FalloEdicion.noPermitida,
    404 => FalloEdicion.noEncontrada,
    403 => FalloEdicion.cuentaNoAprobada,
    422 => FalloEdicion.regla,
    _ => FalloEdicion.rechazada,
  };
}

class EditarSolicitudEstado {
  const EditarSolicitudEstado({
    this.enviando = false,
    this.fallo,
    this.mensaje,
    this.editada,
    this.ofertasAnuladas = false,
  });

  final bool enviando;
  final FalloEdicion? fallo;
  final String? mensaje;

  /// La solicitud como quedó en el servidor; no nula cuando se guardó.
  final Solicitud? editada;

  /// El cambio cerró las ofertas vigentes y el servidor avisó a sus
  /// operadores: la solicitud tenía ofertas y volvió a «abierta».
  final bool ofertasAnuladas;
}

/// Guarda los cambios de una solicitud (`PATCH /api/solicitudes/{id}`).
class EditarSolicitudCubit extends Cubit<EditarSolicitudEstado> {
  EditarSolicitudCubit(this._repositorio, this.solicitud)
    : super(const EditarSolicitudEstado());

  final SolicitudesRepositorio _repositorio;
  final Solicitud solicitud;

  Future<void> guardar(CambiosSolicitud cambios) async {
    if (state.enviando) return;
    emit(const EditarSolicitudEstado(enviando: true));
    try {
      final nueva = await _repositorio.editar(solicitud.id, cambios);
      if (isClosed) return;
      emit(
        EditarSolicitudEstado(
          editada: nueva,
          ofertasAnuladas:
              solicitud.estado == EstadoSolicitud.conOfertas &&
              nueva.estado == EstadoSolicitud.abierta,
        ),
      );
    } on FallaMarketplace catch (e) {
      if (isClosed) return;
      emit(
        EditarSolicitudEstado(
          fallo: falloDeEditar(e),
          mensaje: e is OperacionRechazada ? e.mensaje : null,
        ),
      );
    }
  }
}
