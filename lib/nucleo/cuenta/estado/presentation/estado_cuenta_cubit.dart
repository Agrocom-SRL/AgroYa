import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/dominio/falla.dart';
import '../../../notificaciones/domain/bus_de_cambios.dart';
import '../domain/estado_cuenta.dart';

/// El estado de la cuenta que dicta el servidor: la única fuente de las dos
/// apps (ADR 0060, fase 2). Se lee al entrar y se vuelve a leer cuando algo
/// avisa que la cuenta pudo cambiar (el socket, un push o la consulta de la
/// bandeja; ADR 0041), al volver a primer plano y al volver de completar un
/// requisito. Mientras la cuenta no está aprobada también se relee con la
/// consulta periódica, por si ningún aviso llegó. Una lectura fallida conserva
/// lo último que se supo; si nunca se leyó, lo marca en
/// [EstadoCuenta.lectura]. Con un [EstadoCuentaConDetalle], tras el estado se
/// lee su detalle (rechazos y drones).
///
/// Los avisos que llegan casi a la vez se juntan en una sola lectura
/// ([antirrebote]) y una respuesta vieja nunca pisa a una más nueva.
class EstadoCuentaCubit extends Cubit<EstadoCuenta> {
  EstadoCuentaCubit(
    this._repo, {
    Stream<void>? alActualizar,
    Stream<void>? alVolverAPrimerPlano,
    Stream<void>? alConsultar,
    this.alCambiarEnLaConsulta,
    this.antirrebote = const Duration(milliseconds: 300),
  }) : super(EstadoCuenta.sinDato) {
    _subs = [
      ?alActualizar?.listen((_) => _programar()),
      ?alVolverAPrimerPlano?.listen((_) => _programar()),
      ?alConsultar?.listen((_) => unawaited(_consultar())),
    ];
  }

  /// El de la navegación principal, unido al [bus] de la sesión: también
  /// sigue la consulta periódica y, si ella descubre el cambio, lo publica
  /// para que las demás pantallas relean.
  factory EstadoCuentaCubit.deLaSesion(
    EstadoCuentaRepositorio repo,
    BusDeCambios? bus,
  ) => EstadoCuentaCubit(
    repo,
    alActualizar: bus?.cuentaActualizada,
    alVolverAPrimerPlano: bus?.alVolverAPrimerPlano,
    alConsultar: bus?.consultaPeriodica,
    alCambiarEnLaConsulta: bus?.publicarCuentaActualizada,
  );

  final EstadoCuentaRepositorio _repo;

  /// Se llama cuando la consulta periódica encontró la cuenta distinta.
  final void Function()? alCambiarEnLaConsulta;

  /// Cuánto se espera a juntar avisos cercanos antes de leer.
  final Duration antirrebote;

  late final List<StreamSubscription<void>> _subs;
  Timer? _espera;
  var _enCurso = 0;

  /// Número de la última lectura pedida y de la última que se mostró.
  var _pedida = 0;
  var _mostrada = 0;

  Future<void> cargar() => _leer();

  /// La primera señal fija la espera: las siguientes se suman a ella.
  void _programar() {
    _espera ??= Timer(antirrebote, () => unawaited(_leer()));
  }

  /// La red de seguridad: solo con la cuenta sin aprobar y si no hay ya una
  /// lectura en camino.
  Future<void> _consultar() async {
    if (state.aprobada || _espera != null || _enCurso > 0) return;
    final antes = state;
    await _leer(soloSiCambia: true);
    if (!isClosed && state != antes) alCambiarEnLaConsulta?.call();
  }

  /// Con [soloSiCambia], un estado igual al que ya se muestra no vuelve a
  /// pedir su detalle.
  Future<void> _leer({bool soloSiCambia = false}) async {
    _espera?.cancel();
    _espera = null;
    final turno = ++_pedida;
    _enCurso++;
    try {
      final repo = _repo;
      final leido = (await repo.cargar()).conLectura(LecturaEstadoCuenta.leida);
      if (isClosed || turno < _mostrada) return;
      _mostrada = turno;
      if (repo is! EstadoCuentaConDetalle) return emit(leido);
      // Mientras llega el detalle nuevo vale el último que se supo.
      final e = leido.conDetalle(
        rechazos: state.rechazos,
        drones: state.drones,
      );
      if (soloSiCambia && e == state) return;
      emit(e);
      final completo = await repo.completar(e);
      if (!isClosed && turno == _mostrada) emit(completo);
    } on SinConexion {
      _fallo(LecturaEstadoCuenta.sinRed);
    } on Object {
      // Se conserva lo último; el servidor decide en cada acción.
      _fallo(LecturaEstadoCuenta.fallida);
    } finally {
      _enCurso--;
    }
  }

  /// Vuelve a intentar la primera lectura: muestra la carga mientras tanto.
  Future<void> reintentar() async {
    if (state.lectura != LecturaEstadoCuenta.leida) emit(EstadoCuenta.sinDato);
    await cargar();
  }

  void _fallo(LecturaEstadoCuenta lectura) {
    if (isClosed || state.lectura == LecturaEstadoCuenta.leida) return;
    emit(state.conLectura(lectura));
  }

  @override
  Future<void> close() {
    _espera?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
