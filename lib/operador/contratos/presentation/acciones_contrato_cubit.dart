import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

/// Por qué no salió «Trabajo terminado».
enum FalloTerminar { sinConexion, noPermitido, rechazado }

class AccionesContratoEstado {
  const AccionesContratoEstado({
    this.rescindido = false,
    this.calificado = false,
    this.terminado = false,
    this.terminando = false,
    this.fallo,
  });

  /// El contrato quedó rescindido (la solicitud pasó a `cancelada`).
  final bool rescindido;

  /// Ya calificaste al cliente en esta sesión.
  final bool calificado;

  /// El servidor registró «Trabajo terminado» desde esta pantalla.
  final bool terminado;

  /// «Trabajo terminado» viaja al servidor.
  final bool terminando;
  final FalloTerminar? fallo;

  AccionesContratoEstado copiarCon({
    bool? rescindido,
    bool? calificado,
    bool? terminado,
    bool? terminando,
    FalloTerminar? Function()? fallo,
  }) => AccionesContratoEstado(
    rescindido: rescindido ?? this.rescindido,
    calificado: calificado ?? this.calificado,
    terminado: terminado ?? this.terminado,
    terminando: terminando ?? this.terminando,
    fallo: fallo == null ? this.fallo : fallo(),
  );
}

/// Las acciones del operador sobre un trabajo: marca «Trabajo terminado» en
/// el servidor (ADR 0061) y recuerda que la hoja de «Rescindir trabajo» o la
/// pantalla de calificar ya terminaron, para dejar de ofrecerlas.
class AccionesContratoCubit extends Cubit<AccionesContratoEstado> {
  AccionesContratoCubit(this.solicitudId)
    : super(const AccionesContratoEstado());

  final int solicitudId;

  /// Marca «Trabajo terminado» en línea; el estado dice si salió o por qué no.
  Future<void> terminar(ContratosRepositorio repositorio) async {
    if (state.terminando || state.terminado) return;
    emit(state.copiarCon(terminando: true, fallo: () => null));
    FalloTerminar? fallo;
    try {
      await repositorio.finalizar(solicitudId);
    } on SinConexion {
      fallo = FalloTerminar.sinConexion;
    } on OperacionRechazada catch (e) {
      fallo = e.motivo == 'estado_no_permite_finalizar'
          ? FalloTerminar.noPermitido
          : FalloTerminar.rechazado;
    }
    if (isClosed) return;
    emit(
      state.copiarCon(
        terminando: false,
        terminado: fallo == null,
        fallo: () => fallo,
      ),
    );
  }

  /// La hoja de «Rescindir trabajo» ya rescindió en el servidor.
  void rescisionConfirmada() {
    if (!state.rescindido) emit(state.copiarCon(rescindido: true));
  }

  /// El servidor confirmó la calificación al cliente (la hace su propia
  /// pantalla): el contrato deja de ofrecerla.
  void calificacionRegistrada() {
    if (!state.calificado) emit(state.copiarCon(calificado: true));
  }
}
