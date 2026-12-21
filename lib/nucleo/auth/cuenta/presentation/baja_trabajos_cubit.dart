import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/cuenta_seguridad.dart';

enum EtapaBaja {
  /// Leyendo la vista previa (`GET /api/cuenta/trabajos-en-curso/baja`).
  cargando,

  /// No se pudo leer la vista previa; ver [BajaTrabajosEstado.falla].
  error,

  /// Con la consecuencia sumada a la vista, esperando el motivo.
  listo,

  /// Esperando la respuesta de `POST /api/cuenta/trabajos-en-curso/baja`.
  enviando,

  /// El servidor dio de baja todos los trabajos.
  hecha,
}

class BajaTrabajosEstado {
  const BajaTrabajosEstado({
    this.etapa = EtapaBaja.cargando,
    this.vista,
    this.falla,
    this.dadosDeBaja = const [],
  });

  final EtapaBaja etapa;
  final VistaPreviaBaja? vista;
  final CuentaFalla? falla;
  final List<int> dadosDeBaja;
}

/// «Dar de baja todos mis trabajos» (ADR 0099 §D de `agroya-web`): primero
/// la vista previa con la penalización sumada; después la confirmación con
/// un motivo común. Todo o nada lo decide el servidor.
class BajaTrabajosCubit extends Cubit<BajaTrabajosEstado> {
  BajaTrabajosCubit(this._repositorio) : super(const BajaTrabajosEstado());

  final CuentaSeguridadRepositorio _repositorio;

  /// Mínimo y máximo del motivo según el contrato.
  static const motivoMinimo = 10;
  static const motivoMaximo = 500;

  static bool motivoValido(String motivo) {
    final largo = motivo.trim().length;
    return largo >= motivoMinimo && largo <= motivoMaximo;
  }

  Future<void> cargar() async {
    emit(const BajaTrabajosEstado());
    try {
      final vista = await _repositorio.vistaPreviaBajaTrabajos();
      if (isClosed) return;
      emit(BajaTrabajosEstado(etapa: EtapaBaja.listo, vista: vista));
    } on CuentaFalla catch (e) {
      if (!isClosed) {
        emit(BajaTrabajosEstado(etapa: EtapaBaja.error, falla: e));
      }
    }
  }

  Future<void> confirmar(String motivo) async {
    if (state.etapa != EtapaBaja.listo || !motivoValido(motivo)) return;
    emit(BajaTrabajosEstado(etapa: EtapaBaja.enviando, vista: state.vista));
    try {
      final ids = await _repositorio.darDeBajaTrabajos(motivo: motivo);
      if (isClosed) return;
      emit(
        BajaTrabajosEstado(
          etapa: EtapaBaja.hecha,
          vista: state.vista,
          dadosDeBaja: ids,
        ),
      );
    } on CuentaFalla catch (e) {
      if (!isClosed) {
        emit(
          BajaTrabajosEstado(
            etapa: EtapaBaja.listo,
            vista: state.vista,
            falla: e,
          ),
        );
      }
    }
  }
}
