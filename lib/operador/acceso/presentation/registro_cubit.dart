import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';

/// En qué paso del alta se quedó el envío.
enum PasoRegistro { cuenta, sesion, dron, fotos, listo }

class RegistroEstado {
  const RegistroEstado({
    this.fotos = const {},
    this.enviando = false,
    this.paso = PasoRegistro.cuenta,
    this.mensaje,
    this.erroresPorCampo = const {},
    this.fotoCargando,
    this.fotoError,
    this.cuentaExistente = false,
    this.tipoCuentaExistente,
    this.vigentesNuevas,
    this.verificarTelefono = false,
  });

  /// Fotos elegidas, ya comprimidas a menos de 300 KB, por tipo.
  final Map<TipoFotoDron, Uint8List> fotos;
  final bool enviando;

  /// El próximo paso a hacer: si el envío falla a medias, se retoma ahí y no
  /// se vuelve a crear lo que ya se creó.
  final PasoRegistro paso;
  final String? mensaje;
  final Map<String, String> erroresPorCampo;
  final TipoFotoDron? fotoCargando;
  final String? fotoError;

  /// `409 cuenta_ya_registrada`: ese teléfono o documento ya tiene cuenta; la
  /// pantalla lo explica y manda a iniciar sesión (no se crea otra).
  final bool cuentaExistente;
  final String? tipoCuentaExistente;

  /// Las versiones legales de un `422 version_legal_desactualizada`: la
  /// pantalla las muestra y pide aceptarlas de nuevo.
  final VersionesLegales? vigentesNuevas;

  /// `422 token_de_verificacion_invalido` o `verificacion_de_telefono_requerida`:
  /// la pantalla vuelve a verificar el celular (ADR 0071).
  final bool verificarTelefono;

  bool get fotosObligatoriasListas => TipoFotoDron.values
      .where((t) => t.obligatoria)
      .every((t) => fotos.containsKey(t));

  bool get terminado => paso == PasoRegistro.listo;

  RegistroEstado copiarCon({
    Map<TipoFotoDron, Uint8List>? fotos,
    bool? enviando,
    PasoRegistro? paso,
    String? Function()? mensaje,
    Map<String, String>? erroresPorCampo,
    TipoFotoDron? Function()? fotoCargando,
    String? Function()? fotoError,
    bool? cuentaExistente,
    String? Function()? tipoCuentaExistente,
    VersionesLegales? Function()? vigentesNuevas,
    bool? verificarTelefono,
  }) => RegistroEstado(
    fotos: fotos ?? this.fotos,
    enviando: enviando ?? this.enviando,
    paso: paso ?? this.paso,
    mensaje: mensaje != null ? mensaje() : this.mensaje,
    erroresPorCampo: erroresPorCampo ?? this.erroresPorCampo,
    fotoCargando: fotoCargando != null ? fotoCargando() : this.fotoCargando,
    fotoError: fotoError != null ? fotoError() : this.fotoError,
    cuentaExistente: cuentaExistente ?? this.cuentaExistente,
    tipoCuentaExistente: tipoCuentaExistente != null
        ? tipoCuentaExistente()
        : this.tipoCuentaExistente,
    vigentesNuevas: vigentesNuevas != null
        ? vigentesNuevas()
        : this.vigentesNuevas,
    verificarTelefono: verificarTelefono ?? this.verificarTelefono,
  );
}

/// El alta del proveedor independiente: cuenta → sesión → dron → fotos del
/// dron. Cada paso se hace una sola vez: si la red se corta en el tercero,
/// reintentar retoma desde ahí y no crea la cuenta ni el dron dos veces.
/// Termina con el proveedor `pendiente` de aprobación de un administrador.
class RegistroCubit extends Cubit<RegistroEstado> {
  RegistroCubit({
    required AppLocalizations l10n,
    required AccesoProveedorRepositorio acceso,
    required RegistroDronesRepositorio drones,
    required SelectorImagen selector,
    CompresorEvidencia? compresor,
  }) : _l10n = l10n,
       _acceso = acceso,
       _drones = drones,
       _selector = selector,
       _compresor = compresor ?? CompresorEvidenciaAdaptativo(),
       super(const RegistroEstado());

  final AppLocalizations _l10n;
  final AccesoProveedorRepositorio _acceso;
  final RegistroDronesRepositorio _drones;
  final SelectorImagen _selector;
  final CompresorEvidencia _compresor;

  int? _dronId;
  final _subidas = <TipoFotoDron>{};

