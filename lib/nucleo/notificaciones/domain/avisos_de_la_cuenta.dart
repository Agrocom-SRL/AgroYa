import '../notificador_local.dart';
import 'aviso.dart';
import 'fuente_de_push.dart';
import 'presentador_avisos.dart';

/// Lo que una app necesita para mostrar los avisos de la cuenta: la bandeja
/// y, si hay, quien los presenta como notificación del sistema. Se provee una
/// vez en el árbol y la campana del encabezado lo lee.
class AvisosDeLaCuenta {
  const AvisosDeLaCuenta({
    required this.bandeja,
    this.presentador,
    this.control,
    this.fuentePush,
  });

  final BandejaRepositorio bandeja;
  final PresentadorAvisos? presentador;

  /// Atiende el toque de una notificación; sin él (demo y pruebas), tocarla
  /// no hace nada.
  final ControlNotificaciones? control;

  /// Los push del servidor; sin él (demo y pruebas) no hay push.
  final FuenteDePush? fuentePush;
}
