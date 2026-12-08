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

  Future<void> cargar() async {
    if (state is! PerfilCargando) emit(const PerfilCargando());
    try {
      final (proveedor, metricas, calificaciones, meses) = await (
        _repositorio.perfil(),
        _repositorio.metricas(),
        _repositorio.calificaciones(),
        _repositorio.hectareasPorMes(),
      ).wait;
      if (isClosed) return;
      emit(
        PerfilListo(
          proveedor: proveedor,
          metricas: metricas,
          calificaciones: calificaciones,
          hectareasPorMes: meses,
        ),
      );
    } on Object {
      if (!isClosed) emit(const PerfilError());
    }
  }
}
