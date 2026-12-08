import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';

/// Una acción en línea del contrato (rescindir o calificar): en curso, con
/// su error si falló, y `hecha` cuando el servidor la confirmó.
class AccionContrato {
  const AccionContrato({
    this.enviando = false,
    this.hecha = false,
    this.mensaje,
    this.sinRed = false,
  });

  final bool enviando;
  final bool hecha;

  /// Qué salió mal, en español y con la salida clara.
  final String? mensaje;
  final bool sinRed;

  bool get fallo => mensaje != null;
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

/// Rescindir el contrato y calificar al cliente: llamadas en línea, sin
/// outbox. Cada fallo se traduce a un mensaje que dice qué hacer.
class AccionesContratoCubit extends Cubit<AccionesContratoEstado> {
  AccionesContratoCubit(this._repositorio, this.solicitudId, this._l10n)
    : super(const AccionesContratoEstado());

  final AccionesContratoRepositorio _repositorio;
  final int solicitudId;
  final AppLocalizations _l10n;

  /// Limpia el error de la rescisión al abrir de nuevo el diálogo.
  void reiniciarRescision() {
    if (!state.rescision.enviando && !state.rescision.hecha) {
      emit(AccionesContratoEstado(calificacion: state.calificacion));
    }
  }

  /// Limpia el error de la calificación al abrir de nuevo la hoja.
  void reiniciarCalificacion() {
    if (!state.calificacion.enviando && !state.calificacion.hecha) {
      emit(AccionesContratoEstado(rescision: state.rescision));
    }
  }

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

  Future<void> rescindir(String motivo) async {
    if (state.rescision.enviando || state.rescindido) return;
    emit(
      AccionesContratoEstado(
        rescision: const AccionContrato(enviando: true),
        calificacion: state.calificacion,
      ),
    );
    final resultado = await _ejecutar(
      () => _repositorio.rescindir(solicitudId, motivo: motivo),
    );
    if (isClosed) return;
    emit(
      AccionesContratoEstado(
        rescision: resultado,
        calificacion: state.calificacion,
      ),
    );
  }

  Future<void> calificar({
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  }) async {
    if (state.calificacion.enviando || state.calificado) return;
    emit(
      AccionesContratoEstado(
        rescision: state.rescision,
        calificacion: const AccionContrato(enviando: true),
      ),
    );
    final resultado = await _ejecutar(
      () => _repositorio.calificarCliente(
        solicitudId,
        estrellas: estrellas,
        etiquetas: etiquetas,
        comentario: comentario,
      ),
    );
    if (isClosed) return;
    emit(
      AccionesContratoEstado(
        rescision: state.rescision,
        calificacion: resultado,
      ),
    );
  }

  Future<AccionContrato> _ejecutar(Future<void> Function() accion) async {
    try {
      await accion();
      return const AccionContrato(hecha: true);
    } on SinConexion {
      return AccionContrato(mensaje: _l10n.contratoSinRed, sinRed: true);
    } on OperacionRechazada catch (e) {
      return AccionContrato(mensaje: _mensaje(e));
    }
  }

  String _mensaje(OperacionRechazada e) => switch (e.motivo) {
    'estado_no_permite_rescindir' => _l10n.contratoNoPermiteRescindir,
    _ => e.mensaje.isEmpty ? _l10n.contratoErrorGenerico : e.mensaje,
  };
}
