import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Qué guardó el envío: sirve para el mensaje de éxito.
enum ResultadoGestionDron { registrado, guardado, reenviado }

class DronGestionEstado {
  const DronGestionEstado({
    this.cargando = false,
    this.existentes = const [],
    this.nuevas = const {},
    this.enviando = false,
    this.fotoCargando,
    this.mensaje,
    this.avisoFoto,
    this.erroresPorCampo = const {},
    this.resultado,
  });

  /// Cargando las fotos que el dron ya tiene en el servidor.
  final bool cargando;

  /// Las fotos que el servidor ya tiene (sin las marcadas para quitar).
  final List<FotoDelDron> existentes;

  /// Fotos recién elegidas, ya comprimidas a menos de 300 KB, por tipo.
  final Map<TipoFotoDron, Uint8List> nuevas;
  final bool enviando;
  final TipoFotoDron? fotoCargando;

  /// Error general del envío (sin red, `409`, `403`...).
  final String? mensaje;

  /// Aviso de la última captura (foto muy pesada).
  final String? avisoFoto;

  /// Mensajes por campo de un `422` (`numero_serie`, `capacidad_tanque_l`...).
  final Map<String, String> erroresPorCampo;
  final ResultadoGestionDron? resultado;

  bool get terminado => resultado != null;

  /// La foto que el servidor ya tiene de [tipo], si hay.
  FotoDelDron? existente(TipoFotoDron tipo) {
    for (final f in existentes) {
      if (f.tipo == tipo.codigo) return f;
    }
    return null;
  }

  /// Hay una foto (nueva o ya subida) por cada tipo que se pide para aprobar.
  bool get fotosObligatoriasListas => TipoFotoDron.values
      .where((t) => t.obligatoria)
      .every((t) => nuevas.containsKey(t) || existente(t) != null);

  DronGestionEstado copiarCon({
    bool? cargando,
    List<FotoDelDron>? existentes,
    Map<TipoFotoDron, Uint8List>? nuevas,
    bool? enviando,
    TipoFotoDron? Function()? fotoCargando,
    String? Function()? mensaje,
    String? Function()? avisoFoto,
    Map<String, String>? erroresPorCampo,
    ResultadoGestionDron? resultado,
  }) => DronGestionEstado(
    cargando: cargando ?? this.cargando,
    existentes: existentes ?? this.existentes,
    nuevas: nuevas ?? this.nuevas,
    enviando: enviando ?? this.enviando,
    fotoCargando: fotoCargando != null ? fotoCargando() : this.fotoCargando,
    mensaje: mensaje != null ? mensaje() : this.mensaje,
    avisoFoto: avisoFoto != null ? avisoFoto() : this.avisoFoto,
    erroresPorCampo: erroresPorCampo ?? this.erroresPorCampo,
    resultado: resultado ?? this.resultado,
  );
}

/// Registrar un dron, o corregir uno `pendiente` o `rechazado` con sus fotos.
/// Cada paso del envío (datos, fotos quitadas, fotos nuevas, reenvío) se hace
/// una sola vez: si la red se corta a medias, reintentar retoma desde ahí y no
/// duplica el dron ni sus fotos. La foto vive solo en memoria hasta que sube.
class DronGestionCubit extends Cubit<DronGestionEstado> {
  DronGestionCubit(this._repositorio, this._preparador, this._l10n, {this.dron})
    : super(const DronGestionEstado());

  final DronesRepositorio _repositorio;
  final PreparadorFoto _preparador;
  final AppLocalizations _l10n;

  /// El dron que se corrige; `null` al registrar uno nuevo.
  final Dron? dron;

  /// Avance del envío (0 a 1) para la capa de carga.
  final ValueNotifier<double?> progreso = ValueNotifier<double?>(null);

  String? _dronId;
  var _datosGuardados = false;
  final _quitadas = <int>{};
  final _subidas = <TipoFotoDron>{};
  var _reenviado = false;

  bool get esEdicion => dron != null;

  /// Un dron rechazado se corrige y se devuelve a revisión.
  bool get reenvia => dron?.aprobacion == EstadoAprobacion.rechazado;

