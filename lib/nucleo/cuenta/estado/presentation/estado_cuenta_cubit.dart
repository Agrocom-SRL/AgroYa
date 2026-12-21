import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/dominio/falla.dart';
import '../domain/estado_cuenta.dart';

/// El estado de la cuenta que dicta el servidor: la única fuente de las dos
/// apps (ADR 0060, fase 2). Se lee al entrar y se vuelve a leer en cada
/// `cuenta.actualizada` (en vivo), al volver a primer plano y al volver de
/// completar un requisito. Una lectura fallida conserva lo último que se
/// supo; si nunca se leyó, lo marca en [EstadoCuenta.lectura].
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
      final e = await _repo.cargar();
      if (!isClosed) emit(e.conLectura(LecturaEstadoCuenta.leida));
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
