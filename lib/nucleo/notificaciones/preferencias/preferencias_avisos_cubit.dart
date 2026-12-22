import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/api_excepcion.dart';
import '../domain/preferencias_de_avisos.dart';

/// Aviso de la validación previa al envío del horario de silencio.
const mensajeHorasIguales =
    'La hora de inicio y la de fin no pueden ser iguales.';

enum CargaPreferencias { cargando, lista, error }

class PreferenciasAvisosEstado {
  const PreferenciasAvisosEstado({
    this.carga = CargaPreferencias.cargando,
    this.preferencias,
    this.fallosAlGuardar = 0,
    this.mensajeError,
  });

  final CargaPreferencias carga;
  final PreferenciasDeAvisos? preferencias;

  /// Cuántas veces falló un guardado; la pantalla avisa en cada aumento.
  final int fallosAlGuardar;

  /// Texto del último fallo al guardar (el que dio el servidor en un 422 o
  /// el de la validación local); `null` es el texto genérico.
  final String? mensajeError;

  PreferenciasAvisosEstado copiarCon({
    CargaPreferencias? carga,
    PreferenciasDeAvisos? preferencias,
    int? fallosAlGuardar,
    String? mensajeError,
    bool quitarMensaje = false,
  }) => PreferenciasAvisosEstado(
    carga: carga ?? this.carga,
    preferencias: preferencias ?? this.preferencias,
    fallosAlGuardar: fallosAlGuardar ?? this.fallosAlGuardar,
    mensajeError: quitarMensaje ? null : (mensajeError ?? this.mensajeError),
  );
}

/// Carga las preferencias de avisos del servidor y guarda cada cambio al
/// momento: el interruptor se mueve enseguida (optimista) y, si el servidor
/// lo rechaza o no hay red, vuelve a su valor. El servidor decide qué
/// categorías hay; la app solo las pinta.
class PreferenciasAvisosCubit extends Cubit<PreferenciasAvisosEstado> {
  PreferenciasAvisosCubit(this._repositorio)
    : super(const PreferenciasAvisosEstado());

  final PreferenciasDeAvisosRepositorio _repositorio;

  Future<void> cargar() async {
    emit(const PreferenciasAvisosEstado());
    try {
      final p = await _repositorio.leer();
      if (isClosed) return;
      emit(
        PreferenciasAvisosEstado(
          carga: CargaPreferencias.lista,
          preferencias: p,
        ),
      );
    } on Object {
      if (!isClosed) {
        emit(const PreferenciasAvisosEstado(carga: CargaPreferencias.error));
      }
    }
  }

  Future<void> cambiarGeneral(bool valor) async {
    final actual = state.preferencias;
    if (actual == null || actual.general == valor) return;
    emit(state.copiarCon(preferencias: actual.conGeneral(valor)));
    await _guardar(
      () => _repositorio.guardar(general: valor),
      revertir: (p) => p.conGeneral(!valor),
    );
  }

  /// Guarda el horario de silencio en el servidor; si lo rechaza (por
  /// ejemplo, `desde` igual a `hasta`) vuelve al anterior.
  Future<void> cambiarSilencio(SilencioDeAvisos nuevo) async {
    final actual = state.preferencias;
    if (actual == null || actual.silencio == nuevo) return;
    if (nuevo.desde == nuevo.hasta) {
      emit(
        state.copiarCon(
          fallosAlGuardar: state.fallosAlGuardar + 1,
          mensajeError: mensajeHorasIguales,
        ),
      );
      return;
    }
    final antes = actual.silencio;
    emit(state.copiarCon(preferencias: actual.conSilencio(nuevo)));
    await _guardar(
      () => _repositorio.guardar(silencio: nuevo),
      revertir: (p) => p.conSilencio(antes),
    );
  }

  Future<void> cambiarCategoria(String id, {required bool activo}) async {
    final actual = state.preferencias;
    if (actual == null) return;
    final categoria = actual.categorias.where((c) => c.id == id).firstOrNull;
    if (categoria == null || categoria.activo == activo) return;
    emit(
      state.copiarCon(preferencias: actual.conCategoria(id, activo: activo)),
    );
    await _guardar(
      () => _repositorio.guardar(categorias: {id: activo}),
      revertir: (p) => p.conCategoria(id, activo: !activo),
    );
  }

  Future<void> _guardar(
    Future<PreferenciasDeAvisos> Function() enviar, {
    required PreferenciasDeAvisos Function(PreferenciasDeAvisos) revertir,
  }) async {
    try {
      final guardadas = await enviar();
      if (!isClosed) emit(state.copiarCon(preferencias: guardadas));
    } on Object catch (e) {
      final p = state.preferencias;
      if (isClosed || p == null) return;
      // Se revierte solo lo que este cambio tocó: otro cambio en vuelo no se
      // pisa.
      emit(
        state.copiarCon(
          preferencias: revertir(p),
          fallosAlGuardar: state.fallosAlGuardar + 1,
          mensajeError: _mensajeDelServidor(e),
          quitarMensaje: _mensajeDelServidor(e) == null,
        ),
      );
    }
  }

  /// El `message` de un 422 del servidor, si vino.
  static String? _mensajeDelServidor(Object e) {
    if (e is! ApiExcepcionServidor || e.codigo != 422) return null;
    final cuerpo = e.cuerpo;
    if (cuerpo is Map && cuerpo['message'] is String) {
      final m = (cuerpo['message'] as String).trim();
      if (m.isNotEmpty) return m;
    }
    return null;
  }
}
