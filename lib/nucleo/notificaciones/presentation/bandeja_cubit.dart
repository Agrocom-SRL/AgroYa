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
    this.marcando = false,
    this.falloMarcar,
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

  /// Marcando todas como leídas contra el servidor.
  final bool marcando;

  /// Falló «Marcar todas como leídas» (se muestra una vez y se limpia).
  final FalloPagina? falloMarcar;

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
    bool? marcando,
    FalloPagina? Function()? falloMarcar,
  }) => BandejaEstado(
    fase: fase ?? this.fase,
    bandeja: bandeja ?? this.bandeja,
    canal: canal != null ? canal() : this.canal,
    sinRed: sinRed ?? this.sinRed,
    refrescando: refrescando ?? this.refrescando,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
    marcando: marcando ?? this.marcando,
    falloMarcar: falloMarcar != null ? falloMarcar() : this.falloMarcar,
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

  /// «Marcar todas como leídas»: una sola llamada al servidor (con el canal
  /// del grupo elegido, si hay uno). La lista y el contador quedan como los
  /// deja el servidor. Si el servidor aún no tiene la ruta (404 o 405) se
  /// marca aviso por aviso, como antes. Sin red o con error avisa con
  /// [BandejaEstado.falloMarcar]; no se encola nada.
  Future<void> marcarTodasLeidas() async {
    if (state.fase != FaseBandeja.lista ||
        state.marcando ||
        state.noLeidas == 0) {
      return;
    }
    final canal = state.canal;
    emit(state.copiarCon(marcando: true, falloMarcar: () => null));
    try {
      try {
        final r = await _repositorio.marcarTodasLeidas(canal: canal);
        if (isClosed) return;
        emit(
          state.copiarCon(
            bandeja: state.bandeja.conTodasLeidas(
              canal: canal,
              sinLeer: r.sinLeer,
            ),
            marcando: false,
          ),
        );
      } on OperacionRechazada catch (e) {
        if (e.codigo != 404 && e.codigo != 405) rethrow;
        await _marcarUnoPorUno(canal);
      }
    } on FallaMarketplace catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          marcando: false,
          falloMarcar: () =>
              e is SinConexion ? FalloPagina.sinConexion : FalloPagina.general,
        ),
      );
    }
  }

  /// Respaldo para un servidor sin la llamada única: confirma aviso por aviso
  /// (los cargados y sin leer del grupo) y cada uno se ve leído al
  /// confirmarse. Si una falla, se detiene y deja el resto sin leer.
  Future<void> _marcarUnoPorUno(CanalAviso? canal) async {
    for (final aviso in [
      for (final a in state.bandeja.delCanal(canal))
        if (!a.leida) a,
    ]) {
      await _repositorio.marcarLeida(aviso.id);
      if (isClosed) return;
      emit(state.copiarCon(bandeja: state.bandeja.conLeida(aviso.id)));
    }
    if (!isClosed) emit(state.copiarCon(marcando: false));
  }
}
