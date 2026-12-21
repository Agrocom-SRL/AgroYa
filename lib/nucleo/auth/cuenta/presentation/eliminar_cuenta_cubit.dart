import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/cuenta_seguridad.dart';

enum EtapaEliminar {
  /// Leyendo el estado y los pendientes.
  cargando,

  /// No se pudo leer; ver [EliminarCuentaEstado.falla].
  error,

  /// Con el estado a la vista: se puede pedir la eliminación o, si ya hay
  /// una en gracia, conservar la cuenta.
  listo,

  /// Esperando la respuesta del servidor.
  enviando,

  /// El servidor aceptó la eliminación: la sesión ya no vale.
  solicitada,

  /// «Conservar mi cuenta» funcionó: la cuenta vuelve a operar.
  conservada,
}

class EliminarCuentaEstado {
  const EliminarCuentaEstado({
    this.etapa = EtapaEliminar.cargando,
    this.consulta,
    this.eliminacion,
    this.falla,
  });

  final EtapaEliminar etapa;
  final ConsultaEliminacion? consulta;

  /// La solicitud aceptada (o la vigente, al conservar).
  final EliminacionCuenta? eliminacion;
  final CuentaFalla? falla;

  EliminarCuentaEstado copiarCon({
    EtapaEliminar? etapa,
    ConsultaEliminacion? consulta,
    EliminacionCuenta? eliminacion,
    CuentaFalla? Function()? falla,
  }) => EliminarCuentaEstado(
    etapa: etapa ?? this.etapa,
    consulta: consulta ?? this.consulta,
    eliminacion: eliminacion ?? this.eliminacion,
    falla: falla != null ? falla() : this.falla,
  );
}

/// «Eliminar mi cuenta» (ADR 0047) y el estado de una cuenta en eliminación.
/// La app explica los pendientes y envía la confirmación; el servidor
/// decide y calcula los plazos.
class EliminarCuentaCubit extends Cubit<EliminarCuentaEstado> {
  EliminarCuentaCubit(this._repositorio) : super(const EliminarCuentaEstado());

  final CuentaSeguridadRepositorio _repositorio;

  Future<void> cargar() async {
    emit(const EliminarCuentaEstado());
    try {
      final consulta = await _repositorio.consultarEliminacion();
      if (isClosed) return;
      emit(
        EliminarCuentaEstado(etapa: EtapaEliminar.listo, consulta: consulta),
      );
    } on CuentaFalla catch (e) {
      if (!isClosed) {
        emit(EliminarCuentaEstado(etapa: EtapaEliminar.error, falla: e));
      }
    }
  }

  /// El flujo del código (`FlujoCodigoCubit`) confirmó la eliminación: el
  /// código es la única confirmación que acepta el servidor.
  void registrarSolicitud(EliminacionCuenta eliminacion) => emit(
    state.copiarCon(
      etapa: EtapaEliminar.solicitada,
      eliminacion: eliminacion,
      falla: () => null,
    ),
  );

  /// El `409 eliminacion_bloqueada` trae la misma lista que la consulta:
  /// se muestra sin otra lectura.
  void mostrarPendientes(List<PendienteEliminacion> pendientes) {
    if (pendientes.isEmpty) {
      cargar();
      return;
    }
    emit(
      EliminarCuentaEstado(
        etapa: EtapaEliminar.listo,
        consulta: ConsultaEliminacion(
          eliminacion: state.consulta?.eliminacion,
          pendientes: pendientes,
        ),
      ),
    );
  }

  Future<void> conservar() async {
    if (state.etapa == EtapaEliminar.enviando) return;
    emit(state.copiarCon(etapa: EtapaEliminar.enviando, falla: () => null));
    try {
      final eliminacion = await _repositorio.conservarCuenta();
      if (isClosed) return;
      emit(
        state.copiarCon(
          etapa: EtapaEliminar.conservada,
          eliminacion: eliminacion,
        ),
      );
    } on CuentaFalla catch (e) {
      if (!isClosed) {
        emit(state.copiarCon(etapa: EtapaEliminar.listo, falla: () => e));
      }
    }
  }

  void limpiarFalla() {
    if (state.falla == null) return;
    emit(state.copiarCon(falla: () => null));
  }
}
