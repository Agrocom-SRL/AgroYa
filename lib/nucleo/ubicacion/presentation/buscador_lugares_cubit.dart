import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/buscador_lugares.dart';
import '../domain/lugar.dart';

/// Estado del buscador de lugares sobre un mapa.
class EstadoBuscadorLugares {
  const EstadoBuscadorLugares({
    this.texto = '',
    this.resultados = const [],
    this.buscado = false,
    this.fallo = false,
  });

  /// Lo que la persona escribió.
  final String texto;
  final List<Lugar> resultados;

  /// Ya se buscó [texto] (con suficientes letras): una lista vacía es «sin
  /// resultados», no «todavía no buscó».
  final bool buscado;

  /// No se pudo leer el índice.
  final bool fallo;

  bool get sinResultados => buscado && !fallo && resultados.isEmpty;
}

/// Busca lugares a medida que la persona escribe. El índice es local, así
/// que no espera pausas entre teclas; si dos búsquedas se cruzan, queda la
/// del último texto.
class BuscadorLugaresCubit extends Cubit<EstadoBuscadorLugares> {
  BuscadorLugaresCubit(this._buscador) : super(const EstadoBuscadorLugares());

  final BuscadorLugares _buscador;
  int _vuelta = 0;

  Future<void> buscar(String texto) async {
    final vuelta = ++_vuelta;
    final suficiente =
        texto.replaceAll(RegExp(r'\s'), '').length >=
        IndiceLugares.minimoCaracteres;
    if (!suficiente) {
      emit(EstadoBuscadorLugares(texto: texto));
      return;
    }
    emit(
      EstadoBuscadorLugares(
        texto: texto,
        resultados: state.resultados,
        buscado: state.buscado,
      ),
    );
    try {
      final resultados = await _buscador.buscar(texto);
      if (isClosed || vuelta != _vuelta) return;
      emit(
        EstadoBuscadorLugares(
          texto: texto,
          resultados: resultados,
          buscado: true,
        ),
      );
    } on Object {
      if (isClosed || vuelta != _vuelta) return;
      emit(EstadoBuscadorLugares(texto: texto, buscado: true, fallo: true));
    }
  }

  /// La persona eligió un lugar: el campo queda con su nombre y la lista se
  /// cierra.
  void elegir(Lugar lugar) {
    _vuelta++;
    emit(EstadoBuscadorLugares(texto: lugar.nombre));
  }

  void limpiar() {
    _vuelta++;
    emit(const EstadoBuscadorLugares());
  }
}
