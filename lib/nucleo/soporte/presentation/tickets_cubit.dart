import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/soporte.dart';

class TicketsEstado {
  const TicketsEstado({
    this.filtro,
    this.tickets = const [],
    this.cargandoInicial = true,
    this.cargandoMas = false,
    this.hayMas = false,
    this.pagina = 0,
    this.falla,
    this.fallaPagina,
  });

  /// Estado exacto que se pide al servidor; nulo es «Todos».
  final EstadoTicket? filtro;
  final List<TicketSoporte> tickets;
  final bool cargandoInicial;
  final bool cargandoMas;
  final bool hayMas;
  final int pagina;

  /// Falló la primera página (lista vacía con error).
  final FallaMarketplace? falla;

  /// Falló una página siguiente (lo cargado se conserva).
  final FallaMarketplace? fallaPagina;

  TicketsEstado copiar({
    EstadoTicket? Function()? filtro,
    List<TicketSoporte>? tickets,
    bool? cargandoInicial,
    bool? cargandoMas,
    bool? hayMas,
    int? pagina,
    FallaMarketplace? Function()? falla,
    FallaMarketplace? Function()? fallaPagina,
  }) => TicketsEstado(
    filtro: filtro != null ? filtro() : this.filtro,
    tickets: tickets ?? this.tickets,
    cargandoInicial: cargandoInicial ?? this.cargandoInicial,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    hayMas: hayMas ?? this.hayMas,
    pagina: pagina ?? this.pagina,
    falla: falla != null ? falla() : this.falla,
    fallaPagina: fallaPagina != null ? fallaPagina() : this.fallaPagina,
  );
}

/// «Mis tickets»: lista paginada por estado. El servidor ordena y pagina.
class TicketsCubit extends Cubit<TicketsEstado> {
  TicketsCubit(this._repositorio) : super(const TicketsEstado());

  final SoporteRepositorio _repositorio;
  int _generacion = 0;

  /// Pide la primera página del filtro actual. Con [conservar] (deslizar
  /// para refrescar) no vacía la lista mientras llega.
  Future<void> cargar({bool conservar = false}) async {
    final generacion = ++_generacion;
    emit(
      conservar
          ? state.copiar(falla: () => null, fallaPagina: () => null)
          : state.copiar(
              tickets: const [],
              cargandoInicial: true,
              cargandoMas: false,
              hayMas: false,
              pagina: 0,
              falla: () => null,
              fallaPagina: () => null,
            ),
    );
    try {
      final r = await _repositorio.listar(estado: state.filtro);
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiar(
          tickets: r.tickets,
          cargandoInicial: false,
          hayMas: r.hayMas,
          pagina: r.pagina,
        ),
      );
    } on FallaMarketplace catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(state.copiar(cargandoInicial: false, falla: () => e));
    }
  }

  Future<void> filtrar(EstadoTicket? estado) async {
    if (estado == state.filtro) return;
    emit(state.copiar(filtro: () => estado));
    await cargar();
  }

  /// Pide la página siguiente; sirve también de «Reintentar».
  Future<void> cargarMas() async {
    if (!state.hayMas || state.cargandoMas || state.cargandoInicial) return;
    final generacion = _generacion;
    emit(state.copiar(cargandoMas: true, fallaPagina: () => null));
    try {
      final r = await _repositorio.listar(
        estado: state.filtro,
        pagina: state.pagina + 1,
      );
      if (isClosed || generacion != _generacion) return;
      final conocidos = {for (final t in state.tickets) t.id};
      emit(
        state.copiar(
          tickets: [
            ...state.tickets,
            for (final t in r.tickets)
              if (!conocidos.contains(t.id)) t,
          ],
          cargandoMas: false,
          hayMas: r.hayMas,
          pagina: r.pagina,
        ),
      );
    } on FallaMarketplace catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(state.copiar(cargandoMas: false, fallaPagina: () => e));
    }
  }
}
