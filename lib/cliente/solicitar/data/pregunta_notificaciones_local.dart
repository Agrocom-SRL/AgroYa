import 'package:shared_preferences/shared_preferences.dart';

import '../domain/pregunta_notificaciones.dart';

/// La marca en `shared_preferences`: es del aparato y no es sensible.
class PreguntaNotificacionesLocal implements PreguntaNotificacionesStore {
  PreguntaNotificacionesLocal([Future<SharedPreferences>? preferencias])
    : _inyectadas = preferencias;

  final Future<SharedPreferences>? _inyectadas;

  /// Se abre al primer uso, no al construir: así crear las dependencias no
  /// exige que el motor de la plataforma esté listo.
  Future<SharedPreferences> get _preferencias =>
      _inyectadas ?? SharedPreferences.getInstance();
  static const _clave = 'cliente_notificaciones_preguntadas';

  @override
  Future<bool> yaPreguntada() async =>
      (await _preferencias).getBool(_clave) ?? false;

  @override
  Future<void> marcar() async => (await _preferencias).setBool(_clave, true);
}
