import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

enum EtapaSubida { subiendo, error, rechazadoLocal }

/// Un archivo en la cola de subida: cada uno con su propio estado.
class SubidaArchivo {
  const SubidaArchivo({
    required this.clave,
    required this.tipo,
    required this.nombre,
    required this.etapa,
    this.mensaje,
  });

  final int clave;
  final TipoDocumentoProveedor tipo;
  final String nombre;
  final EtapaSubida etapa;
  final String? mensaje;

  bool get puedeReintentar => etapa == EtapaSubida.error;

  SubidaArchivo con(EtapaSubida etapa, {String? mensaje}) => SubidaArchivo(
    clave: clave,
    tipo: tipo,
    nombre: nombre,
    etapa: etapa,
    mensaje: mensaje,
  );
}

class VersionesEstado {
  const VersionesEstado({
    this.cargando = true,
    this.error = false,
    this.sinRed = false,
    this.requisitos = const [],
    this.cola = const [],
    this.mensajeAnular,
  });

  final bool cargando;
  final bool error;
  final bool sinRed;
  final List<RequisitoDocumento> requisitos;

  /// Subidas en curso o fallidas; las que terminan bien salen de la cola.
  final List<SubidaArchivo> cola;

  /// El servidor no dejó anular (ya la revisaron, por ejemplo).
  final String? mensajeAnular;

  VersionesEstado copiarCon({
    bool? cargando,
    bool? error,
    bool? sinRed,
    List<RequisitoDocumento>? requisitos,
    List<SubidaArchivo>? cola,
    String? Function()? mensajeAnular,
  }) => VersionesEstado(
    cargando: cargando ?? this.cargando,
    error: error ?? this.error,
    sinRed: sinRed ?? this.sinRed,
    requisitos: requisitos ?? this.requisitos,
    cola: cola ?? this.cola,
    mensajeAnular: mensajeAnular != null ? mensajeAnular() : this.mensajeAnular,
  );
}

/// Documentos con versiones (ADR 0043): subida múltiple con una petición
/// independiente por archivo, anular y reemplazo pendiente. El servidor decide
/// qué versión vale y qué acciones hay; la app solo las muestra.
class VersionesCubit extends Cubit<VersionesEstado> {
  VersionesCubit(this._repositorio, this._cuenta, this._l10n)
    : super(const VersionesEstado());

  final VersionesDocumentosRepositorio _repositorio;
  final CuentaProveedorRepositorio _cuenta;
  final AppLocalizations _l10n;

  int? _proveedorId;
  LimitesDocumento _limites = const LimitesDocumento();
  int _siguiente = 0;
  final Map<int, ArchivoPorSubir> _archivos = {};

  Future<void> cargar() async {
    emit(state.copiarCon(cargando: true, error: false, sinRed: false));
    try {
      _proveedorId ??= (await _cuenta.estado()).proveedorId;
      try {
        _limites = await _repositorio.limites();
      } on Object {
        // Sin límites del servidor se usan los del contrato (50 MB).
      }
      final r = await _repositorio.resumen(_proveedorId!);
      if (!isClosed) emit(state.copiarCon(cargando: false, requisitos: r));
    } on SinConexion {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, error: true, sinRed: true));
      }
    } on OperacionRechazada {
      if (!isClosed) emit(state.copiarCon(cargando: false, error: true));
    }
  }

  String _mensaje(ProblemaArchivo p) => switch (p) {
    ProblemaArchivo.muyPesado => _l10n.versionesArchivoMuyPesado(
      _limites.pesoMaximoMb,
    ),
    ProblemaArchivo.formatoNoAdmitido => _l10n.versionesFormatoNoAdmitido,
    ProblemaArchivo.vacio => _l10n.versionesArchivoVacio,
  };

  /// Sube cada archivo por separado y a la vez: el fallo de uno no frena a los
  /// demás. Un archivo que no pasa la validación local queda con su mensaje,
  /// sin llegar al servidor.
  Future<void> subirArchivos(
    TipoDocumentoProveedor tipo,
    List<ArchivoPorSubir> archivos,
  ) async {
    final nuevos = <SubidaArchivo>[];
    final validos = <int>[];
    for (final a in archivos) {
      final clave = _siguiente++;
      final problema = _limites.validar(a);
      nuevos.add(
        SubidaArchivo(
          clave: clave,
          tipo: tipo,
          nombre: a.nombre,
          etapa: problema == null
              ? EtapaSubida.subiendo
              : EtapaSubida.rechazadoLocal,
          mensaje: problema == null ? null : _mensaje(problema),
        ),
      );
      if (problema == null) {
        _archivos[clave] = a;
        validos.add(clave);
      }
    }
    emit(state.copiarCon(cola: [...state.cola, ...nuevos]));
    await Future.wait([for (final c in validos) _enviar(c)]);
    await _releer();
  }

  Future<void> _enviar(int clave) async {
    final id = _proveedorId;
    final archivo = _archivos[clave];
    if (id == null || archivo == null) return;
    final tipo = state.cola.firstWhere((s) => s.clave == clave).tipo;
    try {
      await _repositorio.subir(id, tipo, archivo);
      _archivos.remove(clave);
      _poner(clave, null);
    } on SinConexion {
      _poner(clave, EtapaSubida.error, _l10n.documentosErrorSinRed);
    } on OperacionRechazada catch (e) {
      _poner(clave, EtapaSubida.error, e.mensaje);
    } on Object {
      _poner(clave, EtapaSubida.error, _l10n.documentosErrorEnvio);
    }
  }

  /// `etapa` nula saca el archivo de la cola (subió bien).
  void _poner(int clave, EtapaSubida? etapa, [String? mensaje]) {
    if (isClosed) return;
    emit(
      state.copiarCon(
        cola: [
          for (final s in state.cola)
            if (s.clave != clave)
              s
            else if (etapa != null)
              s.con(etapa, mensaje: mensaje),
        ],
      ),
    );
  }

  Future<void> reintentar(int clave) async {
    _poner(clave, EtapaSubida.subiendo);
    await _enviar(clave);
    await _releer();
  }

  void descartar(int clave) {
    _archivos.remove(clave);
    _poner(clave, null);
  }

  Future<void> anular(int versionId) async {
    emit(state.copiarCon(mensajeAnular: () => null));
    try {
      await _repositorio.anular(versionId);
    } on SinConexion {
      emit(state.copiarCon(mensajeAnular: () => _l10n.documentosErrorSinRed));
    } on OperacionRechazada catch (e) {
      emit(state.copiarCon(mensajeAnular: () => e.mensaje));
    }
    await _releer();
  }

  Future<void> _releer() async {
    final id = _proveedorId;
    if (id == null || isClosed) return;
    try {
      final r = await _repositorio.resumen(id);
      if (!isClosed) emit(state.copiarCon(requisitos: r));
    } on Object {
      // Se queda lo que había; «Actualizar» vuelve a cargar.
    }
  }
}
