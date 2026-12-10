import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/documentos/versiones_archivo.dart';
import '../../../nucleo/camara/diagnostico_foto.dart';
import '../../../nucleo/camara/selector_imagen.dart';
import '../../../nucleo/marketplace/dominio/falla.dart';
import '../../../nucleo/marketplace/foto_preparador.dart';
import '../domain/verificacion.dart';
import '../domain/verificacion_repositorio.dart';

/// Por qué no salió una captura (la persona canceló no es un aviso).
enum AvisoCaptura {
  camaraNoDisponible,
  fotoMuyPesada,
  fotoNoProcesable,

  /// El archivo elegido del dispositivo no pasa la validación local (solo
  /// para dar un mensaje claro; el límite real lo pone el servidor).
  archivoMuyPesado,
  archivoNoAdmitido,
  archivoVacio,
}

/// Un envío que falló. [mensaje] es el del servidor (por ejemplo, la selfie
/// de hace más de 10 minutos); sin él, la pantalla dice qué hacer.
class FalloEnvio {
  const FalloEnvio({required this.tipo, this.sinRed = false, this.mensaje});

  final TipoFotoVerificacion tipo;
  final bool sinRed;
  final String? mensaje;
}

class VerificacionEstado {
  const VerificacionEstado({
    this.cargando = true,
    this.error = false,
    this.sinRed = false,
    this.verificacion,
    this.subiendo,
    this.fallo,
    this.aviso,
    this.falloAnular,
  });

  final bool cargando;
  final bool error;
  final bool sinRed;
  final VerificacionIdentidad? verificacion;

  /// La foto que se está enviando.
  final TipoFotoVerificacion? subiendo;

  /// El último envío fallido, hasta que la persona vuelve a tomar la foto.
  final FalloEnvio? fallo;
  final AvisoCaptura? aviso;

  /// No se pudo anular (el servidor no dejó porque ya la revisaron, por
  /// ejemplo, o no hubo red).
  final FalloEnvio? falloAnular;

  VerificacionEstado copiarCon({
    bool? cargando,
    bool? error,
    bool? sinRed,
    VerificacionIdentidad? verificacion,
    TipoFotoVerificacion? Function()? subiendo,
    FalloEnvio? Function()? fallo,
    AvisoCaptura? Function()? aviso,
    FalloEnvio? Function()? falloAnular,
  }) => VerificacionEstado(
    cargando: cargando ?? this.cargando,
    error: error ?? this.error,
    sinRed: sinRed ?? this.sinRed,
    verificacion: verificacion ?? this.verificacion,
    subiendo: subiendo != null ? subiendo() : this.subiendo,
    fallo: fallo != null ? fallo() : this.fallo,
    aviso: aviso != null ? aviso() : this.aviso,
    falloAnular: falloAnular != null ? falloAnular() : this.falloAnular,
  );
}

/// La verificación de identidad del cliente: lo que dice el servidor y el
/// envío de la selfie y del documento. La app no decide nada: no calcula el
/// siguiente paso ni la vigencia de la selfie (el servidor responde `422`).
///
/// La foto vive solo en memoria ([CapturaVerificacion]): no se guarda en
/// disco ni en preferencias ni en logs, y se suelta al terminar el envío, haya
/// salido bien o mal. Si falla, la persona vuelve a tomarla (la selfie, además,
/// debe ser reciente).
class VerificacionCubit extends Cubit<VerificacionEstado> {
  VerificacionCubit(
    this._repositorio,
    this._preparador, {
    DateTime Function()? reloj,
    SelectorArchivos? selectorArchivos,
    LimitesDocumento limites = const LimitesDocumento(),
  }) : _reloj = reloj ?? DateTime.now,
       _selector = selectorArchivos,
       _limites = limites,
       super(const VerificacionEstado());

  final VerificacionRepositorio _repositorio;
  final PreparadorFoto _preparador;
  final DateTime Function() _reloj;
  final SelectorArchivos? _selector;
  final LimitesDocumento _limites;

  /// Peso máximo en MB que se le dice a la persona.
  int get pesoMaximoMb => _limites.pesoMaximoMb;

  /// Elige UN archivo del dispositivo para el documento (imagen o PDF; la
  /// selfie siempre sale de la cámara). Valida peso y formato solo para dar un
  /// mensaje claro. `null` si cancela o no pasa (queda un [AvisoCaptura]).
  Future<CapturaVerificacion?> elegirArchivoDocumento() async {
    final selector = _selector;
    if (selector == null) return null;
    final elegidos = await selector.elegirVarios(varios: false);
    if (elegidos.isEmpty) return null;
    final archivo = elegidos.first;
    final problema = _limites.validar(archivo);
    if (problema != null) {
      _emitir(
        state.copiarCon(
          aviso: () => switch (problema) {
            ProblemaArchivo.muyPesado => AvisoCaptura.archivoMuyPesado,
            ProblemaArchivo.formatoNoAdmitido => AvisoCaptura.archivoNoAdmitido,
            ProblemaArchivo.vacio => AvisoCaptura.archivoVacio,
          },
        ),
      );
      return null;
    }
    _emitir(state.copiarCon(aviso: () => null, fallo: () => null));
    return CapturaVerificacion(
      tipo: TipoFotoVerificacion.documentoIdentidad,
      bytes: archivo.bytes,
      capturadaEn: _reloj(),
      nombreArchivo: archivo.nombre,
    );
  }

