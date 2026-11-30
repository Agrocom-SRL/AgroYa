import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/propiedad.dart';

sealed class PropiedadesEstado {
  const PropiedadesEstado();
}

final class PropiedadesCargando extends PropiedadesEstado {
  const PropiedadesCargando();
}

final class PropiedadesListas extends PropiedadesEstado {
  const PropiedadesListas(this.propiedades, {this.seleccionada});

  final List<Propiedad> propiedades;

  /// Id de la propiedad resaltada en el mapa.
  final String? seleccionada;

  /// Suma de las hectáreas declaradas, en decimal exacto (ADR 0002).
  Decimal get hectareasTotales =>
      propiedades.fold(Decimal.zero, (suma, p) => suma + p.hectareas);

  Propiedad? get elegida {
    for (final p in propiedades) {
      if (p.id == seleccionada) return p;
    }
    return null;
  }

  PropiedadesListas copiar({
    List<Propiedad>? propiedades,
    String? seleccionada,
  }) => PropiedadesListas(
    propiedades ?? this.propiedades,
    seleccionada: seleccionada ?? this.seleccionada,
  );
}

final class PropiedadesFallidas extends PropiedadesEstado {
  const PropiedadesFallidas({required this.sinConexion});

  final bool sinConexion;
}

/// La pestaña Propiedades: carga las propiedades del cliente (online-first,
/// sin copia local) y resalta una en el mapa.
class PropiedadesCubit extends Cubit<PropiedadesEstado> {
  PropiedadesCubit(this._repositorio) : super(const PropiedadesCargando());

  final PropiedadesRepositorio _repositorio;

  Future<void> cargar() async {
    if (state is! PropiedadesCargando) emit(const PropiedadesCargando());
    try {
      final propiedades = await _repositorio.propiedades();
      if (!isClosed) emit(PropiedadesListas(propiedades));
    } on SinConexion {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: true));
    } on Object {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: false));
    }
  }

  /// Resalta [id] en el mapa (pin o tarjeta de la hoja).
  void seleccionar(String id) {
    final s = state;
    if (s is PropiedadesListas && s.seleccionada != id) {
      emit(s.copiar(seleccionada: id));
    }
  }

  /// Suma la propiedad recién guardada y la resalta.
  void agregada(Propiedad propiedad) {
    final s = state;
    if (s is! PropiedadesListas) {
      emit(PropiedadesListas([propiedad], seleccionada: propiedad.id));
      return;
    }
    final lista = [
      for (final p in s.propiedades)
        if (p.id != propiedad.id) p,
      propiedad,
    ]..sort((a, b) => a.nombre.compareTo(b.nombre));
    emit(s.copiar(propiedades: lista, seleccionada: propiedad.id));
  }
}
