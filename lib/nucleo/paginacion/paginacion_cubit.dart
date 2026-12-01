import 'package:flutter_bloc/flutter_bloc.dart';

import '../marketplace/dominio/falla.dart';
import '../ui/componentes/lista_paginada_campo.dart';
import 'pagina_de.dart';

/// Estado de una lista que se trae por páginas.
class EstadoPaginacion<T> {
  const EstadoPaginacion({
    this.items = const [],
    this.cargandoInicial = true,
    this.cargandoMas = false,
    this.hayMas = true,
    this.errorInicial,
    this.errorPagina,
    this.sinRed = false,
  });

  final List<T> items;
  final bool cargandoInicial;
  final bool cargandoMas;
  final bool hayMas;
  final String? errorInicial;
  final String? errorPagina;
  final bool sinRed;

  EstadoPaginacion<T> copiarCon({
    List<T>? items,
    bool? cargandoMas,
    bool? hayMas,
    String? Function()? errorPagina,
  }) => EstadoPaginacion<T>(
    items: items ?? this.items,
    cargandoInicial: cargandoInicial,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    hayMas: hayMas ?? this.hayMas,
    errorInicial: errorInicial,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
    sinRed: sinRed,
  );

  /// Lo que pinta [ListaPaginadaCampo].
  EstadoListaPaginadaCampo<T> paraLista() => EstadoListaPaginadaCampo<T>(
    items: items,
    cargandoInicial: cargandoInicial,
    cargandoMas: cargandoMas,
    hayMasPaginas: hayMas,
    errorInicial: errorInicial,
    errorPagina: errorPagina,
    sinRed: sinRed,
  );
}

/// Lleva una lista paginada: pide la primera página, la siguiente cuando la
/// lista se acerca al final, y la reinicia al refrescar. Nunca lanza dos
/// pedidos a la vez y descarta la respuesta de una carga que un refresco
/// dejó atrás.
class PaginacionCubit<T> extends Cubit<EstadoPaginacion<T>> {
  /// Con [inicial] la lista arranca ya con su primera página (la que otra
  /// pantalla ya pidió) y no la vuelve a pedir hasta [refrescar].
  PaginacionCubit(
    this._cargar, {
    PaginaDe<T>? inicial,
    this.mensajeDeError = 'No pudimos cargar la lista. Intenta de nuevo.',
  }) : _siguiente = inicial?.siguiente,
       super(
         inicial == null
             ? const EstadoPaginacion()
             : EstadoPaginacion<T>(
                 items: inicial.items,
                 cargandoInicial: false,
                 hayMas: inicial.hayMas,
               ),
       );

  final CargadorDePagina<T> _cargar;

  /// Texto del error cuando la falla no trae uno propio.
  final String mensajeDeError;

  Object? _siguiente;
  int _generacion = 0;

  /// Primera página; descarta lo que hubiera.
  Future<void> cargarInicial() async {
    final generacion = ++_generacion;
    _siguiente = null;
    emit(const EstadoPaginacion());
    try {
      final pagina = await _cargar(null);
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      emit(
        EstadoPaginacion<T>(
          items: pagina.items,
          cargandoInicial: false,
          hayMas: pagina.hayMas,
        ),
      );
    } on Object catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(
        EstadoPaginacion<T>(
          cargandoInicial: false,
          hayMas: false,
          sinRed: e is SinConexion,
          errorInicial: e is SinConexion ? null : _mensaje(e),
        ),
      );
    }
  }

  /// Pull-to-refresh: vuelve a la primera página.
  Future<void> refrescar() => cargarInicial();

  /// Pide la página siguiente; no hace nada si ya hay un pedido en curso, si
  /// no hay más páginas o si la primera aún no llegó. Tras un error de página
  /// sirve también de «Reintentar».
  Future<void> cargarMas() async {
    if (state.cargandoMas ||
        state.cargandoInicial ||
        !state.hayMas ||
        state.sinRed ||
        state.errorInicial != null) {
      return;
    }
    final generacion = _generacion;
    emit(state.copiarCon(cargandoMas: true, errorPagina: () => null));
    try {
      final pagina = await _cargar(_siguiente);
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      emit(
        state.copiarCon(
          items: [...state.items, ...pagina.items],
          cargandoMas: false,
          hayMas: pagina.hayMas,
        ),
      );
    } on Object catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(state.copiarCon(cargandoMas: false, errorPagina: () => _mensaje(e)));
    }
  }

  String _mensaje(Object e) => e is OperacionRechazada && e.mensaje.isNotEmpty
      ? e.mensaje
      : mensajeDeError;
}