  Future<void> iniciar() async {
    final d = dron;
    if (d == null) return;
    _dronId = d.id;
    emit(state.copiarCon(cargando: true));
    try {
      final fotos = await _repositorio.fotos(d.id);
      if (!isClosed) emit(state.copiarCon(cargando: false, existentes: fotos));
    } on Object {
      // Sin las fotos se puede corregir igual; las ya subidas no se ven.
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, existentes: d.fotos));
      }
    }
  }

  /// Toma o elige una foto para [tipo], la comprime y la deja lista.
  /// [alDenegar] se llama si el sistema negó la cámara.
  Future<void> elegirFoto(
    TipoFotoDron tipo, {
    required OrigenFoto origen,
    void Function()? alDenegar,
  }) async {
    if (state.fotoCargando != null || state.enviando) return;
    emit(state.copiarCon(fotoCargando: () => tipo, avisoFoto: () => null));
    try {
      final bytes = await _preparador.preparar(origen);
      if (bytes == null) {
        emit(state.copiarCon(fotoCargando: () => null));
        return;
      }
      emit(
        state.copiarCon(
          nuevas: {...state.nuevas, tipo: bytes},
          fotoCargando: () => null,
        ),
      );
    } on PermisoCamaraDenegado {
      emit(state.copiarCon(fotoCargando: () => null));
      alDenegar?.call();
    } on FotoMuyPesada {
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          avisoFoto: () => _l10n.fotoMuyPesada,
        ),
      );
    } on Object catch (e, pila) {
      registrarFalloFoto(
        'dron.elegirFoto',
        e is FotoNoProcesable ? e.causa : e,
        pila,
      );
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          avisoFoto: () => _l10n.proveedorAccesoPudimosAchicarEsaFoto,
        ),
      );
    }
  }

  /// Quita la foto nueva de [tipo]; si no hay, marca la del servidor para
  /// borrarla al guardar (una aprobada no se quita).
  void quitarFoto(TipoFotoDron tipo) {
    if (state.nuevas.containsKey(tipo)) {
      emit(state.copiarCon(nuevas: {...state.nuevas}..remove(tipo)));
      return;
    }
    final f = state.existente(tipo);
    if (f == null || f.estado == EstadoFotoDron.aprobada) return;
    _quitadas.add(f.id);
    emit(
      state.copiarCon(
        existentes: [
          for (final x in state.existentes)
            if (x.id != f.id) x,
        ],
      ),
    );
  }

  Future<void> enviar(DatosDron datos) async {
    if (state.enviando || state.terminado) return;
    emit(
      state.copiarCon(
        enviando: true,
        mensaje: () => null,
        erroresPorCampo: const {},
      ),
    );
    // Pasos pendientes: datos, borrados, subidas y, si corresponde, reenvío.
    final total =
        1 +
        _quitadas.length +
        state.nuevas.length +
        (reenvia && !_reenviado ? 1 : 0);
    var hechos = 0;
    void avanzar() {
      hechos++;
      progreso.value = (hechos / total).clamp(0.0, 1.0);
    }

    progreso.value = 0;
    try {
      if (!_datosGuardados) {
        if (esEdicion) {
          await _repositorio.actualizar(_dronId!, datos);
        } else {
          _dronId = (await _repositorio.registrar(datos)).id;
        }
        _datosGuardados = true;
      }
      avanzar();
      // Una foto nueva de un tipo reemplaza a la que ya había.
      for (final f in [...state.existentes]) {
        final tipo = _tipo(f.tipo);
        if (tipo != null &&
            state.nuevas.containsKey(tipo) &&
            f.estado != EstadoFotoDron.aprobada) {
          _quitadas.add(f.id);
        }
      }
      for (final id in [..._quitadas]) {
        await _repositorio.borrarFoto(_dronId!, id);
        _quitadas.remove(id);
        emit(
          state.copiarCon(
            existentes: [
              for (final x in state.existentes)
                if (x.id != id) x,
            ],
          ),
        );
        avanzar();
      }
      for (final e in state.nuevas.entries.toList()) {
        if (_subidas.contains(e.key)) continue;
        await _repositorio.subirFoto(_dronId!, FotoDronLista(e.key, e.value));
        _subidas.add(e.key);
        avanzar();
      }
      if (reenvia && !_reenviado) {
        await _repositorio.reenviar(_dronId!);
        _reenviado = true;
        avanzar();
      }
      emit(
        state.copiarCon(
          enviando: false,
          resultado: !esEdicion
              ? ResultadoGestionDron.registrado
              : reenvia
              ? ResultadoGestionDron.reenviado
              : ResultadoGestionDron.guardado,
        ),
      );
    } on Object catch (e) {
      final falla = describirFalla(
        e,
        l10n: _l10n,
        porDefecto: _l10n.proveedorDronNoPudimosGuardar,
      );
      // Los mensajes por campo solo valen para el paso de los datos; un `422`
      // de una foto (muy pesada, tope de fotos) va como mensaje general.
      final porCampo =
          !_datosGuardados && e is OperacionRechazada && e.codigo == 422
          ? e.errores
          : const <String, String>{};
      emit(
        state.copiarCon(
          enviando: false,
          erroresPorCampo: porCampo,
          mensaje: () => porCampo.isEmpty ? falla.mensaje : null,
        ),
      );
    } finally {
      if (!isClosed) progreso.value = null;
    }
  }

  static TipoFotoDron? _tipo(String codigo) {
    for (final t in TipoFotoDron.values) {
      if (t.codigo == codigo) return t;
    }
    return null;
  }

  @override
  Future<void> close() {
    progreso.dispose();
    return super.close();
  }
}
