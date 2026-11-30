import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/propiedad.dart';

/// Cómo se miran las propiedades: en lista (con un mapa de vista previa) o
/// en el mapa completo.
enum VistaPropiedades { lista, mapa }

sealed class PropiedadesEstado {
  const PropiedadesEstado();
}

final class PropiedadesCargando extends PropiedadesEstado {
  const PropiedadesCargando();
}

final class PropiedadesListas extends PropiedadesEstado {
  const PropiedadesListas(
    this.propiedades, {
    this.vista = VistaPropiedades.lista,
    this.seleccionada,
  });

  final List<Propiedad> propiedades;
  final VistaPropiedades vista;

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
    VistaPropiedades? vista,
    String? seleccionada,
  }) => PropiedadesListas(
    propiedades ?? this.propiedades,
    vista: vista ?? this.vista,
    seleccionada: seleccionada ?? this.seleccionada,
  );
}

final class PropiedadesFallidas extends PropiedadesEstado {
  const PropiedadesFallidas({required this.sinConexion});

  final bool sinConexion;
}

/// La pestaña Propiedades: carga las propiedades del cliente (online-first,
/// sin copia local), alterna lista y mapa, y resalta una en el mapa.
class PropiedadesCubit extends Cubit<PropiedadesEstado> {
  PropiedadesCubit(this._repositorio) : super(const PropiedadesCargando());

  final PropiedadesRepositorio _repositorio;

  Future<void> cargar() async {
    final anterior = state;
    if (anterior is! PropiedadesCargando) emit(const PropiedadesCargando());
    await _leer(vista: anterior is PropiedadesListas ? anterior.vista : null);
  }

  /// Vuelve a leer sin pasar por el esqueleto (deslizar para actualizar).
  Future<void> actualizar() async {
    final anterior = state;
    await _leer(
      vista: anterior is PropiedadesListas ? anterior.vista : null,
      seleccionada: anterior is PropiedadesListas
          ? anterior.seleccionada
          : null,
    );
  }

  Future<void> _leer({VistaPropiedades? vista, String? seleccionada}) async {
    try {
      final propiedades = await _repositorio.propiedades();
      if (isClosed) return;
      emit(
        PropiedadesListas(
          propiedades,
          vista: vista ?? VistaPropiedades.lista,
          seleccionada: seleccionada,
        ),
      );
    } on SinConexion {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: true));
    } on Object {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: false));
    }
  }

  void cambiarVista(VistaPropiedades vista) {
    final s = state;
    if (s is PropiedadesListas && s.vista != vista) {
      emit(s.copiar(vista: vista));
    }
  }

  /// Resalta [id] en el mapa y pasa a la vista de mapa.
  void verEnMapa(String id) {
    final s = state;
    if (s is PropiedadesListas) {
      emit(s.copiar(vista: VistaPropiedades.mapa, seleccionada: id));
    }
  }

  /// Resalta [id] en el mapa sin cambiar de vista (pin o tarjeta de la hoja
  /// del mapa).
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
