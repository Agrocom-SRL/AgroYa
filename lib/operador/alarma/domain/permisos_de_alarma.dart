import 'package:agroya/nucleo/permisos/permiso_app.dart';

/// Lo que el operador debe tener en orden para que una solicitud nueva le
/// suene con la app cerrada o la pantalla apagada. Cada uno es un paso del
/// aviso del Inicio; el orden es el orden en que se piden.
enum PermisoDeAlarma {
  /// `POST_NOTIFICATIONS` (Android 13+) o el permiso de iOS, que incluye los
  /// avisos urgentes (time-sensitive).
  notificaciones,

  /// `USE_FULL_SCREEN_INTENT` (Android 14+: el usuario puede retirarlo).
  pantallaCompleta,

  /// `SYSTEM_ALERT_WINDOW`: mostrar sobre otras apps.
  sobreOtrasApps,

  /// Excluir la app de la optimización de batería.
  bateria,

  /// El usuario silenció el canal de solicitudes nuevas en los ajustes.
  canalSilenciado,
}

/// Lo que el sistema dice y hace con cada permiso. Abstracto para evaluarlo
/// con dobles en las pruebas: la implementación real vive en `data/`.
abstract interface class PlataformaDeAlarma {
  /// Solo Android tiene los permisos de pantalla completa, sobre otras apps,
  /// batería y canal; en iOS solo cuentan las notificaciones.
  bool get esAndroid;

  Future<EstadoPermiso> notificaciones();

  /// Muestra el aviso del sistema (o, si el sistema ya no pregunta, abre los
  /// ajustes de la app). Devuelve el estado resultante.
  Future<EstadoPermiso> pedirNotificaciones();

  Future<bool> pantallaCompleta();
  Future<void> abrirPantallaCompleta();

  Future<bool> sobreOtrasApps();
  Future<void> pedirSobreOtrasApps();

  /// ¿La app está excluida de la optimización de batería?
  Future<bool> sinOptimizarBateria();
  Future<void> pedirSinOptimizarBateria();

  /// ¿Silenció el usuario el canal de solicitudes nuevas?
  Future<bool> canalSilenciado();
  Future<void> abrirCanal();
}

/// Decide qué permisos faltan y lleva a activar cada uno. No guarda nada: el
/// estado real lo tiene el sistema y se vuelve a preguntar al volver a
/// primer plano.
class EvaluadorDePermisosDeAlarma {
  const EvaluadorDePermisosDeAlarma(this._plataforma);

  final PlataformaDeAlarma _plataforma;

  /// Los permisos que faltan, en el orden en que se piden; vacío si todo
  /// está bien. Una pregunta que falla se toma como «en orden»: nunca se
  /// muestra un aviso por no poder preguntar.
  Future<List<PermisoDeAlarma>> faltantes() async {
    final p = _plataforma;
    final faltan = <PermisoDeAlarma>[];
    if (!(await _seguro(p.notificaciones, EstadoPermiso.concedido)).permite) {
      faltan.add(PermisoDeAlarma.notificaciones);
    }
    if (!p.esAndroid) return faltan;
    if (!await _seguro(p.pantallaCompleta, true)) {
      faltan.add(PermisoDeAlarma.pantallaCompleta);
    }
    if (!await _seguro(p.sobreOtrasApps, true)) {
      faltan.add(PermisoDeAlarma.sobreOtrasApps);
    }
    if (!await _seguro(p.sinOptimizarBateria, true)) {
      faltan.add(PermisoDeAlarma.bateria);
    }
    if (await _seguro(p.canalSilenciado, false)) {
      faltan.add(PermisoDeAlarma.canalSilenciado);
    }
    return faltan;
  }

  /// Lleva a activar [permiso]: el aviso del sistema o su pantalla de
  /// ajustes. Con el permiso concedido o el canal arreglado, el aviso
  /// desaparece en la siguiente evaluación.
  Future<void> activar(PermisoDeAlarma permiso) async {
    final p = _plataforma;
    try {
      switch (permiso) {
        case PermisoDeAlarma.notificaciones:
          await p.pedirNotificaciones();
        case PermisoDeAlarma.pantallaCompleta:
          await p.abrirPantallaCompleta();
        case PermisoDeAlarma.sobreOtrasApps:
          await p.pedirSobreOtrasApps();
        case PermisoDeAlarma.bateria:
          await p.pedirSinOptimizarBateria();
        case PermisoDeAlarma.canalSilenciado:
          await p.abrirCanal();
      }
    } on Object {
      // Sin pantalla a la que ir, el aviso sigue y se reintenta al tocar.
    }
  }

  Future<T> _seguro<T>(Future<T> Function() pregunta, T porDefecto) async {
    try {
      return await pregunta();
    } on Object {
      return porDefecto;
    }
  }
}
