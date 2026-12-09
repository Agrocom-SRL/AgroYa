import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/cuenta_seguridad.dart';

enum EtapaMetodos { cargando, listo, falla }

/// Lo que el servidor dice hoy sobre cómo recibir el código de recuperación.
class MetodosRecuperacionEstado {
  const MetodosRecuperacionEstado({
    this.etapa = EtapaMetodos.cargando,
    this.metodos = const [],
    this.falla,
  });

  final EtapaMetodos etapa;

  /// Canales que ofrece el servidor, en su orden. Puede estar vacía.
  final List<CanalCodigo> metodos;
  final CuentaFalla? falla;

  bool get sinMetodos => etapa == EtapaMetodos.listo && metodos.isEmpty;
}

/// Pide al abrir `GET /api/auth/recuperar/metodos` y guarda el resultado. La
/// pantalla dibuja solo lo que llega: no hay lista fija de canales.
class MetodosRecuperacionCubit extends Cubit<MetodosRecuperacionEstado> {
  MetodosRecuperacionCubit(this._repositorio)
    : super(const MetodosRecuperacionEstado());

  final CuentaSeguridadRepositorio _repositorio;

  Future<void> cargar() async {
    emit(const MetodosRecuperacionEstado());
    try {
      final metodos = await _repositorio.metodosDeRecuperacion();
      if (isClosed) return;
      emit(
        MetodosRecuperacionEstado(etapa: EtapaMetodos.listo, metodos: metodos),
      );
    } on CuentaFalla catch (e) {
      if (isClosed) return;
      emit(MetodosRecuperacionEstado(etapa: EtapaMetodos.falla, falla: e));
    }
  }
}
