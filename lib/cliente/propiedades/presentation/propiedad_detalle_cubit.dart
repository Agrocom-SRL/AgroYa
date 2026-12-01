import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/propiedad.dart';

/// La vista de una propiedad: lo que se muestra mientras llega y lo que se
/// muestra si no llega.
sealed class PropiedadDetalleEstado {
  const PropiedadDetalleEstado();
}

final class PropiedadDetalleCargando extends PropiedadDetalleEstado {
  const PropiedadDetalleCargando();
}

final class PropiedadDetalleLista extends PropiedadDetalleEstado {
  const PropiedadDetalleLista(this.propiedad);

  final Propiedad propiedad;
}

final class PropiedadDetalleFallida extends PropiedadDetalleEstado {
  const PropiedadDetalleFallida({required this.sinConexion});

  final bool sinConexion;
}

/// Una propiedad del cliente: la lee del servidor (online-first, sin copia
/// local). Con una [inicial] (la que ya se tenía en la lista) se muestra de
/// inmediato y se refresca en segundo plano; si el refresco falla se queda
/// con lo que tiene. Sin ella, carga con esqueleto y, si falla, dice por qué
/// y deja reintentar.
class PropiedadDetalleCubit extends Cubit<PropiedadDetalleEstado> {
  PropiedadDetalleCubit(this._repositorio, this.id, {Propiedad? inicial})
    : super(
        inicial == null
            ? const PropiedadDetalleCargando()
            : PropiedadDetalleLista(inicial),
      );

  final PropiedadesRepositorio _repositorio;
  final String id;

  Future<void> cargar() async {
    final conservada = state is PropiedadDetalleLista;
    if (!conservada && state is! PropiedadDetalleCargando) {
      emit(const PropiedadDetalleCargando());
    }
    try {
      final propiedad = await _repositorio.propiedad(id);
      if (!isClosed) emit(PropiedadDetalleLista(propiedad));
    } on SinConexion {
      if (!isClosed && !conservada) {
        emit(const PropiedadDetalleFallida(sinConexion: true));
      }
    } on Object {
      if (!isClosed && !conservada) {
        emit(const PropiedadDetalleFallida(sinConexion: false));
      }
    }
  }

  /// La propiedad quedó corregida en el servidor: se muestra ya con los
  /// cambios.
  void actualizada(Propiedad propiedad) =>
      emit(PropiedadDetalleLista(propiedad));
}
