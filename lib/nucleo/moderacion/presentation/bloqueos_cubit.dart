import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/moderacion.dart';
import 'moderacion_cubit.dart';

enum FaseBloqueos { cargando, lista, error }

class BloqueosEstado {
  const BloqueosEstado({
    this.fase = FaseBloqueos.cargando,
    this.bloqueos = const [],
    this.sinConexion = false,
    this.desbloqueando,
    this.fallaAccion,
  });

  final FaseBloqueos fase;
  final List<Bloqueo> bloqueos;

  /// La lectura falló por falta de red.
  final bool sinConexion;

  /// El bloqueo que se está deshaciendo.
  final int? desbloqueando;

  /// Por qué falló el último intento de desbloquear.
  final ResultadoModeracion? fallaAccion;

  BloqueosEstado copiar({
    FaseBloqueos? fase,
    List<Bloqueo>? bloqueos,
    bool? sinConexion,
    int? Function()? desbloqueando,
    ResultadoModeracion? Function()? fallaAccion,
  }) => BloqueosEstado(
    fase: fase ?? this.fase,
    bloqueos: bloqueos ?? this.bloqueos,
    sinConexion: sinConexion ?? this.sinConexion,
    desbloqueando: desbloqueando != null ? desbloqueando() : this.desbloqueando,
    fallaAccion: fallaAccion != null ? fallaAccion() : this.fallaAccion,
  );
}

/// «Usuarios bloqueados»: los bloqueos vigentes de la cuenta y desbloquear.
class BloqueosCubit extends Cubit<BloqueosEstado> {
  BloqueosCubit(this._repositorio) : super(const BloqueosEstado());

  final ModeracionRepositorio _repositorio;

  Future<void> cargar() async {
    emit(state.copiar(fase: FaseBloqueos.cargando, fallaAccion: () => null));
    try {
      final lista = await _repositorio.bloqueos();
      if (isClosed) return;
      emit(
        state.copiar(
          fase: FaseBloqueos.lista,
          bloqueos: lista,
          sinConexion: false,
        ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      emit(
        state.copiar(
          fase: FaseBloqueos.error,
          sinConexion: resultadoDeFalla(e) == ResultadoModeracion.sinConexion,
        ),
      );
    }
  }

  /// Deshace el bloqueo [id] y lo quita de la lista si el servidor confirma.
  /// Devuelve cómo terminó.
  Future<ResultadoModeracion> desbloquear(int id) async {
    if (state.desbloqueando != null) return ResultadoModeracion.otro;
    emit(state.copiar(desbloqueando: () => id, fallaAccion: () => null));
    try {
      await _repositorio.desbloquear(id);
      if (!isClosed) {
        emit(
          state.copiar(
            bloqueos: [
              for (final b in state.bloqueos)
                if (b.id != id) b,
            ],
            desbloqueando: () => null,
          ),
        );
      }
      return ResultadoModeracion.ok;
    } on Object catch (e) {
      final r = resultadoDeFalla(e);
      if (!isClosed) {
        emit(
          state.copiar(
            // Un 404: el bloqueo ya no es mío o ya no existe; se quita igual.
            bloqueos: r == ResultadoModeracion.noEncontrado
                ? [
                    for (final b in state.bloqueos)
                      if (b.id != id) b,
                  ]
                : null,
            desbloqueando: () => null,
            fallaAccion: () => r,
          ),
        );
      }
      return r;
    }
  }
}
