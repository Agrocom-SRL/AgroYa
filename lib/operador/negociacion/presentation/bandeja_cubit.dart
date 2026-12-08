import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/paginacion/fallo_pagina.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';

enum FaseBandeja { cargando, lista, error }

class BandejaEstado {
  const BandejaEstado({
    this.fase = FaseBandeja.cargando,
    this.bandeja = const Bandeja(),
    this.canal,
    this.sinRed = false,
    this.refrescando = false,
    this.cargandoMas = false,
    this.errorPagina,
  });

  final FaseBandeja fase;
  final Bandeja bandeja;

  /// El grupo elegido; `null` muestra todos.
  final CanalAviso? canal;
  final bool sinRed;

  /// Se vuelve a leer con la lista a la vista (no se tapa con el esqueleto).
  final bool refrescando;

  /// Pidiendo la página siguiente de la bandeja.
  final bool cargandoMas;

  /// Mensaje si falló la página que seguía (lo cargado se conserva).
  final FalloPagina? errorPagina;

  bool get hayMas => bandeja.hayMas;

  List<Aviso> get visibles => bandeja.delCanal(canal);
  int get noLeidas => bandeja.noLeidas;

  BandejaEstado copiarCon({
    FaseBandeja? fase,
    Bandeja? bandeja,
    CanalAviso? Function()? canal,
    bool? sinRed,
    bool? refrescando,
    bool? cargandoMas,
    FalloPagina? Function()? errorPagina,
  }) => BandejaEstado(
    fase: fase ?? this.fase,
    bandeja: bandeja ?? this.bandeja,
    canal: canal != null ? canal() : this.canal,
    sinRed: sinRed ?? this.sinRed,
    refrescando: refrescando ?? this.refrescando,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
  );
}

/// La bandeja «Mis notificaciones». Se lee al abrir la app, al volver a
/// primer plano y al refrescar a mano; la lectura nunca bloquea otra
/// pantalla. Si hay un [PresentadorAvisos], cada lectura presenta como
/// notificación del sistema lo que llegó nuevo.
class BandejaCubit extends Cubit<BandejaEstado> {
  BandejaCubit(this._repositorio, {PresentadorAvisos? presentador})
    : _presentador = presentador,
      super(const BandejaEstado());

  final BandejaRepositorio _repositorio;
  final PresentadorAvisos? _presentador;
  int _generacion = 0;

  Future<void> cargar() async {
    final generacion = ++_generacion;
    final conLista = state.fase == FaseBandeja.lista;
    emit(
      state.copiarCon(
        fase: conLista ? FaseBandeja.lista : FaseBandeja.cargando,
        refrescando: conLista,
        sinRed: false,
        cargandoMas: false,
        errorPagina: () => null,
      ),
    );
    try {
      final bandeja = await _repositorio.leer();
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          fase: FaseBandeja.lista,
          bandeja: bandeja,
          refrescando: false,
        ),
      );
      _siFaltanParaElCanal();
      try {
        await _presentador?.presentar(bandeja);
      } on Object {
        // Presentar es un extra: sin permiso del sistema la bandeja sigue.
      }
    } on FallaMarketplace catch (e) {
      if (isClosed) return;
      // Con avisos ya a la vista se conservan; solo se avisa.
      emit(
        state.copiarCon(
          fase: state.fase == FaseBandeja.lista
              ? FaseBandeja.lista
              : FaseBandeja.error,
          sinRed: e is SinConexion,
          refrescando: false,
        ),
      );
    }
  }

  /// Pide la página que sigue y la suma a la bandeja; sirve también de
  /// «Reintentar» tras un error de página.
  Future<void> cargarMas() async {
    if (state.fase != FaseBandeja.lista ||
        !state.hayMas ||
        state.cargandoMas ||
        state.refrescando) {
      return;
    }
    final generacion = _generacion;
    emit(state.copiarCon(cargandoMas: true, errorPagina: () => null));
    try {
      final pagina = await _repositorio.leer(desde: state.bandeja.siguiente);
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          bandeja: state.bandeja.seguidaPor(pagina),
          cargandoMas: false,
        ),
      );
      _siFaltanParaElCanal();
    } on FallaMarketplace catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          cargandoMas: false,
          errorPagina: () =>
              e is SinConexion ? FalloPagina.sinConexion : FalloPagina.general,
        ),
      );
    }
  }

  void elegirCanal(CanalAviso? canal) {
    emit(state.copiarCon(canal: () => canal));
    _siFaltanParaElCanal();
  }

  /// Si el grupo elegido no deja ver nada de lo cargado pero quedan páginas,
  /// pide la siguiente: sin avisos en pantalla no hay desplazamiento que lo
  /// dispare.
  void _siFaltanParaElCanal() {
    if (state.fase == FaseBandeja.lista &&
        state.hayMas &&
        state.visibles.isEmpty &&
        state.errorPagina == null) {
      unawaited(cargarMas());
    }
  }

  /// Marca el aviso como leído al instante y lo confirma con el servidor; si
  /// el servidor falla, el aviso vuelve a verse sin leer en la próxima
  /// lectura de la bandeja.
  Future<void> marcarLeida(Aviso aviso) async {
    if (aviso.leida) return;
    emit(state.copiarCon(bandeja: state.bandeja.conLeida(aviso.id)));
    try {
      await _repositorio.marcarLeida(aviso.id);
    } on FallaMarketplace {
      // No se interrumpe a la persona: lo confirmará la próxima lectura.
    }
  }
}
