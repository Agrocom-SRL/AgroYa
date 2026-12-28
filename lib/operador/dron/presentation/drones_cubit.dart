import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

sealed class DronesEstado {
  const DronesEstado();
}

final class DronesCargando extends DronesEstado {
  const DronesCargando();
}

final class DronesError extends DronesEstado {
  const DronesError();
}

/// Por qué no se pudo elegir el dron principal (ADR 0064).
enum FallaPrincipal {
  noAprobado,
  enOtroEquipo,
  cuentaNoDisponible,
  noEncontrado,
  soloTitular,
  sinRed,
  otra;

  /// Lee el `codigo` del `409` y, sin él, el código HTTP.
  static FallaPrincipal de(Object error) => switch (error) {
    SinConexion() => sinRed,
    OperacionRechazada(motivo: 'dron_no_aprobado') => noAprobado,
    OperacionRechazada(motivo: 'dron_en_otro_equipo') => enOtroEquipo,
    OperacionRechazada(motivo: 'operador_no_disponible') => cuentaNoDisponible,
    OperacionRechazada(codigo: 404) => noEncontrado,
    OperacionRechazada(codigo: 403 || 422) => soloTitular,
    _ => otra,
  };
}

final class DronesListos extends DronesEstado {
  const DronesListos(this.drones, {this.cambiandoA, this.falla, this.elegido});

  /// El dron que se está marcando como principal, mientras responde el
  /// servidor.
  final String? cambiandoA;

  /// El último intento que falló: en qué dron y por qué.
  final (String dronId, FallaPrincipal causa)? falla;

  /// El dron que el servidor acaba de confirmar como principal.
  final Dron? elegido;

  /// Hay más de un dron aprobado: se puede elegir con cuál ofertar.
  bool get puedeElegir =>
      drones.where((d) => d.aprobacion.habilitado).length > 1;

  /// El principal primero; después los que piden atención (sin aprobar,
  /// batería por agotarse) y luego el resto.
  final List<Dron> drones;
}

/// Los drones del proveedor: los «vehículos» del marketplace.
class DronesCubit extends Cubit<DronesEstado> {
  DronesCubit(this._repositorio) : super(const DronesCargando());

  final DronesRepositorio _repositorio;
  StreamSubscription<List<Dron>>? _sub;

  void iniciar() {
    if (state is! DronesCargando) emit(const DronesCargando());
    _sub?.cancel();
    _sub = _repositorio.observar().listen(
      _poner,
      onError: (Object _) {
        if (!isClosed) emit(const DronesError());
      },
    );
  }

  /// Relee en silencio porque la oficina pudo revisar un dron: conserva lo que
  /// se ve y, si falla, no cambia nada. Con un cambio de principal en curso no
  /// hace falta: él mismo relee al terminar.
  Future<void> refrescar() async {
    if (state is DronesCargando) return;
    try {
      final leidos = await _repositorio.observar().first;
      final ahora = state;
      if (ahora is DronesListos && ahora.cambiandoA != null) return;
      _poner(leidos);
    } on Object {
      // Se conserva lo que ya se ve.
    }
  }

  /// Muestra [drones] sin perder el cambio de principal en curso.
  void _poner(List<Dron> drones) {
    if (isClosed) return;
    final previo = state;
    emit(
      previo is DronesListos
          ? DronesListos(
              _ordenar(drones),
              cambiandoA: previo.cambiandoA,
              falla: previo.falla,
              elegido: previo.elegido,
            )
          : DronesListos(_ordenar(drones)),
    );
  }

  /// Elige con qué dron oferta la cuenta. Muestra lo que confirma el servidor
  /// y relee la lista, también tras un rechazo: algo cambió y la app no lo
  /// sabía.
  Future<void> elegirPrincipal(String dronId) async {
    final antes = state;
    if (antes is! DronesListos || antes.cambiandoA != null) return;
    emit(DronesListos(antes.drones, cambiandoA: dronId));
    Dron? confirmado;
    FallaPrincipal? falla;
    try {
      confirmado = await _repositorio.elegirPrincipal(dronId);
    } on Object catch (e) {
      falla = FallaPrincipal.de(e);
    }
    final ahora = state;
    if (isClosed || ahora is! DronesListos) return;
    final principal = confirmado;
    emit(
      DronesListos(
        principal == null
            ? ahora.drones
            : _ordenar([
                for (final d in ahora.drones)
                  d.copiarCon(
                    principal: d.id == principal.id && principal.principal,
                  ),
              ]),
        falla: falla == null ? null : (dronId, falla),
        elegido: principal,
      ),
    );
    if (falla == FallaPrincipal.sinRed) return;
    try {
      final leidos = await _repositorio.observar().first;
      if (state is DronesListos) _poner(leidos);
    } on Object {
      // Queda lo que confirmó el servidor.
    }
  }

  static int _urgencia(Dron d) {
    if (d.principal) return -1;
    if (!d.aprobacion.habilitado) return 0;
    if (d.bateriaPorAgotarse) return 1;
    return 2;
  }

  static List<Dron> _ordenar(List<Dron> drones) {
    final indices = {for (var i = 0; i < drones.length; i++) drones[i]: i};
    return [...drones]..sort((a, b) {
      final porUrgencia = _urgencia(a).compareTo(_urgencia(b));
      return porUrgencia != 0 ? porUrgencia : indices[a]! - indices[b]!;
    });
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
