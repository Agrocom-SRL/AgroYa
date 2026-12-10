import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/estado_cuenta.dart';

/// El estado de la cuenta que dicta el servidor. Se lee al entrar y se vuelve
/// a leer en cada `cuenta.actualizada` (en vivo) y al volver a primer plano.
/// Una lectura fallida conserva lo último que se supo.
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
      if (!isClosed) emit(e);
    } on Object {
      // Se conserva lo último; el servidor decide en cada acción.
    }
  }

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
