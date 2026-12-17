import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

/// En qué punto está cada documento de la lista.
enum EtapaDocumento {
  /// El servidor lo pide y no hay ninguno enviado.
  faltante,
  subiendo,
  enRevision,
  aprobado,
  rechazado,
  vencido,

  /// No se pudo subir; la foto ya comprimida sigue en memoria para reintentar.
  errorEnvio,
}

class ItemDocumento {
  const ItemDocumento({
    required this.tipo,
    required this.etapa,
    this.venceEn,
    this.mensaje,
    this.version,
    this.puedeReemplazar = false,
    this.reemplazoEnEspera = false,
  });

  final TipoDocumentoProveedor tipo;
  final EtapaDocumento etapa;
  final DateTime? venceEn;

  /// Motivo del rechazo o del fallo de envío.
  final String? mensaje;

  /// Lo último que se envió, con su vista previa (`url_miniatura`): el
  /// reemplazo que espera o, sin él, la versión que se muestra.
  final VersionDocumento? version;

  /// El servidor deja subir otra foto (`puede_subir` del requisito): antes
  /// de la revisión reemplaza a la anterior; con una aprobada, queda como
  /// reemplazo pendiente y la aprobada sigue valiendo (ADR 0073 de la API).
  final bool puedeReemplazar;

  /// Hay una aprobada vigente y un reemplazo que espera la verificación.
  final bool reemplazoEnEspera;

  /// Se puede tomar la foto (o volver a tomarla).
  bool get puedeCapturar =>
      etapa == EtapaDocumento.faltante ||
      etapa == EtapaDocumento.rechazado ||
      etapa == EtapaDocumento.vencido ||
      etapa == EtapaDocumento.errorEnvio ||
      // Sin revisar, la nueva reemplaza a la pendiente (el `POST` lo hace
      // siempre); aprobada, solo si el servidor deja subir un reemplazo.
      etapa == EtapaDocumento.enRevision ||
      (puedeReemplazar && etapa == EtapaDocumento.aprobado);

  /// Ya llegó al servidor: en revisión o aprobado.
  bool get enviado =>
      etapa == EtapaDocumento.enRevision || etapa == EtapaDocumento.aprobado;
}

class DocumentosEstado {
  const DocumentosEstado({
    this.cargando = true,
    this.error = false,
    this.sinRed = false,
    this.items = const [],
    this.aviso,
    this.terminado = false,
  });

  /// El servidor dijo `inicio`: no queda nada por subir.
  final bool terminado;

  final bool cargando;
  final bool error;
  final bool sinRed;
  final List<ItemDocumento> items;

  /// Mensaje de la última captura (foto muy pesada, por ejemplo).
  final String? aviso;

  DocumentosEstado copiarCon({
    bool? cargando,
    bool? error,
    bool? sinRed,
    List<ItemDocumento>? items,
    String? Function()? aviso,
    bool? terminado,
  }) => DocumentosEstado(
    terminado: terminado ?? this.terminado,
    cargando: cargando ?? this.cargando,
    error: error ?? this.error,
    sinRed: sinRed ?? this.sinRed,
    items: items ?? this.items,
    aviso: aviso != null ? aviso() : this.aviso,
  );
}

/// La lista fija de documentos del operador (selfie, cédula anverso y cédula
/// reverso, las tres obligatorias) con lo ya enviado al servidor, su vista
/// previa y si el servidor deja reemplazarlo ([VersionesDocumentosRepositorio],
/// `GET /api/proveedores/documentos/resumen`). La foto se
/// comprime a menos de 300 KB y vive solo en memoria hasta que se sube: no se
/// guarda en disco ni en `drift`, ni se escribe en logs (ADR 0024, punto 7).
class DocumentosCubit extends Cubit<DocumentosEstado> {
  DocumentosCubit(
    this._repositorio,
    this._preparador,
    this._l10n, {
    VersionesDocumentosRepositorio? versiones,
  }) : _versiones = versiones,
       super(const DocumentosEstado());

