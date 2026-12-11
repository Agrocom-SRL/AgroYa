import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/trabajo.dart';

/// Qué pasó cuando una acción no salió. El texto lo pone la pantalla según
/// [motivo] (el `codigo` del servidor); [mensaje] es el del servidor.
class FalloTrabajo {
  const FalloTrabajo({this.motivo, this.mensaje = '', this.sinRed = false});

  final String? motivo;
  final String mensaje;
  final bool sinRed;
}

enum FaseRescision {
  /// Pidiendo al servidor la consecuencia de rescindir.
  cargando,

  /// No se pudo leer la consecuencia: no se puede confirmar a ciegas.
  error,

  /// Con la consecuencia a la vista, a la espera de la decisión.
  lista,

  /// El servidor confirmó la rescisión.
  rescindida,
}

class RescisionEstado {
  const RescisionEstado({
    this.fase = FaseRescision.cargando,
    this.consecuencias,
    this.causa = CausaRescision.propia,
    this.enviando = false,
    this.fallo,
    this.cambio = false,
  });

  final FaseRescision fase;
  final ConsecuenciasRescision? consecuencias;
  final CausaRescision causa;

  /// El «Rescindir» viaja al servidor.
  final bool enviando;
  final FalloTrabajo? fallo;

  /// La consecuencia cambió entre la vista previa y la confirmación: se
  /// muestra la de ahora y hay que confirmar de nuevo.
  final bool cambio;

  /// La consecuencia de la causa elegida.
  ConsecuenciaRescision? get consecuencia => consecuencias?.de(causa);

  RescisionEstado copiarCon({
    FaseRescision? fase,
    ConsecuenciasRescision? consecuencias,
    CausaRescision? causa,
    bool? enviando,
    Object? fallo = _igual,
    bool? cambio,
  }) => RescisionEstado(
    fase: fase ?? this.fase,
    consecuencias: consecuencias ?? this.consecuencias,
    causa: causa ?? this.causa,
    enviando: enviando ?? this.enviando,
    fallo: identical(fallo, _igual) ? this.fallo : fallo as FalloTrabajo?,
    cambio: cambio ?? this.cambio,
  );
}

const _igual = Object();

/// «Rescindir trabajo» con la vista previa del servidor (ADR 0058): primero
/// pide la consecuencia de cada causa, muestra la de la causa elegida y solo
/// entonces deja confirmar, enviando la `version_consecuencia` que vio la
/// persona. Si la consecuencia cambió, el servidor no escribe nada y la
/// pantalla muestra la nueva para confirmar de nuevo. La app no calcula
/// tramos, puntos ni promedios: los muestra.
class RescisionCubit extends Cubit<RescisionEstado> {
  RescisionCubit({
    required TrabajoRepositorio repositorio,
    required this.solicitudId,
  }) : _repositorio = repositorio,
       super(const RescisionEstado());

  final TrabajoRepositorio _repositorio;
  final int solicitudId;

  Future<void> cargar() async {
    emit(const RescisionEstado());
    try {
      final c = await _repositorio.consecuencias(solicitudId);
      if (isClosed) return;
      emit(
        RescisionEstado(
          fase: FaseRescision.lista,
          consecuencias: c,
          causa: c.causas.contains(CausaRescision.propia)
              ? CausaRescision.propia
              : (c.causas.isEmpty ? CausaRescision.propia : c.causas.first),
        ),
      );
    } on SinConexion {
      _errorDeCarga(const FalloTrabajo(sinRed: true));
    } on OperacionRechazada catch (e) {
      _errorDeCarga(FalloTrabajo(motivo: e.motivo, mensaje: e.mensaje));
    }
  }

  void _errorDeCarga(FalloTrabajo fallo) {
    if (!isClosed) {
      emit(RescisionEstado(fase: FaseRescision.error, fallo: fallo));
    }
  }

  /// Cambiar la causa cambia la consecuencia que se muestra y borra el
  /// aviso de «cambió».
  void elegirCausa(CausaRescision causa) {
    if (state.enviando || state.fase != FaseRescision.lista) return;
    emit(state.copiarCon(causa: causa, fallo: null, cambio: false));
  }

  Future<bool> rescindir(String motivo) async {
    final consecuencia = state.consecuencia;
    if (state.enviando || consecuencia == null) return false;
    emit(state.copiarCon(enviando: true, fallo: null, cambio: false));
    try {
      await _repositorio.rescindir(
        solicitudId,
        motivo: motivo,
        causa: state.causa,
        versionConsecuencia: consecuencia.version,
      );
      if (isClosed) return true;
      emit(state.copiarCon(fase: FaseRescision.rescindida, enviando: false));
      return true;
    } on ConsecuenciaCambio catch (e) {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            cambio: true,
            consecuencias: state.consecuencias!.con(e.vigente),
          ),
        );
      }
    } on SinConexion {
      _fallar(const FalloTrabajo(sinRed: true));
    } on OperacionRechazada catch (e) {
      _fallar(FalloTrabajo(motivo: e.motivo, mensaje: e.mensaje));
    }
    return false;
  }

  void _fallar(FalloTrabajo fallo) {
    if (!isClosed) emit(state.copiarCon(enviando: false, fallo: fallo));
  }
}
