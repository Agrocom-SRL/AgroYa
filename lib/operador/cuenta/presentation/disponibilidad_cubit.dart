import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

class DisponibilidadEstado {
  const DisponibilidadEstado({
    this.cargando = true,
    this.error = false,
    this.sinRed = false,
    this.propia,
    this.proveedor,
    this.conEncargado = false,
    this.preferencias = const PreferenciasAviso(),
    this.cambiando = false,
    this.aviso,
  });

  final bool cargando;
  final bool error;
  final bool sinRed;
  final EstadoDisponibilidad? propia;
  final EstadoDisponibilidad? proveedor;

  /// Operador vinculado: solo él tiene un encargado que avisar.
  final bool conEncargado;

  /// Parámetros de aviso del contrato vigente (solo lectura aquí; se editan
  /// en «Avisos»).
  final PreferenciasAviso preferencias;
  final bool cambiando;
  final String? aviso;

  /// El proveedor del que dependes está ocupado: tampoco recibes avisos aunque tú estés
  /// disponible.
  bool get proveedorOcupado =>
      conEncargado &&
      proveedor != null &&
      proveedor!.valor != Disponibilidad.disponible;

  DisponibilidadEstado copiarCon({
    bool? cargando,
    bool? error,
    bool? sinRed,
    EstadoDisponibilidad? propia,
    EstadoDisponibilidad? proveedor,
    bool? conEncargado,
    PreferenciasAviso? preferencias,
    bool? cambiando,
    String? Function()? aviso,
  }) => DisponibilidadEstado(
    cargando: cargando ?? this.cargando,
    error: error ?? this.error,
    sinRed: sinRed ?? this.sinRed,
    propia: propia ?? this.propia,
    proveedor: proveedor ?? this.proveedor,
    conEncargado: conEncargado ?? this.conEncargado,
    preferencias: preferencias ?? this.preferencias,
    cambiando: cambiando ?? this.cambiando,
    aviso: aviso != null ? aviso() : this.aviso,
  );
}

/// El interruptor de disponibilidad. Cambiarlo es una llamada en línea: sin
/// red no cambia y la pantalla lo dice (ADR 0023).
class DisponibilidadCubit extends Cubit<DisponibilidadEstado> {
  DisponibilidadCubit(this._repositorio, this._avisos, this._l10n)
    : super(const DisponibilidadEstado());

  final CuentaProveedorRepositorio _repositorio;

  /// Opcional: sin él no se muestran los parámetros de aviso.
  final AvisosRepositorio? _avisos;
  final AppLocalizations _l10n;

  Future<void> cargar() async {
    emit(state.copiarCon(cargando: true, error: false, sinRed: false));
    // Las tres lecturas salen a la vez; la de «Mis datos» no retrasa la
    // pantalla ni la rompe si falla.
    final encargado = Future.sync(
      _repositorio.tieneEncargado,
    ).then<bool>((v) => v, onError: (Object _) => false);
    final avisos = _leerAvisos();
    try {
      final cuenta = await _repositorio.estado();
      final prefs = await avisos;
      if (isClosed) return;
      emit(
        state.copiarCon(
          cargando: false,
          propia: cuenta.disponibilidad,
          proveedor: cuenta.disponibilidadProveedor,
          preferencias: prefs,
        ),
      );
      final conEncargado = await encargado;
      if (!isClosed) emit(state.copiarCon(conEncargado: conEncargado));
    } on SinConexion {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, error: true, sinRed: true));
      }
    } on OperacionRechazada {
      if (!isClosed) emit(state.copiarCon(cargando: false, error: true));
    }
  }

  /// Los parámetros son un resumen: sin ellos la pantalla sigue útil.
  Future<PreferenciasAviso?> _leerAvisos() async {
    try {
      return await _avisos?.leer();
    } on Object {
      return null;
    }
  }

  Future<void> cambiar(Disponibilidad valor) async {
    final actual = state.propia;
    if (state.cambiando || actual == null || actual.valor == valor) return;
    emit(state.copiarCon(cambiando: true, aviso: () => null));
    try {
      final nueva = await _repositorio.cambiarDisponibilidad(valor);
      // El estado del encargado se relee: el aviso no puede quedar viejo.
      EstadoDisponibilidad? delProveedor;
      if (state.conEncargado) {
        try {
          delProveedor = (await _repositorio.estado()).disponibilidadProveedor;
        } on FallaMarketplace {
          // El cambio propio ya quedó; se relee al volver a abrir.
        }
      }
      if (!isClosed) {
        emit(
          state.copiarCon(
            cambiando: false,
            propia: nueva,
            proveedor: delProveedor,
          ),
        );
      }
    } on SinConexion {
      if (!isClosed) {
        emit(
          state.copiarCon(
            cambiando: false,
            aviso: () => _l10n.disponibilidadSinRed,
          ),
        );
      }
    } on OperacionRechazada catch (e) {
      if (!isClosed) {
        emit(state.copiarCon(cambiando: false, aviso: () => e.mensaje));
      }
    }
  }
}
