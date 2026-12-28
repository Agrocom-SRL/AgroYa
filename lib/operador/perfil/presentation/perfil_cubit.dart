import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/operador/perfil/presentation/perfil_estado.dart';

/// Perfil del proveedor: datos, estado de aprobación, documentos,
/// métricas y calificaciones recibidas. Solo lectura: el alta y
/// la aprobación las resuelve un administrador en el panel web.
class PerfilCubit extends Cubit<PerfilEstado> {
  PerfilCubit(this._repositorio) : super(const PerfilCargando());

  final PerfilRepositorio _repositorio;

  /// Reseñas de la [pagina] pedida (desde 1), para el scroll de
  /// «Calificaciones».
  Future<ResumenCalificaciones> calificacionesDePagina(int pagina) =>
      _repositorio.calificaciones(pagina: pagina);

  var _pedida = 0;

  Future<void> cargar() async {
    if (state is! PerfilCargando) emit(const PerfilCargando());
    await _leer(alFallar: () => emit(const PerfilError()));
  }

  /// Relee en silencio porque la cuenta pudo cambiar: conserva lo que se ve
  /// y, si falla, no cambia nada.
  Future<void> refrescar() async {
    if (state is PerfilCargando) return;
    await _leer();
  }

  Future<void> _leer({void Function()? alFallar}) async {
    final turno = ++_pedida;
    try {
      final (proveedor, metricas, calificaciones, meses) = await (
        _repositorio.perfil(),
        _repositorio.metricas(),
        _repositorio.calificaciones(),
        _repositorio.hectareasPorMes(),
      ).wait;
      if (isClosed || turno != _pedida) return;
      emit(
        PerfilListo(
          proveedor: proveedor,
          metricas: metricas,
          calificaciones: calificaciones,
          hectareasPorMes: meses,
        ),
      );
    } on Object {
      if (!isClosed && turno == _pedida) alFallar?.call();
    }
  }
}
