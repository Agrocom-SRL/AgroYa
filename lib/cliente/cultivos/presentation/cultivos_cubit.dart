import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';
import '../domain/grupo_cultivo.dart';

sealed class CultivosEstado {
  const CultivosEstado();
}

final class CultivosCargando extends CultivosEstado {
  const CultivosCargando();
}

final class CultivosFallidos extends CultivosEstado {
  const CultivosFallidos({required this.sinConexion});

  final bool sinConexion;
}

final class CultivosListos extends CultivosEstado {
  const CultivosListos(this.grupos);

  final List<GrupoCultivo> grupos;
}

/// «Mis cultivos»: los cultivos que el cliente pidió en sus solicitudes
/// (ADR 0062). Solo lectura: el cultivo se elige al publicar cada solicitud,
/// así que la lista cambia cuando cambian ellas.
class CultivosCubit extends Cubit<CultivosEstado> {
  CultivosCubit(this._solicitudes) : super(const CultivosCargando());

  final SolicitudesRepositorio _solicitudes;
  StreamSubscription<List<Solicitud>>? _escucha;

  void cargar() {
    if (state is! CultivosCargando) emit(const CultivosCargando());
    unawaited(_escucha?.cancel());
    _escucha = _solicitudes.observar().listen(
      (lista) => emit(CultivosListos(agruparCultivos(lista))),
      onError: (Object e) =>
          emit(CultivosFallidos(sinConexion: e is SinConexion)),
    );
  }

  @override
  Future<void> close() async {
    await _escucha?.cancel();
    return super.close();
  }
}
