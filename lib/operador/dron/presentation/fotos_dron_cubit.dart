import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    show FotoDronLista;
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

class FotosDronEstado {
  const FotosDronEstado({
    this.cargando = true,
    this.fotos = const [],
    this.enCurso = false,
    this.soloTitular = false,
    this.fallaCarga,
    this.aviso,
  });

  final bool cargando;

  /// Las que tiene el servidor, en su orden: «Foto 1», «Foto 2»…
  final List<FotoDelDron> fotos;

  /// Subiendo o quitando una foto.
  final bool enCurso;

  /// El servidor no deja gestionar las fotos: la cuenta no es la titular.
  final bool soloTitular;

  /// Por qué no se pudieron leer; `null` si se leyeron.
  final ({String mensaje, bool sinRed})? fallaCarga;

  /// Por qué falló lo último que se intentó con una foto.
  final String? aviso;

  FotosDronEstado copiarCon({
    bool? cargando,
    List<FotoDelDron>? fotos,
    bool? enCurso,
    bool? soloTitular,
    ({String mensaje, bool sinRed})? Function()? fallaCarga,
    String? Function()? aviso,
  }) => FotosDronEstado(
    cargando: cargando ?? this.cargando,
    fotos: fotos ?? this.fotos,
    enCurso: enCurso ?? this.enCurso,
    soloTitular: soloTitular ?? this.soloTitular,
    fallaCarga: fallaCarga != null ? fallaCarga() : this.fallaCarga,
    aviso: aviso != null ? aviso() : this.aviso,
  );
}

/// Las fotos de un dron que ya existe, sea cual sea su estado: también con el
/// dron aprobado (ADR 0063). Usa solo `/api/proveedores/drones/{id}/fotos`:
/// cada foto se sube y se quita en el momento, sin tocar los datos del dron.
class FotosDronCubit extends Cubit<FotosDronEstado> {
  FotosDronCubit(this._repositorio, this._preparador, this._l10n, this.dronId)
    : super(const FotosDronEstado());

  final DronesRepositorio _repositorio;
  final PreparadorFoto _preparador;
  final AppLocalizations _l10n;
  final String dronId;

  Future<void> cargar() async {
    _emitir(state.copiarCon(cargando: true, fallaCarga: () => null));
    try {
      final fotos = await _repositorio.fotos(dronId);
      _emitir(state.copiarCon(cargando: false, fotos: fotos));
    } on Object catch (e) {
      if (_esDeOtro(e)) {
        _emitir(state.copiarCon(cargando: false, soloTitular: true));
        return;
      }
      _emitir(
        state.copiarCon(
          cargando: false,
          fallaCarga: () => describirFalla(
            e,
            l10n: _l10n,
            porDefecto: _l10n.proveedorDronRevisaConexionVolveIntentar,
          ),
        ),
      );
    }
  }

  void descartarAviso() {
    if (state.aviso != null) _emitir(state.copiarCon(aviso: () => null));
  }

  /// Toma o elige una foto y la deja lista para [subir]; `null` si se canceló
  /// o falló (el motivo queda en `aviso`). [alDenegar] se llama si el sistema
  /// negó la cámara.
  Future<FotoDronLista?> elegir(
    OrigenFoto origen, {
    void Function()? alDenegar,
  }) async {
    if (state.enCurso) return null;
    descartarAviso();
    try {
      final bytes = await _preparador.preparar(origen);
      return bytes == null ? null : FotoDronLista(bytes);
    } on PermisoCamaraDenegado {
      alDenegar?.call();
    } on CamaraNoDisponible {
      _avisar(_l10n.documentosCamaraNoDisponible);
    } on FotoMuyPesada {
      _avisar(_l10n.fotoMuyPesada);
    } on Object catch (e, pila) {
      registrarFalloFoto(
        'dron.elegirFoto',
        e is FotoNoProcesable ? e.causa : e,
        pila,
      );
      _avisar(_l10n.fotoNoProcesable);
    }
    return null;
  }

  /// Sube [foto]. Con [reemplazaA], ocupa el lugar de esa foto, que se quita
  /// recién cuando la nueva ya está en el servidor: si algo falla, no se
  /// pierde la anterior. Devuelve la foto guardada, o `null` si no subió.
  Future<FotoDelDron?> subir(FotoDronLista foto, {int? reemplazaA}) async {
    if (state.enCurso) return null;
    _emitir(state.copiarCon(enCurso: true, aviso: () => null));
    final FotoDelDron nueva;
    try {
      nueva = await _repositorio.subirFoto(dronId, foto);
    } on Object catch (e) {
      _fallo(e, _l10n.proveedorDronFotoErrorSubir);
      return null;
    }
    final fotos = [...state.fotos];
    final i = fotos.indexWhere((f) => f.id == reemplazaA);
    fotos.insert(i < 0 ? fotos.length : i, nueva);
    _emitir(state.copiarCon(fotos: fotos));
    if (i >= 0) {
      try {
        await _repositorio.borrarFoto(dronId, reemplazaA!);
        _sacar(reemplazaA);
      } on Object catch (e) {
        _fallo(e, _l10n.proveedorDronFotoErrorQuitar);
        return nueva;
      }
    }
    _emitir(state.copiarCon(enCurso: false));
    return nueva;
  }

  /// Quita una foto; el servidor no deja quitar una aprobada. `true` si salió.
  Future<bool> quitar(int fotoId) async {
    if (state.enCurso) return false;
    _emitir(state.copiarCon(enCurso: true, aviso: () => null));
    try {
      await _repositorio.borrarFoto(dronId, fotoId);
    } on Object catch (e) {
      _fallo(e, _l10n.proveedorDronFotoErrorQuitar);
      return false;
    }
    _sacar(fotoId);
    _emitir(state.copiarCon(enCurso: false));
    return true;
  }

  void _sacar(int fotoId) => _emitir(
    state.copiarCon(
      fotos: [
        for (final f in state.fotos)
          if (f.id != fotoId) f,
      ],
    ),
  );

  void _fallo(Object e, String porDefecto) => _emitir(
    state.copiarCon(
      enCurso: false,
      aviso: () => _esDeOtro(e)
          ? _l10n.proveedorDronFotosSoloTitular
          : describirFalla(e, l10n: _l10n, porDefecto: porDefecto).mensaje,
    ),
  );

  void _avisar(String mensaje) =>
      _emitir(state.copiarCon(aviso: () => mensaje));

  void _emitir(FotosDronEstado estado) {
    if (!isClosed) emit(estado);
  }

  /// `403` (el rol no gestiona drones) o `404` (el dron es de otro
  /// proveedor): solo el titular ve y sube las fotos.
  static bool _esDeOtro(Object e) =>
      e is OperacionRechazada && (e.codigo == 403 || e.codigo == 404);
}
