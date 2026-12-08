import '../../api/api_client.dart';
import '../../entorno/config_reverb.dart';
import '../../notificaciones/domain/bus_de_cambios.dart';
import '../domain/canal_en_vivo.dart';
import '../domain/puente_socket.dart';
import 'autorizador_broadcasting.dart';
import 'canal_en_vivo_pusher.dart';

/// Arma el [PuenteSocket] real de la sesión. Sin `REVERB_APP_KEY` el canal
/// queda apagado (`habilitado == false`) y la app sigue con su consulta.
PuenteSocket armarPuenteSocket({
  required ApiClient api,
  required BusDeCambios bus,
  ConfigReverb? config,
}) {
  final c = config ?? ConfigReverb.delEntorno();
  final autorizador = AutorizadorBroadcasting(api);
  final CanalEnVivo canal = c.habilitado
      ? CanalEnVivoPusher(
          uri: c.uri,
          origen: c.origen,
          autorizar: autorizador.autorizar,
        )
      : CanalEnVivoMemoria(habilitado: false);
  return PuenteSocket(
    canal: canal,
    bus: bus,
    idDeUsuario: autorizador.idDeUsuario,
  );
}
