import 'aviso.dart';
import 'bus_de_cambios.dart';
import 'canal_aviso.dart';
import 'presentador_avisos.dart';
import 'bus_de_cambios.dart';

/// Revisa en primer plano los avisos de la cuenta que el servidor ya generó
/// (`GET /api/notificaciones`) y decide cuáles destacar dentro de la app. Lo
/// comparten las dos apps: cada una lo corre con su temporizador
/// (`RevisorEnPrimerPlano`) y decide cómo mostrar lo que devuelve.
///
/// - Lo nuevo sale como notificación del sistema por [PresentadorAvisos], que
///   no repite lo ya presentado (venga de la campana o de esta revisión).
/// - Un mensaje del chat que ya está abierto no suena ni se destaca.
/// - Un aviso de la negociación que ya está abierta no avisa: publica el
///   cambio en el [BusDeCambios] y la pantalla se refresca.
/// - Cuando llegó algo, la campana relee su insignia.
///
/// No interpreta rondas ni vigencias: el texto y el destino son los del aviso.
class RevisorAvisos {
  RevisorAvisos({
    required BandejaRepositorio bandeja,
    required PresentadorAvisos presentador,
    required BusDeCambios bus,
  }) : _bandeja = bandeja,
       _presentador = presentador,
       _bus = bus;

  final BandejaRepositorio _bandeja;
  final PresentadorAvisos _presentador;
  final BusDeCambios _bus;

  /// Lee la bandeja y devuelve los avisos nuevos de la negociación (canal de
  /// ofertas) que conviene destacar con un banner o una alarma. Lanza
  /// `FallaMarketplace` sin red: quien llama no hace nada y reintenta luego.
  Future<List<Aviso>> revisar() async {
    final bandeja = await _bandeja.leer();
    final nuevos = await _presentador.presentarNuevos(
      bandeja,
      omitir: (a) {
        final solicitud = a.recursoTipo == 'solicitud' ? a.recursoId : null;
        if (solicitud == null) return false;
        _publicar(a, solicitud);
        if (a.canal == CanalAviso.mensajes &&
            _bus.chatAbierto.value == solicitud) {
          return true;
        }
        if (a.canal == CanalAviso.ofertas &&
            _bus.negociacionAbierta.value == solicitud) {
          return true;
        }
        return false;
      },
    );
    if (nuevos.isNotEmpty) _bus.avisarBandeja();
    return [
      for (final a in nuevos)
        if (a.canal == CanalAviso.ofertas) a,
    ];
  }

  /// Cada aviso nuevo de una solicitud entra al bus: las pantallas abiertas
  /// de esa solicitud se suscriben y recargan.
  void _publicar(Aviso a, int solicitud) {
    if (a.canal == CanalAviso.mensajes) {
      _bus.publicarMensaje(solicitud, fuente: FuenteDeCambio.consulta);
    } else {
      _bus.publicarCambio(
        solicitud,
        fuente: FuenteDeCambio.consulta,
        estado: a.estado,
        tipoDeAviso: a.tipo,
      );
    }
  }
}
