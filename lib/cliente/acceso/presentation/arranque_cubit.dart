import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import '../domain/acceso_repositorio.dart';

/// En qué punto del recorrido de entrada está la app.
enum EtapaArranque {
  /// Leyendo la sesión guardada (la splash está en pantalla).
  resolviendo,

  /// Primer uso: presentación de tres pasos.
  onboarding,

  /// Sin sesión: ingreso o registro.
  acceso,

  /// Con sesión: navegación principal.
  dentro,

  /// No se pudo leer el estado guardado.
  error,

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión
  /// solo permite conservarla o cerrar sesión.
  enEliminacion,
}

class ArranqueEstado {
  const ArranqueEstado(this.etapa, {this.sesion});

  final EtapaArranque etapa;
  final SesionCliente? sesion;

  @override
  bool operator ==(Object other) =>
      other is ArranqueEstado && other.etapa == etapa && other.sesion == sesion;

  @override
  int get hashCode => Object.hash(etapa, sesion);
}

/// Decide qué ve la persona al abrir la app y mantiene esa decisión mientras
/// entra, se registra o cierra sesión. Vive por encima de la navegación.
class ArranqueCubit extends Cubit<ArranqueEstado> {
  /// Con sesión guardada se entra directo, sin pedir nada más (ADR 0052).
  ArranqueCubit(this._acceso, {RenovadorSesion? renovarSesion})
    : _renovarSesion = renovarSesion,
      super(const ArranqueEstado(EtapaArranque.resolviendo));

  final AccesoRepositorio _acceso;

  /// `POST /api/auth/renovar` cuando al token le quedan pocos días; se pide
  /// al abrir con sesión guardada, ya dentro (ADR 0052).
  final RenovadorSesion? _renovarSesion;

  Future<void> resolver() async {
    emit(const ArranqueEstado(EtapaArranque.resolviendo));
    await _leerSesion();
  }

  Future<void> _leerSesion() async {
    try {
      final sesion = await _acceso.sesionActual();
      if (sesion != null) {
        emit(_estadoDe(sesion));
        await _renovar();
        return;
      }
      final visto = await _acceso.onboardingVisto();
      emit(
        ArranqueEstado(visto ? EtapaArranque.acceso : EtapaArranque.onboarding),
      );
    } on Object {
      emit(const ArranqueEstado(EtapaArranque.error));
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

  void onboardingTerminado() =>
      emit(const ArranqueEstado(EtapaArranque.acceso));

  void sesionIniciada(SesionCliente sesion) => emit(_estadoDe(sesion));

  ArranqueEstado _estadoDe(SesionCliente sesion) => ArranqueEstado(
    sesion.enEliminacion ? EtapaArranque.enEliminacion : EtapaArranque.dentro,
    sesion: sesion,
  );

  /// «Conservar mi cuenta» funcionó: se vuelve a leer la sesión, ya sin
  /// restricción.
  Future<void> cuentaConservada() => _leerSesion();

  /// El servidor rechazó el token (venció o lo revocaron): se vuelve al
  /// ingreso sin llamar al servidor.
  void sesionVencida() {
    emit(const ArranqueEstado(EtapaArranque.acceso));
  }

  Future<void> cerrarSesion() async {
    try {
      await _acceso.cerrarSesion();
    } on Object {
      // Aunque falle la revocación remota, la persona sale de la app.
    }
    emit(const ArranqueEstado(EtapaArranque.acceso));
  }
}