  /// Anula una versión sin revisar (`acciones.puede_anular`); el servidor
  /// decide si todavía se puede.
  Future<void> anular(int versionId, TipoFotoVerificacion tipo) async {
    _emitir(state.copiarCon(falloAnular: () => null));
    try {
      final v = await _repositorio.anular(versionId);
      _emitir(state.copiarCon(verificacion: v));
    } on SinConexion {
      _emitir(
        state.copiarCon(
          falloAnular: () => FalloEnvio(tipo: tipo, sinRed: true),
        ),
      );
    } on OperacionRechazada catch (e) {
      _emitir(
        state.copiarCon(
          falloAnular: () => FalloEnvio(tipo: tipo, mensaje: _mensaje(e)),
        ),
      );
    } on FallaMarketplace {
      _emitir(state.copiarCon(falloAnular: () => FalloEnvio(tipo: tipo)));
    }
  }

  Future<void> cargar() async {
    emit(state.copiarCon(cargando: true, error: false, sinRed: false));
    try {
      final v = await _repositorio.ver();
      _emitir(state.copiarCon(cargando: false, verificacion: v));
    } on SinConexion {
      _emitir(state.copiarCon(cargando: false, error: true, sinRed: true));
    } on FallaMarketplace {
      _emitir(state.copiarCon(cargando: false, error: true, sinRed: false));
    }
  }

  /// Abre la cámara (la frontal para la selfie, la trasera para el documento;
  /// nunca la galería) y devuelve la foto ya comprimida con el instante de la
  /// captura, o `null` si la persona cancela, el sistema negó la cámara
  /// ([alDenegar]) o no hay cámara o la foto no baja del tope (queda un
  /// [AvisoCaptura]).
  Future<CapturaVerificacion?> tomar(
    TipoFotoVerificacion tipo, {
    required void Function() alDenegar,
  }) async {
    try {
      final bytes = await _preparador.preparar(
        tipo == TipoFotoVerificacion.selfie
            ? OrigenFoto.selfie
            : OrigenFoto.camara,
      );
      if (bytes == null) return null;
      // El instante en que la cámara entregó la foto, no el del envío.
      final capturadaEn = _reloj();
      _emitir(state.copiarCon(aviso: () => null, fallo: () => null));
      return CapturaVerificacion(
        tipo: tipo,
        bytes: bytes,
        capturadaEn: capturadaEn,
      );
    } on PermisoCamaraDenegado {
      alDenegar();
      return null;
    } on CamaraNoDisponible {
      _emitir(state.copiarCon(aviso: () => AvisoCaptura.camaraNoDisponible));
      return null;
    } on FotoMuyPesada {
      _emitir(state.copiarCon(aviso: () => AvisoCaptura.fotoMuyPesada));
      return null;
    } on FotoNoProcesable catch (e, pila) {
      registrarFalloFoto('verificacion.tomar', e.causa, pila);
      _emitir(state.copiarCon(aviso: () => AvisoCaptura.fotoNoProcesable));
      return null;
    } on Object catch (e, pila) {
      registrarFalloFoto('verificacion.tomar', e, pila);
      _emitir(state.copiarCon(aviso: () => AvisoCaptura.fotoNoProcesable));
      return null;
    }
  }

  /// Sube la foto. Pase lo que pase, al terminar [captura] se borra de la
  /// memoria: un fallo no la deja esperando un reintento.
  Future<void> enviar(CapturaVerificacion captura) async {
    final tipo = captura.tipo;
    // El fallo de la otra foto sigue a la vista: cada una es independiente.
    final falloAjeno = state.fallo?.tipo == tipo ? null : state.fallo;
    _emitir(state.copiarCon(subiendo: () => tipo, fallo: () => falloAjeno));
    try {
      final v = switch (tipo) {
        TipoFotoVerificacion.selfie => await _repositorio.subirSelfie(captura),
        TipoFotoVerificacion.documentoIdentidad =>
          await _repositorio.subirDocumento(captura),
      };
      _emitir(state.copiarCon(verificacion: v, subiendo: () => null));
    } on SinConexion {
      _emitir(
        state.copiarCon(
          subiendo: () => null,
          fallo: () => FalloEnvio(tipo: tipo, sinRed: true),
        ),
      );
    } on OperacionRechazada catch (e) {
      _emitir(
        state.copiarCon(
          subiendo: () => null,
          fallo: () => FalloEnvio(tipo: tipo, mensaje: _mensaje(e)),
        ),
      );
    } on Object catch (e, pila) {
      // Un fallo inesperado no deja el envío «en curso» para siempre: la
      // pantalla muestra «No pudimos enviar la foto» y la persona la repite.
      registrarFalloFoto('verificacion.enviar', e, pila);
      _emitir(
        state.copiarCon(
          subiendo: () => null,
          fallo: () => FalloEnvio(tipo: tipo),
        ),
      );
    } finally {
      captura.borrar();
    }
  }

  /// El motivo más específico que dio el servidor (`capturada_en`, `archivo`
  /// o `base`) y, si no, su mensaje general.
  static String _mensaje(OperacionRechazada e) =>
      e.errores['capturada_en'] ??
      e.errores['archivo'] ??
      e.errores['base'] ??
      e.mensaje;

  void _emitir(VerificacionEstado nuevo) {
    if (!isClosed) emit(nuevo);
  }
}
