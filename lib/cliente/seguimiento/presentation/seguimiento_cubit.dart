import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';

enum FaseSeguimiento { cargando, listo, noEncontrado, error }

/// Por qué no salió «Trabajo terminado» o «Rescindir contrato».
enum FalloContrato { sinConexion, noPermitido, rechazada }

class SeguimientoEstado {
  const SeguimientoEstado({
    required this.fase,
    this.solicitud,
    this.sinConexion = false,
    this.enCurso = false,
    this.fallo,
  });

  final FaseSeguimiento fase;
  final Solicitud? solicitud;

  /// La última lectura falló por falta de red: se muestra lo último que
  /// llegó.
  final bool sinConexion;

  /// Hay «Trabajo terminado» o «Rescindir» viajando al servidor.
  final bool enCurso;
  final FalloContrato? fallo;

  SeguimientoEstado copiarCon({
    FaseSeguimiento? fase,
    Solicitud? solicitud,
    bool? sinConexion,
    bool? enCurso,
    Object? fallo = _igual,
  }) => SeguimientoEstado(
    fase: fase ?? this.fase,
    solicitud: solicitud ?? this.solicitud,
    sinConexion: sinConexion ?? this.sinConexion,
    enCurso: enCurso ?? this.enCurso,
    fallo: identical(fallo, _igual) ? this.fallo : fallo as FalloContrato?,
  );
}

const _igual = Object();

/// Terminado y con la calificación del cliente pendiente. Lo dice el
/// servidor (`calificacion`); la app no calcula el plazo.
bool debePedirCalificacion(Solicitud? s) =>
    s != null &&
    s.estado == EstadoSolicitud.finalizada &&
    s.calificacion.puedeCalificar &&
    s.puntajeDelCliente == null;

/// El contrato de un servicio adjudicado: la solicitud con su operador y su
/// precio acordado, más las acciones en línea «Trabajo terminado» y
/// «Rescindir contrato». La pantalla lo vuelve a leer cuando el bus de cambios
/// avisa; sin red conserva lo último que llegó.
class SeguimientoCubit extends Cubit<SeguimientoEstado> {
  SeguimientoCubit({
    required SolicitudesRepositorio solicitudes,
    required this.solicitudId,
  }) : _solicitudes = solicitudes,
       super(const SeguimientoEstado(fase: FaseSeguimiento.cargando));

  final SolicitudesRepositorio _solicitudes;
  final String solicitudId;
  var _leyendo = false;

  /// La calificación ya se ofreció (sola o a mano) en esta sesión de
  /// pantalla: no vuelve a abrirse con cada recarga.
  bool calificacionOfrecida = false;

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
}
