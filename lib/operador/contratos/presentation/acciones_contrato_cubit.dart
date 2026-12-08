import 'package:flutter_bloc/flutter_bloc.dart';

/// Una acción en línea del contrato: `hecha` cuando el servidor la confirmó.
class AccionContrato {
  const AccionContrato({this.hecha = false});

  final bool hecha;
}

class AccionesContratoEstado {
  const AccionesContratoEstado({
    this.rescision = const AccionContrato(),
    this.calificacion = const AccionContrato(),
  });

  final AccionContrato rescision;
  final AccionContrato calificacion;

  /// El contrato quedó rescindido (la solicitud pasó a `cancelada`).
  bool get rescindido => rescision.hecha;

  /// Ya calificaste al cliente en esta sesión.
  bool get calificado => calificacion.hecha;
}

/// Recuerda en la pantalla del contrato que la hoja de «Rescindir trabajo» o
/// la pantalla de calificar ya terminaron con el servidor, para que el
/// contrato deje de ofrecerlas. Las llamadas las hacen esas pantallas.
class AccionesContratoCubit extends Cubit<AccionesContratoEstado> {
  AccionesContratoCubit(this.solicitudId)
    : super(const AccionesContratoEstado());

  final int solicitudId;

  /// La hoja de «Rescindir trabajo» ya rescindió en el servidor.
  void rescisionConfirmada() {
    if (state.rescindido) return;
    emit(
      AccionesContratoEstado(
        rescision: const AccionContrato(hecha: true),
        calificacion: state.calificacion,
      ),
    );
  }

  /// El servidor confirmó la calificación al cliente (la hace su propia
  /// pantalla): el contrato deja de ofrecerla.
  void calificacionRegistrada() {
    if (state.calificado) return;
    emit(
      AccionesContratoEstado(
        rescision: state.rescision,
        calificacion: const AccionContrato(hecha: true),
      ),
    );
  }
}
