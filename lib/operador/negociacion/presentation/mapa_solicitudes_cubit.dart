import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

/// [enEspera]: el servidor respondió `403 cuenta_en_espera` (ADR 0066).
enum EstadoMapa { cargando, listo, sinRed, error, enEspera }

class MapaSolicitudesEstado {
  const MapaSolicitudesEstado({
    this.estado = EstadoMapa.cargando,
    this.filtros = const FiltrosMapa(),
    this.solicitudes = const [],
    this.seleccionada,
    this.mensaje,
    this.motivoEspera,
    this.hayMas = false,
    this.cargandoMas = false,
  });

  final EstadoMapa estado;
  final FiltrosMapa filtros;
  final List<SolicitudAbierta> solicitudes;

  /// La solicitud resaltada en el mapa y la lista.
  final int? seleccionada;
  final String? mensaje;

  /// Lo que escribió el administrador en el `403 cuenta_en_espera`.
  final String? motivoEspera;
  final bool hayMas;
  final bool cargandoMas;

  MapaSolicitudesEstado copiarCon({
    EstadoMapa? estado,
    FiltrosMapa? filtros,
    List<SolicitudAbierta>? solicitudes,
    int? Function()? seleccionada,
    String? Function()? mensaje,
    String? Function()? motivoEspera,
    bool? hayMas,
    bool? cargandoMas,
  }) => MapaSolicitudesEstado(
    estado: estado ?? this.estado,
    filtros: filtros ?? this.filtros,
    solicitudes: solicitudes ?? this.solicitudes,
    seleccionada: seleccionada != null ? seleccionada() : this.seleccionada,
    mensaje: mensaje != null ? mensaje() : this.mensaje,
    motivoEspera: motivoEspera != null ? motivoEspera() : this.motivoEspera,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
  );

  int get totalSolicitudes => solicitudes.length;
}

/// El mapa de solicitudes abiertas: lectura en línea con filtros del usuario,
/// hectáreas y precio. Al cargar, avisa con una notificación local si hay
/// solicitudes nuevas que encajan con las preferencias del operador.
class MapaSolicitudesCubit extends Cubit<MapaSolicitudesEstado> {
  MapaSolicitudesCubit(this._mercado, {AvisadorSolicitudesNuevas? avisador})
    : _avisador = avisador,
      super(const MapaSolicitudesEstado());

  final MercadoRepositorio _mercado;
  final AvisadorSolicitudesNuevas? _avisador;

  String? _cursor;

  Future<void> cargar() async {
    emit(state.copiarCon(estado: EstadoMapa.cargando, mensaje: () => null));
    await _consultar(state.filtros, avisar: true);
  }

  /// Recarga en silencio ante un cambio del bus: conserva lo que se ve y, si
  /// falla, no cambia nada.
  Future<void> refrescar() async {
    // La cuenta pudo salir de «en espera»: se vuelve a preguntar.
    if (state.estado == EstadoMapa.enEspera) return _consultar(state.filtros);
    if (state.estado != EstadoMapa.listo) return;
    try {
      final pagina = await _mercado.solicitudes(state.filtros);
      if (isClosed) return;
      _cursor = pagina.siguienteCursor;
      emit(
        state.copiarCon(
          solicitudes: pagina.solicitudes,
          hayMas: _cursor != null,
        ),
      );
    } on FallaMarketplace {
      // Se conserva lo que ya se ve.
    }
  }

  Future<void> aplicarFiltros(FiltrosMapa filtros) async {
    emit(
      state.copiarCon(
        filtros: filtros,
        estado: EstadoMapa.cargando,
        seleccionada: () => null,
      ),
    );
    await _consultar(filtros);
  }

  void seleccionar(int? id) => emit(state.copiarCon(seleccionada: () => id));

  Future<void> cargarMas() async {
    final cursor = _cursor;
    if (cursor == null || state.cargandoMas) return;
    emit(state.copiarCon(cargandoMas: true));
    try {
      final pagina = await _mercado.solicitudes(state.filtros, cursor: cursor);
      _cursor = pagina.siguienteCursor;
      emit(
        state.copiarCon(
          solicitudes: [...state.solicitudes, ...pagina.solicitudes],
          hayMas: _cursor != null,
          cargandoMas: false,
        ),
      );
    } on FallaMarketplace {
      emit(state.copiarCon(cargandoMas: false));
    }
  }

  Future<void> _consultar(FiltrosMapa filtros, {bool avisar = false}) async {
    try {
      final pagina = await _mercado.solicitudes(filtros);
      if (isClosed) return;
      _cursor = pagina.siguienteCursor;
      emit(
        state.copiarCon(
          estado: EstadoMapa.listo,
          solicitudes: pagina.solicitudes,
          hayMas: _cursor != null,
        ),
      );
      if (avisar) unawaited(_avisar());
    } on SinConexion {
      if (!isClosed) emit(state.copiarCon(estado: EstadoMapa.sinRed));
    } on OperacionRechazada catch (e) {
      if (isClosed) return;
      if (e.motivo == 'cuenta_en_espera') {
        final motivo = e.detalle?['motivo'];
        emit(
          state.copiarCon(
            estado: EstadoMapa.enEspera,
            motivoEspera: () => motivo is String && motivo.trim().isNotEmpty
                ? motivo.trim()
                : null,
          ),
        );
      } else {
        emit(
          state.copiarCon(estado: EstadoMapa.error, mensaje: () => e.mensaje),
        );
      }
    }
  }

  /// El aviso local es un extra: si falla, el mapa no se entera.
  Future<void> _avisar() async {
    try {
      await _avisador?.revisar();
    } on Object {
      // Sin red o sin permiso de notificaciones: no es un error del mapa.
    }
  }
}
