import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/legal.dart';

enum FaseLegal { cargando, lista, sinConexion, error }

/// Estado de las versiones legales en el registro.
class EstadoLegal {
  const EstadoLegal({
    this.fase = FaseLegal.cargando,
    this.vigentes,
    this.cambiaron = false,
  });

  final FaseLegal fase;

  /// Las versiones que la persona ve y acepta; `null` hasta cargarlas.
  final VersionesLegales? vigentes;

  /// El servidor respondió `version_legal_desactualizada`: los textos se
  /// reemplazaron y hay que aceptarlos de nuevo.
  final bool cambiaron;

  @override
  bool operator ==(Object other) =>
      other is EstadoLegal &&
      other.fase == fase &&
      other.vigentes == vigentes &&
      other.cambiaron == cambiaron;

  @override
  int get hashCode => Object.hash(fase, vigentes, cambiaron);
}

/// Carga las versiones legales vigentes al abrir el registro y las reemplaza
/// si el servidor avisa que cambiaron. No decide nada: lo que vale lo dice
/// el servidor al registrar.
class LegalCubit extends Cubit<EstadoLegal> {
  LegalCubit(this._legal) : super(const EstadoLegal());

  final LegalRepositorio _legal;

  Future<void> cargar() async {
    emit(const EstadoLegal());
    try {
      final vigentes = await _legal.vigentes();
      if (isClosed) return;
      emit(EstadoLegal(fase: FaseLegal.lista, vigentes: vigentes));
    } on LegalExcepcion catch (e) {
      if (isClosed) return;
      emit(
        EstadoLegal(
          fase: e.motivo == MotivoFalloLegal.sinConexion
              ? FaseLegal.sinConexion
              : FaseLegal.error,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(const EstadoLegal(fase: FaseLegal.error));
    }
  }

  /// Reemplaza las versiones por las [vigentes] que devolvió un
  /// `422 version_legal_desactualizada`.
  void cambiaron(VersionesLegales vigentes) => emit(
    EstadoLegal(fase: FaseLegal.lista, vigentes: vigentes, cambiaron: true),
  );
}
