import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

/// Dónde está la carga de las fotos del terreno de una solicitud.
enum CargaFotosSolicitud { cargando, listo, error, sinRed }

class FotosSolicitudEstado {
  const FotosSolicitudEstado({
    this.carga = CargaFotosSolicitud.cargando,
    this.fotos = const [],
  });

  final CargaFotosSolicitud carga;
  final List<FotoTerreno> fotos;
}

/// Las fotos del terreno de una solicitud abierta, pedidas al repositorio del
/// mercado (red con la caché de lectura que él resuelve). Pantalla simple de
/// lectura: un Cubit. Nunca muestra un éxito que no ocurrió: sin red o con
/// error queda en ese estado hasta [cargar] de nuevo.
class FotosSolicitudCubit extends Cubit<FotosSolicitudEstado> {
  FotosSolicitudCubit(this._mercado, this._solicitudId)
    : super(const FotosSolicitudEstado());

  final MercadoRepositorio _mercado;
  final int _solicitudId;

  Future<void> cargar() async {
    emit(const FotosSolicitudEstado());
    try {
      final s = await _mercado.detalle(_solicitudId);
      if (isClosed) return;
      emit(
        FotosSolicitudEstado(
          carga: CargaFotosSolicitud.listo,
          fotos: s.terreno?.fotos ?? const [],
        ),
      );
    } on SinConexion {
      if (!isClosed) {
        emit(const FotosSolicitudEstado(carga: CargaFotosSolicitud.sinRed));
      }
    } on Object {
      if (!isClosed) {
        emit(const FotosSolicitudEstado(carga: CargaFotosSolicitud.error));
      }
    }
  }
}
