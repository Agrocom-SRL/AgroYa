import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import '../../cultivos/domain/grupo_cultivo.dart';
import '../../solicitudes/domain/solicitud.dart';
import 'inicio_cliente_repositorio.dart';

/// Arma el resumen del inicio a partir de la lista de solicitudes (de la más
/// reciente a la más antigua) y de las propiedades. Regla pura: la comparten
/// el repositorio demo y el de red.
abstract final class ReglasInicioCliente {
  static const int maximoRecientes = 3;

  /// Qué solicitud activa se destaca: la que espera una decisión del cliente
  /// o la que está en marcha pesa más que una que solo espera ofertas.
  static int _peso(EstadoSolicitud e) => switch (e) {
    EstadoSolicitud.conOfertas => 0,
    EstadoSolicitud.enEjecucion => 1,
    EstadoSolicitud.adjudicada => 2,
    EstadoSolicitud.finalizada => 3,
    EstadoSolicitud.disputada => 4,
    _ => 5,
  };

  static ResumenInicio resumir({
    required String nombre,
    required List<Solicitud> solicitudes,
    String? empresa,
    String? fotoUrl,
    List<AvisoInicio> avisos = const [],
    int notificacionesSinLeer = 0,
    EstadoCuentaCliente estadoCuenta = EstadoCuentaCliente.aprobado,
    List<Lote>? lotes,
    DateTime? ahora,
  }) {
    // Las finalizadas sin calificar van en su propio bloque.
    final activas = solicitudes
        .where(
          (s) =>
              s.estado.activa &&
              !(s.estado == EstadoSolicitud.finalizada &&
                  s.puntajeDelCliente == null),
        )
        .toList();
    final ordenadas = [...activas]
      ..sort((a, b) => _peso(a.estado).compareTo(_peso(b.estado)));
    final enEjecucion = activas
        .where((s) => s.estado == EstadoSolicitud.enEjecucion)
        .firstOrNull;
    return ResumenInicio(
      nombre: nombre,
      empresa: empresa,
      fotoUrl: fotoUrl,
      solicitudActiva: ordenadas.isEmpty ? null : ordenadas.first,
      enEjecucion: enEjecucion,
      otrosActivos: ordenadas.isEmpty ? 0 : ordenadas.length - 1,
      porCalificar: solicitudes
          .where(
            (s) =>
                s.estado == EstadoSolicitud.finalizada &&
                s.puntajeDelCliente == null,
          )
          .toList(),
      recientes: solicitudes
          .where((s) => s.estado == EstadoSolicitud.calificada)
          .take(maximoRecientes)
          .toList(),
      avisos: avisos,
      notificacionesSinLeer: notificacionesSinLeer,
      estadoCuenta: estadoCuenta,
      propiedades: lotes?.length ?? 0,
      hectareasTotales: lotes?.fold<Decimal>(
        Decimal.zero,
        (suma, l) => suma + l.hectareas,
      ),
      campos: lotes == null ? const [] : agruparCultivos(lotes),
      franja: FranjaDelDia.de(ahora ?? DateTime.now()),
    );
  }
}
