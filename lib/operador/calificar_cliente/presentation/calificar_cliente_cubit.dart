import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';

class CalificarClienteEstado {
  const CalificarClienteEstado({
    this.cargando = true,
    this.estado,
    this.falla,
    this.estrellas = 0,
    this.etiquetas = const {},
    this.comentario = '',
    this.enviando = false,
    this.fallaEnvio,
    this.enviada = false,
  });

  final bool cargando;

  /// Lo que dice el servidor del trabajo; nulo mientras no se leyó.
  final EstadoCalificacionCliente? estado;

  /// No se pudo leer el estado.
  final FallaMarketplace? falla;

  /// De 1 a 5; 0 mientras no eligió.
  final int estrellas;
  final Set<String> etiquetas;
  final String comentario;
  final bool enviando;

  /// Por qué falló el último envío.
  final FallaMarketplace? fallaEnvio;

  /// La calificación se registró en esta pantalla.
  final bool enviada;

  bool get puedeEnviar =>
      estrellas > 0 && !enviando && (estado?.puedeCalificar ?? false);

  CalificarClienteEstado copiar({
    bool? cargando,
    EstadoCalificacionCliente? estado,
    FallaMarketplace? Function()? falla,
    int? estrellas,
    Set<String>? etiquetas,
    String? comentario,
    bool? enviando,
    FallaMarketplace? Function()? fallaEnvio,
    bool? enviada,
  }) => CalificarClienteEstado(
    cargando: cargando ?? this.cargando,
    estado: estado ?? this.estado,
    falla: falla != null ? falla() : this.falla,
    estrellas: estrellas ?? this.estrellas,
    etiquetas: etiquetas ?? this.etiquetas,
    comentario: comentario ?? this.comentario,
    enviando: enviando ?? this.enviando,
    fallaEnvio: fallaEnvio != null ? fallaEnvio() : this.fallaEnvio,
    enviada: enviada ?? this.enviada,
  );
}

/// El proveedor califica al cliente de un trabajo: estrellas, etiquetas del
/// catálogo que entrega el servidor y comentario opcional. Todo en línea; el
/// plazo y si se puede calificar lo decide el servidor.
class CalificarClienteCubit extends Cubit<CalificarClienteEstado> {
  CalificarClienteCubit(this._repositorio, this.solicitudId)
    : super(const CalificarClienteEstado());

  final CalificarClienteRepositorio _repositorio;
  final int solicitudId;

  static const largoMaximoComentario = 500;

  Future<void> cargar() async {
    emit(state.copiar(cargando: true, falla: () => null));
    try {
      final estado = await _repositorio.estado(solicitudId);
      if (isClosed) return;
      emit(state.copiar(cargando: false, estado: estado));
    } on FallaMarketplace catch (e) {
      if (!isClosed) emit(state.copiar(cargando: false, falla: () => e));
    }
  }

  void elegirEstrellas(int estrellas) {
    if (state.enviando) return;
    emit(state.copiar(estrellas: estrellas.clamp(1, 5)));
  }

  void alternarEtiqueta(String codigo) {
    if (state.enviando) return;
    final nuevas = {...state.etiquetas};
    if (!nuevas.remove(codigo)) nuevas.add(codigo);
    emit(state.copiar(etiquetas: nuevas));
  }

  void cambiarComentario(String texto) {
    if (state.enviando) return;
    emit(state.copiar(comentario: texto));
  }

  Future<void> enviar() async {
    if (!state.puedeEnviar) return;
    emit(state.copiar(enviando: true, fallaEnvio: () => null));
    try {
      final dada = await _repositorio.calificar(
        solicitudId,
        estrellas: state.estrellas,
        etiquetas: state.etiquetas,
        comentario: state.comentario,
      );
      if (isClosed) return;
      final antes = state.estado!;
      emit(
        state.copiar(
          enviando: false,
          enviada: true,
          estado: EstadoCalificacionCliente(
            puedeCalificar: false,
            plazoDias: antes.plazoDias,
            etiquetas: antes.etiquetas,
            venceEn: antes.venceEn,
            nombreCliente: antes.nombreCliente,
            calificacion: dada,
          ),
        ),
      );
    } on FallaMarketplace catch (e) {
      if (isClosed) return;
      emit(state.copiar(enviando: false, fallaEnvio: () => e));
      // `409`: ya estaba calificado; se lee lo que quedó guardado.
      if (e is OperacionRechazada && e.codigo == 409) await cargar();
    }
  }
}
