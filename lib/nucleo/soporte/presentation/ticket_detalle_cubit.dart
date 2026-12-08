import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../domain/soporte.dart';
import 'capturas_ticket.dart';

/// Qué operación en línea está en curso sobre el ticket.
enum AccionTicket { responder, cerrar, reabrir }

class TicketDetalleEstado {
  const TicketDetalleEstado({
    this.ticket,
    this.cargando = true,
    this.falla,
    this.accion,
    this.fallaAccion,
    this.capturas = const CapturasPendientes(),
  });

  final TicketSoporte? ticket;
  final bool cargando;

  /// No se pudo leer el ticket.
  final FallaMarketplace? falla;

  /// Operación en curso; mientras hay una, los botones esperan.
  final AccionTicket? accion;

  /// Por qué falló la última operación (con el ticket a la vista).
  final FallaMarketplace? fallaAccion;

  /// Capturas de la respuesta que se está escribiendo.
  final CapturasPendientes capturas;

  bool get ocupado => accion != null;

  TicketDetalleEstado copiar({
    TicketSoporte? ticket,
    bool? cargando,
    FallaMarketplace? Function()? falla,
    AccionTicket? Function()? accion,
    FallaMarketplace? Function()? fallaAccion,
    CapturasPendientes? capturas,
  }) => TicketDetalleEstado(
    ticket: ticket ?? this.ticket,
    cargando: cargando ?? this.cargando,
    falla: falla != null ? falla() : this.falla,
    accion: accion != null ? accion() : this.accion,
    fallaAccion: fallaAccion != null ? fallaAccion() : this.fallaAccion,
    capturas: capturas ?? this.capturas,
  );
}

/// El ticket con su conversación. Responder, cerrar y reabrir son llamadas
/// en línea: lo que el servidor devuelve reemplaza al ticket; si rechaza,
/// la pantalla muestra su mensaje y el ticket queda como estaba.
class TicketDetalleCubit extends Cubit<TicketDetalleEstado> {
  TicketDetalleCubit(this._repositorio, this._preparador, this.id)
    : super(const TicketDetalleEstado());

  final SoporteRepositorio _repositorio;
  final PreparadorFoto? _preparador;
  final int id;

  Future<void> cargar() async {
    emit(
      state.copiar(cargando: true, falla: () => null, fallaAccion: () => null),
    );
    try {
      final ticket = await _repositorio.ver(id);
      final limites = await _repositorio.limites();
      if (isClosed) return;
      emit(
        state.copiar(
          ticket: ticket,
          cargando: false,
          capturas: state.capturas.copiar(limites: limites),
        ),
      );
    } on FallaMarketplace catch (e) {
      if (!isClosed) emit(state.copiar(cargando: false, falla: () => e));
    }
  }

  Future<void> agregarCaptura(OrigenFoto origen) async {
    final preparador = _preparador;
    if (preparador == null) return;
    final capturas = await state.capturas.agregar(preparador, origen);
    if (!isClosed) emit(state.copiar(capturas: capturas));
  }

  void quitarCaptura(int indice) =>
      emit(state.copiar(capturas: state.capturas.quitar(indice)));

  /// Devuelve `true` si el servidor guardó la respuesta.
  Future<bool> responder(String texto) async {
    if (state.ocupado || texto.trim().isEmpty) return false;
    final ok = await _ejecutar(
      AccionTicket.responder,
      () => _repositorio.responder(
        id,
        texto: texto,
        capturas: state.capturas.imagenes,
      ),
    );
    if (ok && !isClosed) {
      emit(
        state.copiar(
          capturas: CapturasPendientes(limites: state.capturas.limites),
        ),
      );
    }
    return ok;
  }

  Future<bool> cerrar() =>
      _ejecutar(AccionTicket.cerrar, () => _repositorio.cerrar(id));

  Future<bool> reabrir() =>
      _ejecutar(AccionTicket.reabrir, () => _repositorio.reabrir(id));

  Future<bool> _ejecutar(
    AccionTicket accion,
    Future<TicketSoporte> Function() llamada,
  ) async {
    if (state.ocupado) return false;
    emit(state.copiar(accion: () => accion, fallaAccion: () => null));
    try {
      final ticket = await llamada();
      if (isClosed) return true;
      emit(state.copiar(ticket: ticket, accion: () => null));
      return true;
    } on FallaMarketplace catch (e) {
      if (!isClosed) {
        emit(state.copiar(accion: () => null, fallaAccion: () => e));
      }
      return false;
    }
  }
}
