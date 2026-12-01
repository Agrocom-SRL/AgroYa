import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/resumen_solicitudes.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';

enum FiltroHistorial { todos, activos, completados }

enum FaseHistorial { cargando, listo, error }

/// Hectáreas fumigadas en un mes, para el gráfico del historial.
class HectareasDelMes {
  const HectareasDelMes({required this.mes, required this.hectareas});

  /// Primer día del mes.
  final DateTime mes;
  final Decimal hectareas;
}

class HistorialEstado {
  const HistorialEstado({
    required this.fase,
    this.servicios = const [],
    this.filtro = FiltroHistorial.todos,
    this.sinConexion = false,
    this.resumen,
    this.hayMas = false,
    this.cargandoMas = false,
    this.errorPagina,
  });

  final FaseHistorial fase;

  /// Las solicitudes ya cargadas, de la más reciente a la más antigua.
  final List<Solicitud> servicios;

  /// Lo que el servidor calcula sobre todas las solicitudes (cifras de los
  /// filtros y de la cabecera); `null` si no lo entregó y entonces se
  /// calcula sobre lo cargado.
  final ResumenSolicitudes? resumen;

  /// Quedan páginas por pedir.
  final bool hayMas;
  final bool cargandoMas;

  /// Mensaje si falló la página que seguía (lo cargado se conserva).
  final String? errorPagina;
  final FiltroHistorial filtro;
  final bool sinConexion;

  List<Solicitud> get visibles => [
    for (final s in servicios)
      if (_entra(s, filtro)) s,
  ];

  /// Cuántas solicitudes deja ver [filtro], para su cifra en el filtro.
  int cantidad(FiltroHistorial filtro) {
    final r = resumen;
    if (r != null) {
      return switch (filtro) {
        FiltroHistorial.todos => r.todas,
        FiltroHistorial.activos => r.activas,
        FiltroHistorial.completados => r.terminadas,
      };
    }
    return servicios.where((s) => _entra(s, filtro)).length;
  }

  static bool _entra(Solicitud s, FiltroHistorial filtro) => switch (filtro) {
    FiltroHistorial.todos => true,
    FiltroHistorial.activos => s.estado.activa,
    FiltroHistorial.completados =>
      s.estado == EstadoSolicitud.finalizada ||
          s.estado == EstadoSolicitud.calificada,
  };

  /// Las que ya terminaron el trabajo: finalizadas y calificadas.
  Iterable<Solicitud> get _completados => servicios.where(
    (s) =>
        s.estado == EstadoSolicitud.finalizada ||
        s.estado == EstadoSolicitud.calificada,
  );

  int get totalCompletados => resumen?.terminadas ?? _completados.length;

  /// Superficie fumigada en los servicios completados, decimal exacto.
  Decimal get hectareasFumigadas =>
      resumen?.hectareasFumigadas ??
      _completados.fold(
        Decimal.zero,
        (a, s) => a + (s.hectareasEjecutadas ?? Decimal.zero),
      );

  /// Hectáreas fumigadas en cada uno de los últimos [meses] meses hasta
  /// [hasta], del más antiguo al más reciente. Los meses sin servicios van
  /// en cero para que el gráfico no salte.
  List<HectareasDelMes> hectareasPorMes({
    required DateTime hasta,
    int meses = 6,
  }) {
    final resultado = <HectareasDelMes>[];
    for (var i = meses - 1; i >= 0; i--) {
      final mes = DateTime(hasta.year, hasta.month - i);
      final delServidor = resumen;
      if (delServidor != null) {
        resultado.add(
          HectareasDelMes(mes: mes, hectareas: delServidor.hectareasDe(mes)),
        );
        continue;
      }
      final suma = _completados
          .where(
            (s) =>
                s.ventanaDesde.year == mes.year &&
                s.ventanaDesde.month == mes.month,
          )
          .fold(
            Decimal.zero,
            (a, s) => a + (s.hectareasEjecutadas ?? Decimal.zero),
          );
      resultado.add(HectareasDelMes(mes: mes, hectareas: suma));
    }
    return resultado;
  }

