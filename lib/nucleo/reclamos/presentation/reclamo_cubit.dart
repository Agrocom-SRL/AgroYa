import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/reclamo.dart';

/// Qué operación en línea está en curso sobre el reclamo.
enum AccionReclamo { abrir, escribir, retirar }

class ReclamoEstado {
  const ReclamoEstado({
    this.cargando = true,
    this.reclamo,
    this.falla,
    this.accion,
    this.fallaAccion,
    this.recienAbierto = false,
  });

  final bool cargando;

  /// El reclamo del trabajo; nulo si todavía no tiene (o no se pudo leer).
  final Reclamo? reclamo;

  /// No se pudo leer el reclamo.
  final FallaMarketplace? falla;

  /// Operación en curso; mientras hay una, los botones esperan.
  final AccionReclamo? accion;

  /// Por qué falló la última operación.
  final FallaMarketplace? fallaAccion;

  /// El reclamo se acaba de enviar en esta pantalla.
  final bool recienAbierto;

  bool get ocupado => accion != null;

  /// Se puede abrir uno: ya se leyó el trabajo y no tiene reclamo.
  bool get sinReclamo => !cargando && falla == null && reclamo == null;

  ReclamoEstado copiar({
    bool? cargando,
    Reclamo? reclamo,
    FallaMarketplace? Function()? falla,
    AccionReclamo? Function()? accion,
    FallaMarketplace? Function()? fallaAccion,
    bool? recienAbierto,
  }) => ReclamoEstado(
    cargando: cargando ?? this.cargando,
    reclamo: reclamo ?? this.reclamo,
    falla: falla != null ? falla() : this.falla,
    accion: accion != null ? accion() : this.accion,
    fallaAccion: fallaAccion != null ? fallaAccion() : this.fallaAccion,
    recienAbierto: recienAbierto ?? this.recienAbierto,
  );
}

/// El reclamo de un trabajo: lo lee y, si no existe, deja abrirlo; si existe,
/// deja escribir en él y retirarlo. Todo es en línea y lo que el servidor
/// devuelve reemplaza al reclamo; el plazo, los motivos válidos y los
/// estados los decide el servidor, la app no los calcula.
class ReclamoCubit extends Cubit<ReclamoEstado> {
  ReclamoCubit(this._repositorio, this.solicitudId)
    : super(const ReclamoEstado());

  final ReclamosRepositorio _repositorio;
  final int solicitudId;

  Future<void> cargar() async {
    emit(
      state.copiar(cargando: true, falla: () => null, fallaAccion: () => null),
    );
    try {
      final reclamo = await _repositorio.delTrabajo(solicitudId);
      if (isClosed) return;
      emit(
        ReclamoEstado(
          cargando: false,
          reclamo: reclamo,
          recienAbierto: state.recienAbierto && reclamo != null,
        ),
      );
    } on FallaMarketplace catch (e) {
      if (!isClosed) emit(state.copiar(cargando: false, falla: () => e));
    }
  }

  /// Abre el reclamo. `true` si el servidor lo registró. Un `409` (ya había
  /// uno) recarga el reclamo existente en lugar de dejar un error sin salida.
  Future<bool> abrir({
    required MotivoReclamo motivo,
    required String detalle,
  }) async {
    if (state.ocupado) return false;
    emit(
      state.copiar(accion: () => AccionReclamo.abrir, fallaAccion: () => null),
    );
    try {
      final reclamo = await _repositorio.abrir(
        solicitudId,
        motivo: motivo,
        detalle: detalle,
      );
      if (isClosed) return true;
      emit(
        ReclamoEstado(cargando: false, reclamo: reclamo, recienAbierto: true),
      );
      return true;
    } on FallaMarketplace catch (e) {
      if (isClosed) return false;
      emit(state.copiar(accion: () => null, fallaAccion: () => e));
      if (e is OperacionRechazada && e.codigo == 409) await cargar();
      return false;
    }
  }

  Future<bool> escribir(String texto) async {
    final reclamo = state.reclamo;
    if (reclamo == null || state.ocupado) return false;
    return _actuar(
      AccionReclamo.escribir,
      () => _repositorio.escribir(reclamo.id, texto),
    );
  }

  Future<bool> retirar() async {
    final reclamo = state.reclamo;
    if (reclamo == null || state.ocupado) return false;
    return _actuar(
      AccionReclamo.retirar,
      () => _repositorio.retirar(reclamo.id),
    );
  }

  Future<bool> _actuar(
    AccionReclamo accion,
    Future<Reclamo> Function() llamada,
  ) async {
    emit(state.copiar(accion: () => accion, fallaAccion: () => null));
    try {
      final reclamo = await llamada();
      if (isClosed) return true;
      emit(
        state.copiar(
          reclamo: reclamo,
          accion: () => null,
          recienAbierto: false,
        ),
      );
      return true;
    } on FallaMarketplace catch (e) {
      if (!isClosed) {
        emit(state.copiar(accion: () => null, fallaAccion: () => e));
      }
      return false;
    }
  }
}
