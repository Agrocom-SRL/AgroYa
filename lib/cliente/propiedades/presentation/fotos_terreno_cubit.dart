import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/cliente/propiedades/presentation/fotos_terreno_estado.dart';

export 'package:agroya/cliente/propiedades/presentation/fotos_terreno_estado.dart';

/// Galería de hasta 8 fotos de la propiedad (ADR 0020), compartida por el
/// detalle de la propiedad y la publicación de una solicitud: las fotos son de
/// la propiedad, se suban donde se suban.
///
/// Con un terreno ya guardado cada foto sube al elegirla. Con un contorno
/// nuevo todavía no hay terreno al que subir: las fotos quedan pendientes en
/// este celular y salen con [subirPendientes] cuando la solicitud se
/// publica y el terreno existe.
class FotosTerrenoCubit extends Cubit<FotosTerrenoEstado> {
  FotosTerrenoCubit(this._repositorio, this._preparador, this._l10n)
    : super(const FotosTerrenoEstado());

  final FotosTerrenoRepositorio _repositorio;
  final PreparadorFoto _preparador;
  final AppLocalizations _l10n;

  final _porTerreno = <int, List<FotoDeTerreno>>{};
  var _pendientes = <FotoDeTerreno>[];
  final _quitadas = <int>{};
  var _siguiente = 0;

  String _clave() => 'foto-${_siguiente++}';

  /// Cambia el terreno sobre el que se trabaja: uno guardado (con sus
  /// [iniciales]) o `null` para el contorno nuevo.
  void usarTerreno(int? terrenoId, [List<FotoTerreno> iniciales = const []]) {
    final fotos = terrenoId == null
        ? _pendientes
        : _porTerreno.putIfAbsent(
            terrenoId,
            () => [for (final f in iniciales) FotoDeTerreno.guardada(f)],
          );
    emit(
      FotosTerrenoEstado(
        fotos: fotos,
        terrenoId: terrenoId,
        cambios: state.cambios,
      ),
    );
  }

  /// Pone al día las fotos de [terrenoId] con las que acaba de leer el
  /// servidor. Lo que la persona hizo mientras llegaba esa lectura manda: una
  /// foto que subió o que falló se queda y una que quitó no vuelve.
  void sincronizar(int terrenoId, List<FotoTerreno> delServidor) {
    if (isClosed) return;
    final actuales = _porTerreno[terrenoId] ?? const <FotoDeTerreno>[];
    final porId = {
      for (final f in actuales)
        if (f.id != null) f.id!: f,
    };
    final ids = {for (final f in delServidor) f.id};
    final fotos = [
      for (final f in delServidor)
        if (!_quitadas.contains(f.id))
          porId[f.id]?.copiarCon(servidor: f) ?? FotoDeTerreno.guardada(f),
      for (final f in actuales)
        if (f.bytes != null && !ids.contains(f.id)) f,
    ];
    _porTerreno[terrenoId] = fotos;
    emit(state.copiarCon(fotos: fotos, terrenoId: terrenoId));
  }

  void _guardarLista(List<FotoDeTerreno> fotos) {
    final id = state.terrenoId;
    if (id == null) {
      _pendientes = fotos;
    } else {
      _porTerreno[id] = fotos;
    }
  }

  void _emitir(
    List<FotoDeTerreno> fotos, {
    String? mensaje,
    bool error = false,
    bool sinRed = false,
  }) {
    _guardarLista(fotos);
    if (isClosed) return;
    emit(
      state.copiarCon(
        fotos: fotos,
        mensaje: mensaje,
        esError: error,
        sinRed: sinRed,
      ),
    );
  }

  /// Elige una foto, la comprime y, si el terreno ya existe, la sube.
  Future<void> agregar(OrigenFoto origen) async {
    if (state.lleno) {
      emit(
        state.copiarCon(
          mensaje: _l10n.terrenosFotosMaximo(FotosTerrenoRepositorio.maximo),
          esError: true,
          sinRed: false,
        ),
      );
      return;
    }
    final terreno = state.terrenoId;
    try {
      final bytes = await _preparador.preparar(origen);
      if (bytes == null || isClosed) return;
      if (state.terrenoId != terreno) return;
      final nueva = FotoDeTerreno(
        clave: _clave(),
        situacion: terreno == null
            ? SituacionFoto.pendiente
            : SituacionFoto.subiendo,
        bytes: bytes,
      );
      _emitir([...state.fotos, nueva]);
      if (terreno != null) await _subir(nueva.clave);
    } on Object catch (e) {
      final f = describirFalla(
        e,
        l10n: _l10n,
        porDefecto: _l10n.terrenosFotoNoPreparada,
      );
      if (!isClosed) {
        emit(
          state.copiarCon(mensaje: f.mensaje, esError: true, sinRed: f.sinRed),
        );
      }
    }
  }