  HistorialEstado copiarCon({
    FaseHistorial? fase,
    List<Solicitud>? servicios,
    FiltroHistorial? filtro,
    bool? sinConexion,
    ResumenSolicitudes? resumen,
    bool? hayMas,
    bool? cargandoMas,
    String? Function()? errorPagina,
  }) => HistorialEstado(
    fase: fase ?? this.fase,
    servicios: servicios ?? this.servicios,
    filtro: filtro ?? this.filtro,
    sinConexion: sinConexion ?? this.sinConexion,
    resumen: resumen ?? this.resumen,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
  );
}

/// Historial de solicitudes del cliente: pide la primera página al abrir,
/// la siguiente al acercarse al final de la lista y vuelve a la primera
/// cuando algo cambia o el cliente desliza para refrescar. El filtro solo
/// elige qué se ve de lo ya cargado; las cifras vienen del servidor.
class HistorialCubit extends Cubit<HistorialEstado> {
  HistorialCubit(this._repositorio)
    : super(const HistorialEstado(fase: FaseHistorial.cargando)) {
    _suscripcion = _repositorio.alCambiar.listen((_) => refrescar());
    cargarInicial();
  }

  final SolicitudesRepositorio _repositorio;
  StreamSubscription<void>? _suscripcion;
  Object? _siguiente;
  int _generacion = 0;

  /// Primera página; con datos ya cargados los conserva si falla.
  Future<void> cargarInicial() async {
    final generacion = ++_generacion;
    try {
      final r = await _repositorio.pagina();
      if (isClosed || generacion != _generacion) return;
      _siguiente = r.pagina.siguiente;
      emit(
        HistorialEstado(
          fase: FaseHistorial.listo,
          servicios: r.pagina.items,
          filtro: state.filtro,
          resumen: r.resumen,
          hayMas: r.pagina.hayMas,
        ),
      );
      _siFaltanParaElFiltro();
    } on Object catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          // Con datos ya cargados se conserva lo último conocido.
          fase: state.servicios.isEmpty
              ? FaseHistorial.error
              : FaseHistorial.listo,
          sinConexion: e is SinConexion,
          cargandoMas: false,
        ),
      );
    }
  }

  /// Pull-to-refresh y cambios: vuelve a la primera página.
  Future<void> refrescar() => cargarInicial();

  /// Pide la página que sigue; sirve también de «Reintentar» tras un error
  /// de página.
  Future<void> cargarMas() async {
    if (state.cargandoMas ||
        !state.hayMas ||
        state.fase != FaseHistorial.listo) {
      return;
    }
    final generacion = _generacion;
    emit(state.copiarCon(cargandoMas: true, errorPagina: () => null));
    try {
      final r = await _repositorio.pagina(desde: _siguiente);
      if (isClosed || generacion != _generacion) return;
      _siguiente = r.pagina.siguiente;
      final conocidas = {for (final s in state.servicios) s.id};
      emit(
        state.copiarCon(
          servicios: [
            ...state.servicios,
            for (final s in r.pagina.items)
              if (!conocidas.contains(s.id)) s,
          ],
          resumen: r.resumen,
          hayMas: r.pagina.hayMas,
          cargandoMas: false,
        ),
      );
      _siFaltanParaElFiltro();
    } on Object catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          cargandoMas: false,
          errorPagina: () => e is SinConexion
              ? 'Sin conexión. Revisa tu señal e intenta de nuevo.'
              : 'No pudimos cargar más solicitudes. Intenta de nuevo.',
        ),
      );
    }
  }

  void filtrar(FiltroHistorial filtro) {
    emit(state.copiarCon(filtro: filtro));
    _siFaltanParaElFiltro();
  }

  /// Si el filtro no deja ver nada de lo cargado pero quedan páginas, pide
  /// la siguiente: sin ítems no hay desplazamiento que lo dispare.
  void _siFaltanParaElFiltro() {
    if (state.fase == FaseHistorial.listo &&
        state.hayMas &&
        state.visibles.isEmpty &&
        state.errorPagina == null) {
      unawaited(cargarMas());
    }
  }

  void reintentar() {
    if (state.servicios.isEmpty) {
      emit(state.copiarCon(fase: FaseHistorial.cargando, sinConexion: false));
    }
    cargarInicial();
  }

  @override
  Future<void> close() async {
    await _suscripcion?.cancel();
    return super.close();
  }
}
