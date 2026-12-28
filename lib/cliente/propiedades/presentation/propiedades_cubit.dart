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
  const PropiedadesListas(
    this.propiedades, {
    this.seleccionada,
    this.hayMas = false,
    this.cargandoMas = false,
    this.errorPagina = false,
  });

  final List<Propiedad> propiedades;

  /// Quedan páginas por pedir.
  final bool hayMas;
  final bool cargandoMas;

  /// La última página pedida falló (los ya cargados se conservan).
  final bool errorPagina;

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
    bool? hayMas,
    bool? cargandoMas,
    bool? errorPagina,
  }) => PropiedadesListas(
    propiedades ?? this.propiedades,
    seleccionada: seleccionada ?? this.seleccionada,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina ?? this.errorPagina,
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

  Object? _siguiente;
  int _generacion = 0;

  Future<void> cargar() async {
    final generacion = ++_generacion;
    if (state is! PropiedadesCargando) emit(const PropiedadesCargando());
    try {
      final pagina = await _repositorio.propiedades();
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      emit(PropiedadesListas(pagina.items, hayMas: pagina.hayMas));
    } on SinConexion {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: true));
    } on Object {
      if (!isClosed) emit(const PropiedadesFallidas(sinConexion: false));
    }
  }

  /// Pide la página que sigue y la suma a las ya cargadas (también sirve de
  /// «Reintentar» tras un error de página).
  Future<void> cargarMas() async {
    final s = state;
    if (s is! PropiedadesListas || !s.hayMas || s.cargandoMas) return;
    final generacion = _generacion;
    emit(s.copiar(cargandoMas: true, errorPagina: false));
    try {
      final pagina = await _repositorio.propiedades(desde: _siguiente);
      final actual = state;
      if (isClosed || generacion != _generacion) return;
      if (actual is! PropiedadesListas) return;
      _siguiente = pagina.siguiente;
      final conocidas = {for (final p in actual.propiedades) p.id};
      emit(
        actual.copiar(
          propiedades: [
            ...actual.propiedades,
            for (final p in pagina.items)
              if (!conocidas.contains(p.id)) p,
          ],
          hayMas: pagina.hayMas,
          cargandoMas: false,
        ),
      );
    } on Object {
      final actual = state;
      if (isClosed || generacion != _generacion) return;
      if (actual is PropiedadesListas) {
        emit(actual.copiar(cargandoMas: false, errorPagina: true));
      }
    }
  }

  /// Resalta [id] en el mapa (pin o tarjeta de la hoja).
  void seleccionar(String id) {
    final s = state;
    if (s is PropiedadesListas && s.seleccionada != id) {
      emit(s.copiar(seleccionada: id));
    }
  }

  /// Vuelve a leer la propiedad [id] y la cambia en su lugar. En silencio: si
  /// no se pudo, queda la que ya se mostraba.
  Future<void> refrescar(String id) async {
    if (isClosed) return;
    try {
      final propiedad = await _repositorio.propiedad(id);
      final s = state;
      if (isClosed || s is! PropiedadesListas) return;
      emit(
        s.copiar(
          propiedades: [
            for (final p in s.propiedades) p.id == id ? propiedad : p,
          ],
        ),
      );
    } on Object {
      return;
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
