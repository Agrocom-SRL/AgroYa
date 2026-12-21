import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';

/// En qué punto del recorrido de entrada está la app.
enum EtapaArranque {
  /// Leyendo la sesión guardada (la splash está en pantalla).
  resolviendo,

  /// Primer uso: presentación inicial.
  onboarding,

  /// Sin sesión: portada, ingreso o registro.
  acceso,

  /// Con sesión: navegación principal.
  dentro,

  /// Hay sesión guardada pero no se pudo leer por falta de red: no se pide
  /// ingreso, se ofrece reintentar (ADR 0049).
  sinSenal,

  /// No se pudo leer el estado guardado por otro motivo.
  error,

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión
  /// solo permite conservarla o cerrar sesión.
  enEliminacion,
}

class ArranqueEstado<S extends SesionDeAcceso> {
  const ArranqueEstado(
    this.etapa, {
    this.sesion,
    this.sesionVencida = false,
    this.reintentando = false,
  });

  final EtapaArranque etapa;
  final S? sesion;

  /// Se volvió al acceso porque el servidor rechazó el token (`401`): el
  /// ingreso lo explica.
  final bool sesionVencida;

  /// «Reintentar» de [EtapaArranque.sinSenal] o [EtapaArranque.error] en
  /// curso.
  final bool reintentando;

  @override
  bool operator ==(Object other) =>
      other is ArranqueEstado<S> &&
      other.etapa == etapa &&
      other.sesion == sesion &&
      other.sesionVencida == sesionVencida &&
      other.reintentando == reintentando;

  @override
  int get hashCode => Object.hash(etapa, sesion, sesionVencida, reintentando);

  @override
  String toString() => 'ArranqueEstado($etapa, sesion: $sesion)';
}

/// Decide qué ve la persona al abrir la app y mantiene esa decisión mientras
/// entra, se registra o cierra sesión, en las dos apps (ADR 0060, fase 1b).
/// Vive por encima de la navegación, dentro de la puerta de acceso.
class ArranqueCubit<S extends SesionDeAcceso> extends Cubit<ArranqueEstado<S>> {
  /// Con sesión guardada se entra directo, sin pedir nada más (ADR 0052).
  /// [sesionExpirada] avisa cuando el servidor rechaza el token en pleno uso.
  ArranqueCubit(
    this._acceso, {
    RenovadorSesion? renovarSesion,
    Stream<void>? sesionExpirada,
  }) : _renovarSesion = renovarSesion,
       super(ArranqueEstado<S>(EtapaArranque.resolviendo)) {
    _expiracion = sesionExpirada?.listen((_) {
      if (state.etapa == EtapaArranque.dentro ||
          state.etapa == EtapaArranque.enEliminacion) {
        sesionVencida();
      }
    });
  }

  final AccesoRepositorio<S, Object?> _acceso;

  /// `POST /api/auth/renovar` cuando al token le quedan pocos días; se pide
  /// al abrir con sesión guardada, ya dentro (ADR 0052).
  final RenovadorSesion? _renovarSesion;
  StreamSubscription<void>? _expiracion;

  Future<void> resolver() async {
    emit(ArranqueEstado<S>(EtapaArranque.resolviendo));
    await _leerSesion();
  }

  /// «Reintentar» de [EtapaArranque.sinSenal] o [EtapaArranque.error]: vuelve
  /// a leer la sesión guardada sin pasar por la splash.
  Future<void> reintentar() async {
    if (state.etapa != EtapaArranque.sinSenal &&
        state.etapa != EtapaArranque.error) {
      return;
    }
    emit(ArranqueEstado<S>(state.etapa, reintentando: true));
    await _leerSesion();
  }

  Future<void> _leerSesion() async {
    try {
      final sesion = await _acceso.sesionActual();
      if (isClosed) return;
      if (sesion != null) {
        emit(_estadoDe(sesion));
        await _renovar();
        return;
      }
      final visto = await _acceso.onboardingVisto();
      if (isClosed) return;
      emit(
        ArranqueEstado<S>(
          visto ? EtapaArranque.acceso : EtapaArranque.onboarding,
        ),
      );
    } on ApiExcepcionRed {
      // Sin red al abrir: hay un token guardado, pero no se puede validar. La
      // sesión sigue abierta (solo un `401` la cierra): «Sin señal» con
      // reintento, sin pedir ingreso.
      if (!isClosed) emit(ArranqueEstado<S>(EtapaArranque.sinSenal));
    } on Object {
      if (!isClosed) emit(ArranqueEstado<S>(EtapaArranque.error));
    }
  }

  /// Renueva el token si le quedan pocos días. Una falla no saca a nadie: la
  /// sesión sigue con el token guardado.
  Future<void> _renovar() async {
    try {
      await _renovarSesion?.call();
    } on Object {
      // La sesión sigue con el token guardado.
    }
  }

  void onboardingTerminado() => emit(ArranqueEstado<S>(EtapaArranque.acceso));

  /// La entrada o el registro abrieron la sesión.
  void sesionIniciada(S sesion) => emit(_estadoDe(sesion));

  /// El registro terminó con la sesión ya guardada: se vuelve a leer.
  Future<void> sesionRegistrada() => _leerSesion();

  ArranqueEstado<S> _estadoDe(S sesion) => ArranqueEstado<S>(
    sesion.enEliminacion ? EtapaArranque.enEliminacion : EtapaArranque.dentro,
    sesion: sesion,
  );

  /// «Conservar mi cuenta» funcionó: se vuelve a leer la sesión, ya sin
  /// restricción.
  Future<void> cuentaConservada() => _leerSesion();

  /// El servidor rechazó el token (venció o lo revocaron): se vuelve al
  /// ingreso sin llamar al servidor.
  void sesionVencida() {
    emit(ArranqueEstado<S>(EtapaArranque.acceso, sesionVencida: true));
  }

  Future<void> cerrarSesion() async {
    try {
      await _acceso.cerrarSesion();
    } on Object {
      // Aunque falle la revocación remota, la persona sale de la app.
    }
    if (!isClosed) emit(ArranqueEstado<S>(EtapaArranque.acceso));
  }

  @override
  Future<void> close() {
    _expiracion?.cancel();
    return super.close();
  }
}
