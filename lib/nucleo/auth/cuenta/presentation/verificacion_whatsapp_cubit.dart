import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/cuenta_seguridad.dart';

enum EtapaVerificacionWhatsapp {
  /// Pidiendo el código al servidor.
  iniciando,

  /// Código a la vista; se sondea mientras la pantalla está visible.
  esperando,

  /// El servidor confirmó el teléfono. En el registro trae [token].
  verificada,

  /// El código venció: se ofrece generar otro.
  vencida,

  /// No se pudo iniciar (sin red, límite, canal caído); ver [falla].
  fallo,
}

class VerificacionWhatsappEstado {
  const VerificacionWhatsappEstado({
    this.etapa = EtapaVerificacionWhatsapp.iniciando,
    this.verificacion,
    this.falla,
    this.token,
    this.esperaSegundos = 0,
  });

  final EtapaVerificacionWhatsapp etapa;
  final VerificacionIniciada? verificacion;
  final CuentaFalla? falla;

  /// Token de verificación del registro; solo vive en memoria.
  final String? token;

  /// Segundos de espera de un `429` (`Retry-After`), si lo hubo.
  final int esperaSegundos;

  @override
  bool operator ==(Object other) =>
      other is VerificacionWhatsappEstado &&
      other.etapa == etapa &&
      other.verificacion == verificacion &&
      other.falla == falla &&
      other.token == token &&
      other.esperaSegundos == esperaSegundos;

  @override
  int get hashCode =>
      Object.hash(etapa, verificacion, falla, token, esperaSegundos);
}

/// Verificación del teléfono por WhatsApp «a la inversa» (ADR 0071), la del
/// registro y la de una cuenta existente: pide el código, y mientras la
/// pantalla está visible sondea al servidor cada [intervalo]. Con
/// [pausar] (la app pasa a segundo plano) deja de sondear y con [reanudar]
/// consulta de inmediato, que es justo cuando la persona vuelve de WhatsApp.
/// Un `429` en el sondeo espera lo que dice `Retry-After`.
class VerificacionWhatsappCubit extends Cubit<VerificacionWhatsappEstado> {
  VerificacionWhatsappCubit({
    required Future<VerificacionIniciada> Function() iniciar,
    required Future<ConsultaVerificacion> Function(String id) consultar,
    this.intervalo = const Duration(seconds: 3),
  }) : _iniciar = iniciar,
       _consultar = consultar,
       super(const VerificacionWhatsappEstado());

  final Future<VerificacionIniciada> Function() _iniciar;
  final Future<ConsultaVerificacion> Function(String id) _consultar;
  final Duration intervalo;

  Timer? _temporizador;
  bool _pausado = false;
  bool _consultando = false;

  /// Pide un código nuevo (anula el anterior en el servidor).
  Future<void> iniciar() async {
    _temporizador?.cancel();
    emit(const VerificacionWhatsappEstado());
    try {
      final v = await _iniciar();
      if (isClosed) return;
      emit(
        VerificacionWhatsappEstado(
          etapa: EtapaVerificacionWhatsapp.esperando,
          verificacion: v,
        ),
      );
      _programar(intervalo);
    } on CuentaFalla catch (e) {
      if (isClosed) return;
      emit(
        VerificacionWhatsappEstado(
          etapa: EtapaVerificacionWhatsapp.fallo,
          falla: e,
          esperaSegundos: e is CuentaLimiteExcedido
              ? (e.espera?.inSeconds ?? 0)
              : 0,
        ),
      );
    }
  }

  /// La app pasó a segundo plano: no se sondea.
  void pausar() {
    _pausado = true;
    _temporizador?.cancel();
  }

  /// La persona volvió: se consulta ya, sin esperar el siguiente turno.
  void reanudar() {
    if (!_pausado) return;
    _pausado = false;
    if (state.etapa == EtapaVerificacionWhatsapp.esperando) {
      unawaited(_sondear());
    }
  }

  /// Hay un sondeo en curso o programado (para las pruebas).
  bool get sondeando => _temporizador?.isActive ?? false;

  void _programar(Duration espera) {
    _temporizador?.cancel();
    if (_pausado || isClosed) return;
    _temporizador = Timer(espera, _sondear);
  }

  Future<void> _sondear() async {
    final v = state.verificacion;
    if (_consultando ||
        _pausado ||
        isClosed ||
        v == null ||
        state.etapa != EtapaVerificacionWhatsapp.esperando) {
      return;
    }
    _consultando = true;
    var siguiente = intervalo;
    try {
      final c = await _consultar(v.verificacionId);
      if (isClosed) return;
      switch (c.estado) {
        case EstadoVerificacion.verificada:
          emit(
            VerificacionWhatsappEstado(
              etapa: EtapaVerificacionWhatsapp.verificada,
              verificacion: v,
              token: c.token,
            ),
          );
          return;
        case EstadoVerificacion.vencida:
          emit(
            VerificacionWhatsappEstado(
              etapa: EtapaVerificacionWhatsapp.vencida,
              verificacion: v,
            ),
          );
          return;
        case EstadoVerificacion.pendiente:
          break;
      }
    } on CuentaLimiteExcedido catch (e) {
      // Sondeo demasiado seguido: se respeta `Retry-After`.
      siguiente = e.espera ?? const Duration(seconds: 5);
      if (siguiente < intervalo) siguiente = intervalo;
    } on CuentaSesionVencida catch (e) {
      emit(
        VerificacionWhatsappEstado(
          etapa: EtapaVerificacionWhatsapp.fallo,
          falla: e,
        ),
      );
      return;
    } on CuentaFalla {
      // Sin red un momento: se reintenta en el siguiente turno.
    } finally {
      _consultando = false;
    }
    if (!isClosed && state.etapa == EtapaVerificacionWhatsapp.esperando) {
      _programar(siguiente);
    }
  }

  @override
  Future<void> close() {
    _temporizador?.cancel();
    return super.close();
  }
}
