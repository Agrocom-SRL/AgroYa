import '../notificador_local.dart';
import 'destino_aviso.dart';
import 'fuente_de_push.dart';

/// Id de la notificación de la alarma de nueva solicitud: la misma que usa la
/// alarma de la app abierta, así hay una sola en la bandeja.
const idNotificacionAlarma = 7001;

/// Con el servidor en modo «solo datos» (`FCM_ALARMA_SOLO_DATOS`, ADR 0068
/// punto 5) la alarma llega como un mensaje de datos con prioridad alta y la
/// app arma su propia notificación de pantalla completa con el proceso vivo:
/// categoría alarma, sonido repetido y «Omitir», y al tocarla abre la
/// solicitud. Devuelve si la mostró.
///
/// No hace nada si el push no es una alarma, si trae `notification` (la
/// muestra el sistema, que ya suena por el canal) o si no trae el texto.
Future<bool> mostrarAlarmaDeDatos(
  MensajePush push,
  NotificadorLocal notificador, {
  required bool conNotificacionDelSistema,
}) async {
  if (!push.alarma || conNotificacionDelSistema) return false;
  final titulo = push.titulo;
  final cuerpo = push.cuerpo;
  if (titulo == null || titulo.isEmpty || cuerpo == null) return false;
  await notificador.mostrar(
    id: idNotificacionAlarma,
    titulo: titulo,
    cuerpo: cuerpo,
    categoria: push.categoria,
    carga: DestinoAviso(push.recursoTipo, push.recursoId).carga,
  );
  return true;
}