  /// Elige o toma una foto, la comprime y la deja lista para enviar.
  Future<void> elegirFoto(TipoFotoDron tipo, {required bool deGaleria}) async {
    if (state.fotoCargando != null) return;
    emit(state.copiarCon(fotoCargando: () => tipo, fotoError: () => null));
    try {
      final original = deGaleria
          ? await _selector.elegirDeGaleria()
          : await _selector.tomarFoto();
      if (original == null) {
        emit(state.copiarCon(fotoCargando: () => null));
        return;
      }
      final comprimida = await _compresor.comprimir(original);
      emit(
        state.copiarCon(
          fotos: {...state.fotos, tipo: comprimida},
          fotoCargando: () => null,
        ),
      );
    } on PermisoCamaraDenegado {
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          fotoError: () => _l10n.fotoPermisoCamaraDenegado,
        ),
      );
    } on CamaraNoDisponible {
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          fotoError: () => _l10n.documentosCamaraNoDisponible,
        ),
      );
    } on FotoDemasiadoPesada {
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          fotoError: () => _l10n.proveedorAccesoPudimosAchicarEsaFoto,
        ),
      );
    } on Object catch (e, pila) {
      registrarFalloFoto(
        'registro.elegirFoto',
        e is FotoNoProcesable ? e.causa : e,
        pila,
      );
      emit(
        state.copiarCon(
          fotoCargando: () => null,
          fotoError: () => _l10n.fotoNoProcesable,
        ),
      );
    }
  }

  void quitarFoto(TipoFotoDron tipo) {
    final fotos = {...state.fotos}..remove(tipo);
    emit(state.copiarCon(fotos: fotos));
  }

  /// Crea la cuenta con solo los datos personales e inicia la sesión; deja el
  /// registro en el paso opcional del dron. Si la sesión falla tras crear la
  /// cuenta, reintentar retoma desde ahí.
  Future<void> crearCuenta(DatosPersona persona) => _ejecutar(() async {
    if (state.paso == PasoRegistro.cuenta) {
      await _acceso.registrar(persona);
      emit(state.copiarCon(paso: PasoRegistro.sesion));
    }
    if (state.paso == PasoRegistro.sesion) {
      await _acceso.iniciarSesion(
        usuario: persona.usuario,
        contrasena: persona.contrasena,
      );
      emit(state.copiarCon(paso: PasoRegistro.dron));
    }
  });

  /// Paso opcional: registra el dron y pasa al de las fotos.
  Future<void> guardarDron(DatosDron dron) => _ejecutar(() async {
    if (state.paso != PasoRegistro.dron) return;
    _dronId = await _drones.registrarDron(dron);
    emit(state.copiarCon(paso: PasoRegistro.fotos));
  });

  /// Paso opcional: sube las fotos del dron y termina.
  Future<void> guardarFotos() => _ejecutar(() async {
    if (state.paso != PasoRegistro.fotos) return;
    for (final e in state.fotos.entries) {
      if (_subidas.contains(e.key)) continue;
      await _drones.subirFoto(_dronId!, FotoDronLista(e.key, e.value));
      _subidas.add(e.key);
    }
    emit(state.copiarCon(paso: PasoRegistro.listo));
  });

  /// «Agregar después»: salta lo que falta del dron y las fotos. No llama al
  /// servidor; la cuenta ya existe y el estado de cuenta dice qué falta.
  void omitir() {
    if (state.enviando) return;
    if (state.paso == PasoRegistro.dron || state.paso == PasoRegistro.fotos) {
      emit(state.copiarCon(paso: PasoRegistro.listo, mensaje: () => null));
    }
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    if (state.enviando || state.terminado) return;
    emit(
      state.copiarCon(
        enviando: true,
        mensaje: () => null,
        erroresPorCampo: const {},
        cuentaExistente: false,
        vigentesNuevas: () => null,
        verificarTelefono: false,
      ),
    );
    try {
      await accion();
      emit(state.copiarCon(enviando: false));
    } on AccesoProveedorExcepcion catch (e) {
      emit(
        state.copiarCon(
          enviando: false,
          verificarTelefono:
              e.motivo == MotivoFalloAcceso.verificacionDeTelefono,
          mensaje: () =>
              e.motivo == MotivoFalloAcceso.cuentaYaRegistrada ||
                  e.motivo == MotivoFalloAcceso.verificacionDeTelefono
              ? null
              : _mensajeAcceso(e),
          erroresPorCampo: e.porCampo,
          cuentaExistente: e.motivo == MotivoFalloAcceso.cuentaYaRegistrada,
          tipoCuentaExistente: () => e.tipoCuenta,
        ),
      );
    } on VersionLegalDesactualizada catch (e) {
      // No se creó nada: el aviso va en el bloque legal, junto a la casilla
      // que se desmarca.
      emit(state.copiarCon(enviando: false, vigentesNuevas: () => e.vigentes));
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
      registrarFalloFoto('registro.ejecutar', e, pila);
      emit(
        state.copiarCon(
          enviando: false,
          mensaje: () => _l10n.proveedorAccesoPudimosCompletarRegistroIntenta,
        ),
      );
    }
  }

  String _mensajeAcceso(AccesoProveedorExcepcion e) => switch (e.motivo) {
    MotivoFalloAcceso.sinConexion =>
      _l10n.proveedorAccesoSinConexionQueEscribiste2,
    MotivoFalloAcceso.credencialesInvalidas =>
      _l10n.proveedorAccesoCuentaQuedoCreadaPero,
    MotivoFalloAcceso.validacion =>
      e.mensaje ?? _l10n.proveedorAccesoRevisaLosDatosMarcados,
    _ => e.mensaje ?? _l10n.proveedorAccesoPudimosCompletarRegistroIntenta,
  };
}
