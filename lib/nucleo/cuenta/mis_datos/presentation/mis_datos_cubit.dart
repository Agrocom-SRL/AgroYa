import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/dominio/falla.dart';
import '../domain/mis_datos.dart';

enum FaseMisDatos { cargando, listo, error, enEliminacion }

class EstadoMisDatos {
  const EstadoMisDatos({
    required this.fase,
    this.datos,
    this.sinConexion = false,
  });

  final FaseMisDatos fase;
  final MisDatos? datos;
  final bool sinConexion;
}

/// Carga los datos de la cuenta; cada app le pasa su lectura.
class MisDatosCubit extends Cubit<EstadoMisDatos> {
  MisDatosCubit(this._leer)
    : super(const EstadoMisDatos(fase: FaseMisDatos.cargando));

  final Future<MisDatos> Function() _leer;

  Future<void> cargar() async {
    emit(const EstadoMisDatos(fase: FaseMisDatos.cargando));
    try {
      final datos = await _leer();
      if (isClosed) return;
      emit(EstadoMisDatos(fase: FaseMisDatos.listo, datos: datos));
    } on Object catch (e) {
      if (isClosed) return;
      if (e is OperacionRechazada && e.motivo == 'cuenta_en_eliminacion') {
        emit(const EstadoMisDatos(fase: FaseMisDatos.enEliminacion));
        return;
      }
      emit(
        EstadoMisDatos(fase: FaseMisDatos.error, sinConexion: e is SinConexion),
      );
    }
  }
}
