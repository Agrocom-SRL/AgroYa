import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/paginacion/fallo_pagina.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/bandeja_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/notificacion.dart';

/// Qué avisos se muestran.
enum FiltroBandeja { todas, mensajes, sistema }

sealed class BandejaEstado {
  const BandejaEstado();
}

class BandejaCargando extends BandejaEstado {
  const BandejaCargando();
}

class BandejaError extends BandejaEstado {
  const BandejaError({required this.sinConexion});

  final bool sinConexion;
}

class BandejaLista extends BandejaEstado {
  const BandejaLista(
    this.todas, {
    this.filtro = FiltroBandeja.todas,
    this.hayMas = false,
    this.cargandoMas = false,
    this.errorPagina,
  });

  final List<Notificacion> todas;
  final FiltroBandeja filtro;

  /// Quedan páginas por pedir.
  final bool hayMas;
  final bool cargandoMas;

  /// Mensaje si falló la página que seguía (lo cargado se conserva).
  final FalloPagina? errorPagina;

  List<Notificacion> get visibles => switch (filtro) {
    FiltroBandeja.todas => todas,
    FiltroBandeja.mensajes => [
      for (final n in todas)
        if (n.esMensaje) n,
    ],
    FiltroBandeja.sistema => [
      for (final n in todas)
        if (!n.esMensaje) n,
    ],
  };

  int get noLeidas => todas.where((n) => !n.leida).length;

  BandejaLista copiar({
    List<Notificacion>? todas,
    FiltroBandeja? filtro,
    bool? hayMas,
    bool? cargandoMas,
    FalloPagina? Function()? errorPagina,
  }) => BandejaLista(
    todas ?? this.todas,
    filtro: filtro ?? this.filtro,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
  );
}

class BandejaCubit extends Cubit<BandejaEstado> {
  BandejaCubit(this._repositorio) : super(const BandejaCargando());

  final BandejaRepositorio _repositorio;
  Object? _siguiente;
  int _generacion = 0;

  Future<void> cargar() async {
    final generacion = ++_generacion;
    emit(const BandejaCargando());
    try {
      final pagina = await _repositorio.listar();
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      emit(BandejaLista(pagina.items, hayMas: pagina.hayMas));
      _siFaltanParaElFiltro();
    } on SinConexion {
      if (!isClosed) emit(const BandejaError(sinConexion: true));
    } on FallaMarketplace {
      if (!isClosed) emit(const BandejaError(sinConexion: false));
    }
  }

  /// Pide la página que sigue y la suma; sirve también de «Reintentar» tras
  /// un error de página.
  Future<void> cargarMas() async {
    final actual = state;
    if (actual is! BandejaLista || !actual.hayMas || actual.cargandoMas) return;
    final generacion = _generacion;
    emit(actual.copiar(cargandoMas: true, errorPagina: () => null));
    try {
      final pagina = await _repositorio.listar(desde: _siguiente);
      final ahora = state;
      if (isClosed || generacion != _generacion || ahora is! BandejaLista) {
        return;
      }
      _siguiente = pagina.siguiente;
      final conocidas = {for (final n in ahora.todas) n.id};
      emit(
        ahora.copiar(
          todas: [
            ...ahora.todas,
            for (final n in pagina.items)
              if (!conocidas.contains(n.id)) n,
          ],
          hayMas: pagina.hayMas,
          cargandoMas: false,
        ),
      );
      _siFaltanParaElFiltro();
    } on FallaMarketplace catch (e) {
      final ahora = state;
      if (isClosed || generacion != _generacion || ahora is! BandejaLista) {
        return;
      }
      emit(
        ahora.copiar(
          cargandoMas: false,
          errorPagina: () =>
              e is SinConexion ? FalloPagina.sinConexion : FalloPagina.general,
        ),
      );
    }
  }

  void filtrar(FiltroBandeja filtro) {
    final actual = state;
    if (actual is! BandejaLista) return;
    emit(actual.copiar(filtro: filtro));
    _siFaltanParaElFiltro();
  }

  /// Si el filtro no deja ver nada de lo cargado pero quedan páginas, pide
  /// la siguiente: sin avisos en pantalla no hay desplazamiento que lo
  /// dispare.
  void _siFaltanParaElFiltro() {
    final s = state;
    if (s is BandejaLista &&
        s.hayMas &&
        s.visibles.isEmpty &&
        s.errorPagina == null) {
      unawaited(cargarMas());
    }
  }

  /// Marca un aviso como leído al abrirlo. Se refleja de inmediato; si el
  /// servidor falla, la marca se pierde sin molestar (se reintenta al
  /// volver a abrir la bandeja).
  Future<void> abrir(Notificacion n) async {
    final actual = state;
    if (actual is! BandejaLista || n.leida) return;
    emit(
      actual.copiar(
        todas: [for (final x in actual.todas) x.id == n.id ? x.comoLeida() : x],
      ),
    );
    try {
      await _repositorio.marcarLeida(n.id);
    } on FallaMarketplace {
      // Sin red o rechazado: el aviso se verá de nuevo como no leído.
    }
  }

  Future<void> marcarTodasLeidas() async {
    final actual = state;
    if (actual is! BandejaLista || actual.noLeidas == 0) return;
    emit(actual.copiar(todas: [for (final x in actual.todas) x.comoLeida()]));
    try {
      await _repositorio.marcarTodasLeidas();
    } on FallaMarketplace {
      // Se reintenta al reabrir la bandeja.
    }
  }
}
