import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/version.dart';

enum FaseVersion { libre, bloqueada, recomendada }

class EstadoVersion {
  const EstadoVersion({this.fase = FaseVersion.libre, this.urlTienda});

  final FaseVersion fase;
  final String? urlTienda;

  @override
  bool operator ==(Object other) =>
      other is EstadoVersion &&
      other.fase == fase &&
      other.urlTienda == urlTienda;

  @override
  int get hashCode => Object.hash(fase, urlTienda);
}

/// Decide si esta versión de la app se bloquea (bajo la mínima o `426`), se
/// recomienda actualizar (una vez por arranque) o sigue libre. El servidor
/// dice las versiones; la app solo compara. Sin red o con la consulta
/// fallida no cambia nada.
class VersionCubit extends Cubit<EstadoVersion> {
  VersionCubit(
    this._repositorio, {
    required this.app,
    required this.plataforma,
    required Future<String> Function() versionActual,
  }) : _versionActual = versionActual,
       super(const EstadoVersion());

  final VersionRepositorio _repositorio;
  final String app;
  final String plataforma;
  final Future<String> Function() _versionActual;

  bool _recomendacionVista = false;
  String? _ultimaUrl;

  /// Al arrancar y al volver a primer plano.
  Future<void> consultar() async {
    try {
      final exigencia = await _repositorio.consultar(
        app: app,
        plataforma: plataforma,
      );
      final actual = VersionSemver.tryParse(await _versionActual());
      final minima = VersionSemver.tryParse(exigencia.minima);
      final recomendada = VersionSemver.tryParse(exigencia.recomendada);
      if (isClosed || actual == null) return;
      _ultimaUrl = exigencia.urlTienda;
      if (minima != null && actual < minima) {
        emit(
          EstadoVersion(
            fase: FaseVersion.bloqueada,
            urlTienda: exigencia.urlTienda,
          ),
        );
      } else if (recomendada != null &&
          actual < recomendada &&
          !_recomendacionVista) {
        _recomendacionVista = true;
        emit(
          EstadoVersion(
            fase: FaseVersion.recomendada,
            urlTienda: exigencia.urlTienda,
          ),
        );
      } else if (state.fase == FaseVersion.bloqueada) {
        emit(const EstadoVersion());
      }
    } on Object {
      // Sin red o con error: la app sigue y no avisa.
    }
  }

  /// Una petición recibió `426 actualizacion_requerida`.
  void exigirActualizacion(String? urlTienda) {
    if (isClosed) return;
    final url = urlTienda ?? _ultimaUrl;
    if (state.fase == FaseVersion.bloqueada && state.urlTienda == url) return;
    emit(EstadoVersion(fase: FaseVersion.bloqueada, urlTienda: url));
  }

  /// «Ahora no» del aviso de versión recomendada.
  void ahoraNo() {
    if (state.fase == FaseVersion.recomendada) emit(const EstadoVersion());
  }
}
