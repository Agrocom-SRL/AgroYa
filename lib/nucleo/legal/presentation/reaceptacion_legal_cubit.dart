import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/legal.dart';

enum FaseReaceptacion { verificando, alDia, pendiente, aceptando }

/// Estado de la re-aceptación de los documentos legales (ADR 0042).
class EstadoReaceptacion {
  const EstadoReaceptacion({
    this.fase = FaseReaceptacion.verificando,
    this.pendiente,
    this.cambiaron = false,
    this.falla,
  });

  final FaseReaceptacion fase;

  /// Lo que el servidor dice que falta aceptar.
  final LegalPendiente? pendiente;

  /// Los textos cambiaron mientras la persona leía: se muestran los nuevos.
  final bool cambiaron;

  /// Por qué falló el último intento de aceptar.
  final MotivoFalloLegal? falla;

  bool get bloquea =>
      fase == FaseReaceptacion.pendiente || fase == FaseReaceptacion.aceptando;

  @override
  bool operator ==(Object other) =>
      other is EstadoReaceptacion &&
      other.fase == fase &&
      other.pendiente == pendiente &&
      other.cambiaron == cambiaron &&
      other.falla == falla;

  @override
  int get hashCode => Object.hash(fase, pendiente, cambiaron, falla);
}

/// Pregunta al servidor qué falta aceptar y envía la aceptación. No compara
/// versiones: el servidor decide qué está pendiente y si lo enviado vale.
///
/// Si no se puede verificar (sin red, error), la persona pasa: la sesión
/// acaba de resolverse y el servidor vuelve a decir lo pendiente en la
/// siguiente verificación (al volver a primer plano).
class ReaceptacionLegalCubit extends Cubit<EstadoReaceptacion> {
  ReaceptacionLegalCubit(this._repositorio) : super(const EstadoReaceptacion());

  final ReaceptacionLegalRepositorio _repositorio;

  /// Lee lo pendiente. Con [silencioso] no vuelve a «verificando» ni quita
  /// una pantalla ya abierta.
  Future<void> verificar({bool silencioso = false}) async {
    if (state.fase == FaseReaceptacion.aceptando) return;
    if (!silencioso) emit(const EstadoReaceptacion());
    try {
      final pendiente = await _repositorio.pendiente();
      if (isClosed || state.fase == FaseReaceptacion.aceptando) return;
      emit(_segunPendiente(pendiente));
    } on Object {
      if (isClosed) return;
      if (state.fase == FaseReaceptacion.verificando) {
        emit(const EstadoReaceptacion(fase: FaseReaceptacion.alDia));
      }
    }
  }

  Future<void> aceptar() async {
    final pendiente = state.pendiente;
    if (pendiente == null || state.fase == FaseReaceptacion.aceptando) return;
    emit(
      EstadoReaceptacion(
        fase: FaseReaceptacion.aceptando,
        pendiente: pendiente,
        cambiaron: state.cambiaron,
      ),
    );
    try {
      await _repositorio.aceptar(pendiente);
      if (isClosed) return;
      emit(const EstadoReaceptacion(fase: FaseReaceptacion.alDia));
    } on VersionLegalDesactualizada {
      if (isClosed) return;
      await _refrescar();
    } on LegalExcepcion catch (e) {
      if (isClosed) return;
      if (e.motivo == MotivoFalloLegal.cuentaEnEliminacion) {
        // La cuenta en eliminación tiene su propio flujo: no es de aquí.
        emit(const EstadoReaceptacion(fase: FaseReaceptacion.alDia));
        return;
      }
      _fallar(pendiente, e.motivo);
    } on Object {
      if (isClosed) return;
      _fallar(pendiente, MotivoFalloLegal.desconocido);
    }
  }

  /// Tras un `422 version_legal_desactualizada`: vuelve a pedir lo pendiente
  /// y muestra los textos nuevos.
  Future<void> _refrescar() async {
    try {
      final pendiente = await _repositorio.pendiente();
      if (isClosed) return;
      final nuevo = _segunPendiente(pendiente);
      emit(
        EstadoReaceptacion(
          fase: nuevo.fase,
          pendiente: nuevo.pendiente,
          cambiaron: nuevo.fase == FaseReaceptacion.pendiente,
        ),
      );
    } on Object {
      if (isClosed) return;
      _fallar(state.pendiente, MotivoFalloLegal.desconocido);
    }
  }

  void _fallar(LegalPendiente? pendiente, MotivoFalloLegal motivo) => emit(
    EstadoReaceptacion(
      fase: FaseReaceptacion.pendiente,
      pendiente: pendiente,
      cambiaron: state.cambiaron,
      falla: motivo,
    ),
  );

  static EstadoReaceptacion _segunPendiente(LegalPendiente? pendiente) =>
      pendiente == null
      ? const EstadoReaceptacion(fase: FaseReaceptacion.alDia)
      : EstadoReaceptacion(
          fase: FaseReaceptacion.pendiente,
          pendiente: pendiente,
        );
}
