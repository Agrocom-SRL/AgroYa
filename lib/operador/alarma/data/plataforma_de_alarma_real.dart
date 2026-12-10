import 'package:permission_handler/permission_handler.dart';

import 'package:agroya/nucleo/notificaciones/data/ajustes_de_avisos_nativos.dart';
import 'package:agroya/nucleo/notificaciones/domain/ajustes_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/permisos_servicio.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';

/// `PlataformaDeAlarma` con `permission_handler` (notificaciones, sobre otras
/// apps y batería) y el canal de plataforma propio de Android
/// ([AjustesDeAvisos]: pantalla completa y canal). Si el sistema no responde
/// (pruebas, plataforma sin el plugin) dice que todo está en orden.
class PlataformaDeAlarmaReal implements PlataformaDeAlarma {
  PlataformaDeAlarmaReal({AjustesDeAvisos? ajustes, PermisosServicio? permisos})
    : _ajustes = ajustes ?? const AjustesDeAvisosNativos(),
      _permisos = permisos;

  final AjustesDeAvisos _ajustes;
  final PermisosServicio? _permisos;

  PermisosServicio get _servicio => _permisos ?? PermisosServicio.instancia;

  @override
  bool get esAndroid => _ajustes.esAndroid;

  @override
  Future<EstadoPermiso> notificaciones() =>
      _servicio.estado(PermisoApp.notificaciones);

  @override
  Future<EstadoPermiso> pedirNotificaciones() async {
    final estado = await _servicio.solicitar(PermisoApp.notificaciones);
    // Si el sistema ya no pregunta, lo único que queda son los ajustes.
    if (estado == EstadoPermiso.denegadoParaSiempre) {
      await _servicio.abrirAjustes();
    }
    return estado;
  }

  @override
  Future<bool> pantallaCompleta() => _ajustes.pantallaCompletaPermitida();

  @override
  Future<void> abrirPantallaCompleta() => _ajustes.abrirPantallaCompleta();

  @override
  Future<bool> sobreOtrasApps() => Permission.systemAlertWindow.isGranted;

  @override
  Future<void> pedirSobreOtrasApps() async {
    await Permission.systemAlertWindow.request();
  }

  @override
  Future<bool> sinOptimizarBateria() =>
      Permission.ignoreBatteryOptimizations.isGranted;

  @override
  Future<void> pedirSinOptimizarBateria() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  @override
  Future<bool> canalSilenciado() =>
      _ajustes.canalSilenciado(CategoriaAviso.nuevasSolicitudes.canalAndroid);

  @override
  Future<void> abrirCanal() =>
      _ajustes.abrirCanal(CategoriaAviso.nuevasSolicitudes.canalAndroid);
}
