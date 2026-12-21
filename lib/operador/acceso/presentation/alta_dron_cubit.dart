import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';

/// En qué paso del alta del dron se quedó el envío.
enum PasoAltaDron { dron, fotos, listo }

class AltaDronEstado {
  const AltaDronEstado({
    this.fotos = const {},
    this.enviando = false,
    this.paso = PasoAltaDron.dron,
    this.mensaje,
    this.fotoCargando = false,
    this.fotoError,
  });

  /// Fotos elegidas, ya comprimidas a menos de 300 KB, por una clave local
  /// en el orden en que se agregaron. Son libres: sin tipo (ADR 0054).
  final Map<int, Uint8List> fotos;
  final bool enviando;

  /// El próximo paso a hacer: si el envío falla a medias, se retoma ahí y no
  /// se vuelve a crear lo que ya se creó.
  final PasoAltaDron paso;
  final String? mensaje;
  final bool fotoCargando;
  final String? fotoError;

  /// Se pide al menos una foto del dron.
  bool get fotosListas => fotos.isNotEmpty;

  bool get terminado => paso == PasoAltaDron.listo;

  AltaDronEstado copiarCon({
    Map<int, Uint8List>? fotos,
    bool? enviando,
    PasoAltaDron? paso,
    String? Function()? mensaje,
    bool? fotoCargando,
    String? Function()? fotoError,
  }) => AltaDronEstado(
    fotos: fotos ?? this.fotos,
    enviando: enviando ?? this.enviando,
    paso: paso ?? this.paso,
    mensaje: mensaje != null ? mensaje() : this.mensaje,
    fotoCargando: fotoCargando ?? this.fotoCargando,
    fotoError: fotoError != null ? fotoError() : this.fotoError,
  );
}

/// Los pasos propios del operador tras crear su cuenta en el registro común
/// (ADR 0060, fase 1c): el dron y sus fotos. La cuenta ya existe y la sesión
/// está abierta. Cada paso se hace una sola vez: si la red se corta en el
/// segundo, reintentar retoma desde ahí y no crea el dron dos veces. Los dos
/// se pueden dejar para después; el estado de la cuenta dice qué falta.
class AltaDronCubit extends Cubit<AltaDronEstado> {
  AltaDronCubit({
    required AppLocalizations l10n,
    required RegistroDronesRepositorio drones,
    required SelectorImagen selector,
    CompresorEvidencia? compresor,
  }) : _l10n = l10n,
       _drones = drones,
       _selector = selector,
       _compresor = compresor ?? CompresorEvidenciaAdaptativo(),
       super(const AltaDronEstado());

  final AppLocalizations _l10n;
  final RegistroDronesRepositorio _drones;
  final SelectorImagen _selector;
  final CompresorEvidencia _compresor;

  int? _dronId;
  final _subidas = <int>{};
  var _siguienteFoto = 0;

  /// Elige o toma una foto, la comprime y la agrega a las que se enviarán.
  Future<void> elegirFoto({required bool deGaleria}) async {
    if (state.fotoCargando) return;
    emit(state.copiarCon(fotoCargando: true, fotoError: () => null));
    try {
      final original = deGaleria
          ? await _selector.elegirDeGaleria()
          : await _selector.tomarFoto();
      if (original == null) {
        emit(state.copiarCon(fotoCargando: false));
        return;
      }
      final comprimida = await _compresor.comprimir(original);
      emit(
        state.copiarCon(
          fotos: {...state.fotos, _siguienteFoto++: comprimida},
          fotoCargando: false,
        ),
      );
    } on PermisoCamaraDenegado {
      emit(
        state.copiarCon(
          fotoCargando: false,
          fotoError: () => _l10n.fotoPermisoCamaraDenegado,
        ),
      );
    } on CamaraNoDisponible {
      emit(
        state.copiarCon(
          fotoCargando: false,
          fotoError: () => _l10n.documentosCamaraNoDisponible,
        ),
      );
    } on FotoDemasiadoPesada {
      emit(
        state.copiarCon(
          fotoCargando: false,
          fotoError: () => _l10n.proveedorAccesoPudimosAchicarEsaFoto,
        ),
      );
    } on Object catch (e, pila) {
      registrarFalloFoto(
        'altaDron.elegirFoto',
        e is FotoNoProcesable ? e.causa : e,
        pila,
      );
      emit(
        state.copiarCon(
          fotoCargando: false,
          fotoError: () => _l10n.fotoNoProcesable,
        ),
      );
    }
  }

  void quitarFoto(int clave) {
    final fotos = {...state.fotos}..remove(clave);
    emit(state.copiarCon(fotos: fotos));
  }

  /// Registra el dron y pasa al paso de las fotos.
  Future<void> guardarDron(DatosDron dron) => _ejecutar(() async {
    if (state.paso != PasoAltaDron.dron) return;
    _dronId = await _drones.registrarDron(dron);
    emit(state.copiarCon(paso: PasoAltaDron.fotos));
  });

  /// Sube las fotos del dron (al menos una, ADR 0054) y termina.
  Future<void> guardarFotos() => _ejecutar(() async {
    if (state.paso != PasoAltaDron.fotos || !state.fotosListas) return;
    for (final e in state.fotos.entries) {
      if (_subidas.contains(e.key)) continue;
      await _drones.subirFoto(_dronId!, FotoDronLista(e.value));
      _subidas.add(e.key);
    }
    emit(state.copiarCon(paso: PasoAltaDron.listo));
  });

  /// «Agregar después»: salta lo que falta del dron y las fotos. No llama al
  /// servidor; la cuenta ya existe y el estado de cuenta dice qué falta.
  void omitir() {
    if (state.enviando || state.terminado) return;
    emit(state.copiarCon(paso: PasoAltaDron.listo, mensaje: () => null));
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    if (state.enviando || state.terminado) return;
    emit(state.copiarCon(enviando: true, mensaje: () => null));
    try {
      await accion();
      emit(state.copiarCon(enviando: false));
    } on SinConexion {
      emit(
        state.copiarCon(
          enviando: false,
          mensaje: () => _l10n.proveedorAccesoSinConexionQueEscribiste,
        ),
      );
    } on OperacionRechazada catch (e) {
      emit(state.copiarCon(enviando: false, mensaje: () => e.mensaje));
    } on Object catch (e, pila) {
      // Cualquier otro fallo no deja la pantalla «enviando» para siempre.
      registrarFalloFoto('altaDron.ejecutar', e, pila);
      emit(
        state.copiarCon(
          enviando: false,
          mensaje: () => _l10n.proveedorAccesoPudimosCompletarRegistroIntenta,
        ),
      );
    }
  }
}
