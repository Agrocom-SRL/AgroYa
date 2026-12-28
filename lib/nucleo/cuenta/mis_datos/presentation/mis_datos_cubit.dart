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

  var _pedida = 0;

  /// Relee sin volver a la carga porque la oficina pudo resolver un cambio;
  /// si falla, queda lo que se ve.
  Future<void> refrescar() async {
    if (state.fase != FaseMisDatos.listo) return;
    final turno = ++_pedida;
    try {
      final datos = await _leer();
      if (isClosed || turno != _pedida) return;
      emit(EstadoMisDatos(fase: FaseMisDatos.listo, datos: datos));
    } on Object {
      // Se conserva lo que ya se ve.
    }
  }

  Future<void> cargar() async {
    final turno = ++_pedida;
    emit(const EstadoMisDatos(fase: FaseMisDatos.cargando));
    try {
      final datos = await _leer();
      if (isClosed || turno != _pedida) return;
      emit(EstadoMisDatos(fase: FaseMisDatos.listo, datos: datos));
    } on Object catch (e) {
      if (isClosed || turno != _pedida) return;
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