  Future<void> _subir(String clave) async {
    final terreno = state.terrenoId;
    if (terreno == null) return;
    final foto = _buscar(terreno, clave);
    final bytes = foto?.bytes;
    if (foto == null || bytes == null) return;
    _cambiar(
      terreno,
      clave,
      (f) => f.copiarCon(situacion: SituacionFoto.subiendo),
    );
    try {
      final subida = await _repositorio.subir(terreno, bytes);
      _cambiar(
        terreno,
        clave,
        (f) => f.copiarCon(situacion: SituacionFoto.guardada, servidor: subida),
        mensaje: _l10n.terrenosFotoGuardada,
        cambio: true,
      );
    } on Object catch (e) {
      final falla = describirFalla(
        e,
        l10n: _l10n,
        porDefecto: _l10n.terrenosFotoNoSubida,
      );
      _cambiar(
        terreno,
        clave,
        (foto) => foto.copiarCon(situacion: SituacionFoto.fallida),
        mensaje: falla.mensaje,
        fallo: e,
        error: true,
        sinRed: falla.sinRed,
      );
    }
  }

  FotoDeTerreno? _buscar(int terreno, String clave) {
    for (final f in _porTerreno[terreno] ?? const <FotoDeTerreno>[]) {
      if (f.clave == clave) return f;
    }
    return null;
  }

  /// Cambia la foto [clave] de [terreno], o la saca si [transformar] devuelve
  /// `null`. Con [cambio], el servidor ya tiene una foto más o una menos.
  void _cambiar(
    int terreno,
    String clave,
    FotoDeTerreno? Function(FotoDeTerreno) transformar, {
    String? mensaje,
    bool error = false,
    bool sinRed = false,
    bool cambio = false,
    Object? fallo,
  }) {
    final lista = [
      for (final f in _porTerreno[terreno] ?? const <FotoDeTerreno>[])
        ?(f.clave == clave ? transformar(f) : f),
    ];
    _porTerreno[terreno] = lista;
    if (isClosed || state.terrenoId != terreno) return;
    emit(
      state.copiarCon(
        fotos: lista,
        mensaje: mensaje,
        esError: error,
        sinRed: sinRed,
        cambios: cambio ? state.cambios + 1 : null,
        bloqueo: fallo is OperacionRechazada && esBloqueoDeCuenta(fallo.motivo)
            ? fallo.mensaje
            : null,
      ),
    );
  }

  /// Repite la subida de una foto que falló.
  Future<void> reintentar(String clave) => _subir(clave);

  /// Quita una foto: del servidor si ya estaba guardada.
  Future<void> quitar(String clave) async {
    final terreno = state.terrenoId;
    final foto = [
      for (final f in state.fotos)
        if (f.clave == clave) f,
    ].firstOrNull;
    if (foto == null ||
        foto.situacion == SituacionFoto.subiendo ||
        foto.situacion == SituacionFoto.quitando) {
      return;
    }
    if (terreno == null ||
        foto.id == null ||
        foto.situacion != SituacionFoto.guardada) {
      _emitir([
        for (final f in state.fotos)
          if (f.clave != clave) f,
      ], mensaje: _l10n.terrenosFotoQuitada);
      return;
    }
    _cambiar(
      terreno,
      clave,
      (f) => f.copiarCon(situacion: SituacionFoto.quitando),
    );
    try {
      await _repositorio.borrar(terreno, foto.id!);
    } on Object catch (e) {
      // 404: ya no estaba en el servidor; la pantalla la quita igual.
      if (e is! OperacionRechazada || e.codigo != 404) {
        final falla = describirFalla(
          e,
          l10n: _l10n,
          porDefecto: _l10n.terrenosFotoNoQuitada,
        );
        _cambiar(
          terreno,
          clave,
          (f) => f.copiarCon(situacion: SituacionFoto.guardada),
          mensaje: falla.mensaje,
          fallo: e,
          error: true,
          sinRed: falla.sinRed,
        );
        return;
      }
    }
    _quitadas.add(foto.id!);
    _cambiar(
      terreno,
      clave,
      (_) => null,
      mensaje: _l10n.terrenosFotoQuitada,
      cambio: true,
    );
  }

  /// Sube las fotos que se eligieron antes de que el terreno existiera.
  /// Devuelve cuántas no pudieron subir (el terreno ya está creado: el
  /// cliente las agrega luego desde el lote).
  Future<int> subirPendientes(int terrenoId) async {
    var fallidas = 0;
    for (final f in List.of(_pendientes)) {
      final bytes = f.bytes;
      if (bytes == null) continue;
      try {
        await _repositorio.subir(terrenoId, bytes);
      } on Object {
        fallidas++;
      }
    }
    _pendientes = [];
    return fallidas;
  }

  /// Cuántas fotos esperan terreno.
  int get pendientes => _pendientes.length;
}
