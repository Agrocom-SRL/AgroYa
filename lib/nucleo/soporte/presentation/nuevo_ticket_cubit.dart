import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../domain/soporte.dart';
import 'capturas_ticket.dart';

class NuevoTicketEstado {
  const NuevoTicketEstado({
    this.categoria,
    this.capturas = const CapturasPendientes(),
    this.enviando = false,
    this.falla,
    this.enviado,
  });

  /// Sin elegir al abrir: la persona dice de qué trata.
  final CategoriaTicket? categoria;
  final CapturasPendientes capturas;
  final bool enviando;

  /// Por qué falló el envío; no se encola nada.
  final FallaMarketplace? falla;

  /// El ticket que el servidor creó; la pantalla muestra el éxito.
  final TicketSoporte? enviado;

  NuevoTicketEstado copiar({
    CategoriaTicket? categoria,
    CapturasPendientes? capturas,
    bool? enviando,
    FallaMarketplace? Function()? falla,
    TicketSoporte? enviado,
  }) => NuevoTicketEstado(
    categoria: categoria ?? this.categoria,
    capturas: capturas ?? this.capturas,
    enviando: enviando ?? this.enviando,
    falla: falla != null ? falla() : this.falla,
    enviado: enviado ?? this.enviado,
  );
}

/// «Escribir a soporte»: la categoría, las capturas y el envío en línea. El
/// texto vive en los campos del formulario; el servidor valida y decide.
class NuevoTicketCubit extends Cubit<NuevoTicketEstado> {
  NuevoTicketCubit(
    this._repositorio,
    this._preparador, {
    required this.app,
    this.versionApp,
    this.solicitudId,
  }) : super(const NuevoTicketEstado());

  final SoporteRepositorio _repositorio;
  final PreparadorFoto _preparador;

  /// `cliente` u `operador`, según el flavor.
  final String app;

  /// La versión instalada, que se lee al enviar (la lectura es asíncrona).
  final Future<String?> Function()? versionApp;
  final int? solicitudId;

  Future<void> cargarLimites() async {
    final limites = await _repositorio.limites();
    if (isClosed) return;
    emit(state.copiar(capturas: state.capturas.copiar(limites: limites)));
  }

  void elegirCategoria(CategoriaTicket categoria) =>
      emit(state.copiar(categoria: categoria));

  Future<void> agregarCaptura(OrigenFoto origen) async {
    final capturas = await state.capturas.agregar(_preparador, origen);
    if (!isClosed) emit(state.copiar(capturas: capturas));
  }

  void quitarCaptura(int indice) =>
      emit(state.copiar(capturas: state.capturas.quitar(indice)));

  Future<void> enviar({required String asunto, required String detalle}) async {
    final categoria = state.categoria;
    if (categoria == null || state.enviando) return;
    emit(state.copiar(enviando: true, falla: () => null));
    try {
      final version = await versionApp?.call();
      final ticket = await _repositorio.abrir(
        NuevoTicket(
          categoria: categoria,
          asunto: asunto,
          detalle: detalle,
          app: app,
          versionApp: version,
          solicitudId: solicitudId,
          capturas: state.capturas.imagenes,
        ),
      );
      if (!isClosed) emit(state.copiar(enviando: false, enviado: ticket));
    } on FallaMarketplace catch (e) {
      if (!isClosed) emit(state.copiar(enviando: false, falla: () => e));
    }
  }
}