  final CuentaProveedorRepositorio _repositorio;
  final PreparadorFoto _preparador;
  final AppLocalizations _l10n;
  final VersionesDocumentosRepositorio? _versiones;

  /// El requisito de cada tipo (página 1), con su versión y sus acciones.
  Map<TipoDocumentoProveedor, RequisitoDocumento> _requisitos = const {};

  /// Descarga la vista previa de una versión; `null` sin repositorio o sin
  /// imagen. Vive solo en memoria.
  Future<Uint8List?> vistaPrevia(String url) async =>
      _versiones?.vistaPrevia(url);

  int? _proveedorId;
  List<DocumentoEnviado> _enviados = const [];

  /// Fotos que fallaron al subir, por tipo, para el reintento.
  final Map<TipoDocumentoProveedor, DocumentoPorSubir> _pendientes = {};
  final Map<TipoDocumentoProveedor, String> _errores = {};
  final Set<TipoDocumentoProveedor> _subiendo = {};

  Future<void> cargar() async {
    emit(state.copiarCon(cargando: true, error: false, sinRed: false));
    try {
      final cuenta = await _repositorio.estado();
      _proveedorId = cuenta.proveedorId;
      _enviados = await _repositorio.documentos(cuenta.proveedorId);
      await _leerRequisitos();
      _publicar(cargando: false);
    } on SinConexion {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, error: true, sinRed: true));
      }
    } on OperacionRechazada {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, error: true, sinRed: false));
      }
    }
  }

  /// Relee el resumen por requisito. Si falla, se queda sin vista previa ni
  /// reemplazo: la lista de documentos sigue valiendo.
  Future<void> _leerRequisitos() async {
    final versiones = _versiones;
    final id = _proveedorId;
    if (versiones == null || id == null) return;
    try {
      final lista = await versiones.resumen(id);
      _requisitos = {
        for (final r in lista.reversed)
          if (r.pagina == 1) r.tipo: r,
      };
    } on Object {
      // Sin resumen: sin miniaturas; el estado sigue.
    }
  }

  /// Une lo que el servidor pide con lo ya enviado y con lo que está en curso.
  void _publicar({bool cargando = false, String? Function()? aviso}) {
    // El envío más reciente de cada tipo (la lista llega del más nuevo).
    final ultimo = <TipoDocumentoProveedor, DocumentoEnviado>{};
    for (final d in _enviados) {
      ultimo.putIfAbsent(d.tipo, () => d);
    }
    // Siempre los tres, en este orden: selfie, anverso y reverso.
    final tipos = TipoDocumentoProveedor.values;
    final items = [for (final tipo in tipos) _item(tipo, ultimo[tipo])];
    if (isClosed) return;
    emit(state.copiarCon(cargando: cargando, items: items, aviso: aviso));
  }

  ItemDocumento _item(TipoDocumentoProveedor tipo, DocumentoEnviado? enviado) {
    if (_subiendo.contains(tipo)) {
      return ItemDocumento(tipo: tipo, etapa: EtapaDocumento.subiendo);
    }
    if (_errores.containsKey(tipo)) {
      return ItemDocumento(
        tipo: tipo,
        etapa: EtapaDocumento.errorEnvio,
        mensaje: _errores[tipo],
      );
    }
    final requisito = _requisitos[tipo];
    if (enviado == null) {
      return ItemDocumento(tipo: tipo, etapa: EtapaDocumento.faltante);
    }
    return ItemDocumento(
      tipo: tipo,
      venceEn: enviado.venceEn,
      mensaje: enviado.motivoRechazo,
      version: requisito?.reemplazoPendiente ?? requisito?.versionActual,
      puedeReemplazar: requisito?.puedeSubir ?? false,
      reemplazoEnEspera: requisito?.tieneReemplazoEnEspera ?? false,
      etapa: switch (enviado.estado) {
        EstadoDocumentoEnviado.enRevision => EtapaDocumento.enRevision,
        EstadoDocumentoEnviado.aprobado => EtapaDocumento.aprobado,
        EstadoDocumentoEnviado.rechazado => EtapaDocumento.rechazado,
        EstadoDocumentoEnviado.vencido => EtapaDocumento.vencido,
      },
    );
  }

  /// Toma la foto y la devuelve ya comprimida, o `null` si la persona
  /// cancela, el sistema negó la cámara ([alDenegar]) o la foto no baja del
  /// tope de 300 KB (queda un aviso). La selfie sale siempre de la cámara
  /// frontal y la cédula de la cámara trasera: nunca de la galería, sin importar
  /// el origen.
  Future<DocumentoPorSubir?> tomar(
    TipoDocumentoProveedor tipo, {
    required void Function() alDenegar,
  }) async {
    try {
      final bytes = await _preparador.preparar(
        tipo.esSelfie ? OrigenFoto.selfie : OrigenFoto.camara,
      );
      if (bytes == null) return null;
      _publicar(aviso: () => null);
      return DocumentoPorSubir(tipo: tipo, bytes: bytes);
    } on PermisoCamaraDenegado {
      alDenegar();
      return null;
    } on CamaraNoDisponible {
      // Sin cámara (un simulador): se avisa; ninguna foto cae a la galería.
      _publicar(aviso: () => _l10n.documentosCamaraNoDisponible);
      return null;
    } on FotoMuyPesada {
      _publicar(aviso: () => _l10n.fotoMuyPesada);
      return null;
    } on FotoNoProcesable catch (e, pila) {
      registrarFalloFoto('documentos.tomar', e.causa, pila);
      _publicar(aviso: () => _l10n.fotoNoProcesable);
      return null;
    } on Object catch (e, pila) {
      // Cualquier otro fallo (plugin, memoria) no se pierde en silencio.
      registrarFalloFoto('documentos.tomar', e, pila);
      _publicar(aviso: () => _l10n.fotoNoProcesable);
      return null;
    }
  }

  /// Sube la foto. Si falla, la conserva en memoria para [reintentar].
  Future<void> enviar(DocumentoPorSubir documento) async {
    final id = _proveedorId;
    if (id == null) return;
    final tipo = documento.tipo;
    _errores.remove(tipo);
    _subiendo.add(tipo);
    _publicar(aviso: () => null);
    try {
      final nuevo = await _repositorio.subirDocumento(id, documento);
      _pendientes.remove(tipo);
      _enviados = [nuevo, ..._enviados];
      if (nuevo.siguientePaso == SiguientePasoProveedor.inicio && !isClosed) {
        emit(state.copiarCon(terminado: true));
      }
    } on SinConexion {
      _pendientes[tipo] = documento;
      _errores[tipo] = _l10n.documentosErrorSinRed;
    } on OperacionRechazada catch (e) {
      _pendientes[tipo] = documento;
      _errores[tipo] = e.mensaje;
    } on Object catch (e, pila) {
      // Un fallo inesperado deja la foto para reintentar, no la subida «en curso».
      registrarFalloFoto('documentos.enviar', e, pila);
      _pendientes[tipo] = documento;
      _errores[tipo] = _l10n.documentosErrorEnvio;
    } finally {
      _subiendo.remove(tipo);
    }
    await _leerRequisitos();
    _publicar();
  }

  Future<void> reintentar(TipoDocumentoProveedor tipo) async {
    final pendiente = _pendientes[tipo];
    if (pendiente != null) await enviar(pendiente);
  }

  /// Descarta una foto que no se pudo subir (para volver a tomarla).
  void descartar(TipoDocumentoProveedor tipo) {
    _pendientes.remove(tipo);
    _errores.remove(tipo);
    _publicar();
  }
}
