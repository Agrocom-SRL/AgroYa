import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/moderacion.dart';

/// Cómo terminó una operación de moderación. La pantalla lo traduce a un
/// texto; el servidor decide qué se puede hacer y la app no replica reglas.
enum ResultadoModeracion {
  ok,
  sinConexion,

  /// `409 chat_cerrado`: el chat ya no admite la operación; hay que refrescar.
  chatCerrado,

  /// `422 mensaje_no_reportable`.
  mensajeNoReportable,

  /// `422 consentimiento_requerido`.
  consentimientoRequerido,

  /// `422 motivo_de_reporte_invalido`.
  motivoInvalido,

  /// `429`: demasiados intentos.
  limite,

  /// `404`: lo que se quería ya no existe o no es de esta cuenta.
  noEncontrado,
  otro,
}

/// Traduce lo que lanza un repositorio de moderación a un [ResultadoModeracion].
ResultadoModeracion resultadoDeFalla(Object error) {
  if (error is SinConexion) return ResultadoModeracion.sinConexion;
  if (error is OperacionRechazada) {
    if (error.motivo == 'chat_cerrado') return ResultadoModeracion.chatCerrado;
    return switch (error.motivo) {
      'mensaje_no_reportable' => ResultadoModeracion.mensajeNoReportable,
      'consentimiento_requerido' => ResultadoModeracion.consentimientoRequerido,
      'motivo_de_reporte_invalido' => ResultadoModeracion.motivoInvalido,
      _ => switch (error.codigo) {
        429 => ResultadoModeracion.limite,
        404 => ResultadoModeracion.noEncontrado,
        _ => ResultadoModeracion.otro,
      },
    };
  }
  return ResultadoModeracion.otro;
}

class ModeracionChatEstado {
  const ModeracionChatEstado({this.ocupado = false});

  /// Hay una operación en curso: los botones esperan.
  final bool ocupado;
}

/// Reportar y bloquear desde el chat de una solicitud. Cada método devuelve
/// cómo terminó; si salió bien, el chat vuelve a leer su estado (lo decide el
/// servidor con `puede_reportar`, `puede_bloquear` y `solo_lectura`).
class ModeracionChatCubit extends Cubit<ModeracionChatEstado> {
  ModeracionChatCubit(this._repositorio, this.solicitudId)
    : super(const ModeracionChatEstado());

  final ModeracionRepositorio _repositorio;
  final int solicitudId;

  Future<ResultadoModeracion> reportarMensaje(
    int mensajeId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) => _ejecutar(
    () => _repositorio.reportarMensaje(
      mensajeId,
      motivo: motivo,
      detalle: detalle,
      consentimiento: consentimiento,
    ),
  );

  Future<ResultadoModeracion> reportarConversacion({
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) => _ejecutar(
    () => _repositorio.reportarConversacion(
      solicitudId,
      motivo: motivo,
      detalle: detalle,
      consentimiento: consentimiento,
    ),
  );

  Future<ResultadoModeracion> bloquear() =>
      _ejecutar(() => _repositorio.bloquear(solicitudId));

  Future<ResultadoModeracion> desbloquear(int bloqueoId) =>
      _ejecutar(() => _repositorio.desbloquear(bloqueoId));

  Future<ResultadoModeracion> _ejecutar(Future<void> Function() accion) async {
    if (state.ocupado) return ResultadoModeracion.otro;
    emit(const ModeracionChatEstado(ocupado: true));
    try {
      await accion();
      return ResultadoModeracion.ok;
    } on Object catch (e) {
      return resultadoDeFalla(e);
    } finally {
      if (!isClosed) emit(const ModeracionChatEstado());
    }
  }
}
