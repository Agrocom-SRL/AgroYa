import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/dominio/falla.dart';
import '../domain/estado_cuenta.dart';

/// El estado de la cuenta que dicta el servidor: la única fuente de las dos
/// apps (ADR 0060, fase 2). Se lee al entrar y se vuelve a leer en cada
/// `cuenta.actualizada` (en vivo), al volver a primer plano y al volver de
/// completar un requisito. Una lectura fallida conserva lo último que se
/// supo; si nunca se leyó, lo marca en [EstadoCuenta.lectura]. Con un
/// [EstadoCuentaConDetalle], tras el estado se lee su detalle (rechazos y
/// drones).
class EstadoCuentaCubit extends Cubit<EstadoCuenta> {
  EstadoCuentaCubit(
    this._repo, {
    Stream<void>? alActualizar,
    Stream<void>? alVolverAPrimerPlano,
  }) : super(EstadoCuenta.sinDato) {
    _subs = [
      ?alActualizar?.listen((_) => cargar()),
      ?alVolverAPrimerPlano?.listen((_) => cargar()),
    ];
  }

  final EstadoCuentaRepositorio _repo;
  late final List<StreamSubscription<void>> _subs;

  Future<void> cargar() async {
    try {
      final repo = _repo;
      final leido = (await repo.cargar()).conLectura(LecturaEstadoCuenta.leida);
      if (isClosed) return;
      if (repo is! EstadoCuentaConDetalle) return emit(leido);
      // Mientras llega el detalle nuevo vale el último que se supo.
      final e = leido.conDetalle(
        rechazos: state.rechazos,
        drones: state.drones,
      );
      emit(e);
      final completo = await repo.completar(e);
      if (!isClosed) emit(completo);
    } on SinConexion {
      _fallo(LecturaEstadoCuenta.sinRed);
    } on Object {
      // Se conserva lo último; el servidor decide en cada acción.
      _fallo(LecturaEstadoCuenta.fallida);
    }
  }

  /// Vuelve a intentar la primera lectura: muestra la carga mientras tanto.
  Future<void> reintentar() async {
    if (state.lectura != LecturaEstadoCuenta.leida) emit(EstadoCuenta.sinDato);
    await cargar();
  }

  void _fallo(LecturaEstadoCuenta lectura) {
    if (isClosed || state.lectura == LecturaEstadoCuenta.leida) return;
    emit(state.conLectura(lectura));
  }

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
