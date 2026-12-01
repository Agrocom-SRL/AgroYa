import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';
import '../domain/seguimiento.dart';

enum FaseSeguimiento { cargando, listo, noEncontrado, error }

/// Por qué no salió «Trabajo terminado» o «Rescindir contrato».
enum FalloContrato { sinConexion, noPermitido, rechazada }

class SeguimientoEstado {
  const SeguimientoEstado({
    required this.fase,
    this.solicitud,
    this.avance,
    this.ubicacion,
    this.sinConexion = false,
    this.enCurso = false,
    this.fallo,
  });

  final FaseSeguimiento fase;
  final Solicitud? solicitud;
  final AvanceServicio? avance;

  /// La última ubicación del piloto; `null` si no reportó ninguna.
  final UbicacionPiloto? ubicacion;

  /// La última lectura falló por falta de red: se muestra lo último que
  /// llegó.
  final bool sinConexion;

  /// Hay «Trabajo terminado» o «Rescindir» viajando al servidor.
  final bool enCurso;
  final FalloContrato? fallo;

  SeguimientoEstado copiarCon({
    FaseSeguimiento? fase,
    Solicitud? solicitud,
    AvanceServicio? avance,
    Object? ubicacion = _igual,
    bool? sinConexion,
    bool? enCurso,
    Object? fallo = _igual,
  }) => SeguimientoEstado(
    fase: fase ?? this.fase,
    solicitud: solicitud ?? this.solicitud,
    avance: avance ?? this.avance,
    ubicacion: identical(ubicacion, _igual)
        ? this.ubicacion
        : ubicacion as UbicacionPiloto?,
    sinConexion: sinConexion ?? this.sinConexion,
    enCurso: enCurso ?? this.enCurso,
    fallo: identical(fallo, _igual) ? this.fallo : fallo as FalloContrato?,
  );
}

const _igual = Object();

/// El contrato de un servicio adjudicado: la solicitud con su piloto y su
/// precio acordado, más las acciones en línea «Trabajo terminado» y
/// «Rescindir contrato». Vuelve a leer cada [intervalo] mientras la pantalla
/// está abierta; sin red conserva lo último que llegó. El avance, las fotos y
/// la ubicación del piloto ya no se muestran (decisión del dueño).
class SeguimientoCubit extends Cubit<SeguimientoEstado> {
  SeguimientoCubit({
    required SolicitudesRepositorio solicitudes,
    required this.solicitudId,
    Duration? intervalo = const Duration(seconds: 15),
  }) : _solicitudes = solicitudes,
       super(const SeguimientoEstado(fase: FaseSeguimiento.cargando)) {
    if (intervalo != null) {
      _temporizador = Timer.periodic(intervalo, (_) => unawaited(_leer()));
    }
  }

  final SolicitudesRepositorio _solicitudes;
  final String solicitudId;
  Timer? _temporizador;
  var _leyendo = false;

  Future<void> cargar() async {
    if (state.solicitud == null) {
      emit(const SeguimientoEstado(fase: FaseSeguimiento.cargando));
    }
    await _leer();
  }

  Future<void> _leer() async {
    if (isClosed || _leyendo) return;
    _leyendo = true;
    try {
      final solicitud = await _solicitudes.porId(solicitudId);
      if (isClosed) return;
      if (solicitud == null) {
        emit(state.copiarCon(fase: FaseSeguimiento.noEncontrado));
        return;
      }
      emit(
        SeguimientoEstado(
          fase: FaseSeguimiento.listo,
          solicitud: solicitud,
          enCurso: state.enCurso,
          fallo: state.fallo,
        ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          // Con datos a la vista se conservan; solo se avisa.
          fase: state.solicitud == null
              ? FaseSeguimiento.error
              : FaseSeguimiento.listo,
          sinConexion: e is SinConexion,
        ),
      );
    } finally {
      _leyendo = false;
    }
  }

  Future<void> actualizar() => _leer();

  /// «Trabajo terminado». `true` si el servidor lo registró.
  Future<bool> finalizar() => _accion(
    () => _solicitudes.finalizar(solicitudId),
    'estado_no_permite_finalizar',
  );

  /// «Rescindir contrato» con [motivo]. `true` si el servidor lo registró.
  Future<bool> rescindir(String motivo) => _accion(
    () => _solicitudes.rescindir(solicitudId, motivo),
    'estado_no_permite_rescindir',
  );

  Future<bool> _accion(
    Future<void> Function() accion,
    String codigoNoPermitido,
  ) async {
    if (state.enCurso) return false;
    emit(state.copiarCon(enCurso: true, fallo: null));
    try {
      await accion();
      if (isClosed) return true;
      emit(state.copiarCon(enCurso: false));
      await _leer();
      return true;
    } on SinConexion {
      _fallar(FalloContrato.sinConexion);
    } on OperacionRechazada catch (e) {
      final noPermitido = e.motivo == codigoNoPermitido;
      _fallar(
        noPermitido ? FalloContrato.noPermitido : FalloContrato.rechazada,
      );
      // El estado cambió en el servidor: se vuelve a leer para mostrarlo.
      if (noPermitido) await _leer();
    }
    return false;
  }

  void _fallar(FalloContrato fallo) {
    if (!isClosed) emit(state.copiarCon(enCurso: false, fallo: fallo));
  }

  @override
  Future<void> close() {
    _temporizador?.cancel();
    return super.close();
  }
}
