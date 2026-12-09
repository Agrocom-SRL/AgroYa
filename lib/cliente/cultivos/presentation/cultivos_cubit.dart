import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../propiedades/domain/propiedad.dart';
import '../domain/cultivo_sugerido.dart';
import '../domain/cultivos_repositorio.dart';
import '../domain/grupo_cultivo.dart';

/// Por qué no se pudo guardar el cambio de un cultivo.
class FalloCultivo {
  const FalloCultivo({required this.sinConexion, this.mensaje});

  final bool sinConexion;

  /// El motivo que dio el servidor, si lo hubo.
  final String? mensaje;
}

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
  const CultivosListos(
    this.propiedades, {
    this.sugerencias = const [],
    this.enviando = false,
    this.fallo,
  });

  final List<Propiedad> propiedades;

  /// Cultivos del catálogo para autocompletar (puede estar vacía).
  final List<CultivoSugerido> sugerencias;

  /// Hay un cambio en camino al servidor.
  final bool enviando;

  /// El último cambio que no se pudo guardar.
  final FalloCultivo? fallo;

  List<GrupoCultivo> get grupos =>
      agruparCultivos([for (final p in propiedades) p.lote]);

  GrupoCultivo? grupo(String clave) {
    for (final g in grupos) {
      if (g.clave == clave) return g;
    }
    return null;
  }

  Propiedad? propiedad(String id) {
    for (final p in propiedades) {
      if (p.id == id) return p;
    }
    return null;
  }

  CultivosListos copiar({
    List<Propiedad>? propiedades,
    bool? enviando,
    FalloCultivo? fallo,
    bool sinFallo = false,
  }) => CultivosListos(
    propiedades ?? this.propiedades,
    sugerencias: sugerencias,
    enviando: enviando ?? this.enviando,
    fallo: sinFallo ? null : (fallo ?? this.fallo),
  );
}

/// «Mis cultivos»: las propiedades del cliente agrupadas por cultivo, las
/// sugerencias del catálogo y los cambios de cultivo (agregar, cambiar,
/// quitar). El servidor decide: la lista solo cambia cuando él confirma.
class CultivosCubit extends Cubit<CultivosEstado> {
  CultivosCubit(this._repositorio) : super(const CultivosCargando());

  final CultivosRepositorio _repositorio;
  int _generacion = 0;

  Future<void> cargar() async {
    final generacion = ++_generacion;
    if (state is! CultivosCargando) emit(const CultivosCargando());
    try {
      final propiedades = _repositorio.propiedades();
      final sugerencias = _repositorio.sugerencias().catchError(
        (Object _) => <CultivoSugerido>[],
      );
      final lista = await propiedades;
      final sugeridas = await sugerencias;
      if (isClosed || generacion != _generacion) return;
      emit(CultivosListos(lista, sugerencias: sugeridas));
    } on SinConexion {
      if (!isClosed) emit(const CultivosFallidos(sinConexion: true));
    } on Object {
      if (!isClosed) emit(const CultivosFallidos(sinConexion: false));
    }
  }

  /// Cambia el cultivo de la propiedad [id] a [cultivo] (`null` o vacío lo
  /// quita). Devuelve `true` si el servidor lo guardó; si no, deja el motivo
  /// en [CultivosListos.fallo].
  Future<bool> asignar(String id, String? cultivo) async {
    final actual = state;
    if (actual is! CultivosListos || actual.enviando) return false;
    final propiedad = actual.propiedad(id);
    if (propiedad == null) return false;
    emit(actual.copiar(enviando: true, sinFallo: true));
    try {
      final guardada = await _repositorio.asignar(propiedad, cultivo);
      if (isClosed) return true;
      final despues = state;
      if (despues is CultivosListos) {
        emit(
          despues.copiar(
            propiedades: [
              for (final p in despues.propiedades)
                if (p.id == guardada.id) guardada else p,
            ],
            enviando: false,
          ),
        );
      }
      return true;
    } on SinConexion {
      _fallar(const FalloCultivo(sinConexion: true));
    } on OperacionRechazada catch (e) {
      _fallar(FalloCultivo(sinConexion: false, mensaje: e.mensaje));
    } on Object {
      _fallar(const FalloCultivo(sinConexion: false));
    }
    return false;
  }

  void _fallar(FalloCultivo fallo) {
    final s = state;
    if (!isClosed && s is CultivosListos) {
      emit(s.copiar(enviando: false, fallo: fallo));
    }
  }

  /// Olvida el último fallo (al volver a escribir).
  void limpiarFallo() {
    final s = state;
    if (s is CultivosListos && s.fallo != null) {
      emit(s.copiar(sinFallo: true));
    }
  }
}
