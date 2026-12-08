import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import '../../cultivos/domain/grupo_cultivo.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../../nucleo/ui/saludo_por_hora.dart';
import 'inicio_cliente_repositorio.dart';

/// Arma el resumen del inicio a partir de la lista de solicitudes (de la más
/// reciente a la más antigua) y de las propiedades. Regla pura: la comparten
/// el repositorio demo y el de red.
abstract final class ReglasInicioCliente {
  static const int maximoRecientes = 3;

  /// Cuántas propiedades muestra el carrusel «Mis campos»; las demás están
  /// en la pestaña Propiedades («Ver todas»).
  static const int maximoCampos = 5;

  /// Qué solicitud activa se destaca: la que espera una decisión del cliente
  /// o la que está en marcha pesa más que una que solo espera ofertas.
  static int _peso(EstadoSolicitud e) => switch (e) {
    EstadoSolicitud.conOfertas => 0,
    EstadoSolicitud.enEjecucion => 1,
    EstadoSolicitud.adjudicada => 2,
    EstadoSolicitud.finalizada => 3,
    EstadoSolicitud.enReclamo => 4,
    _ => 5,
  };

  /// Las propiedades, primero las que tuvieron una solicitud más reciente.
  ///
  /// La API entrega las solicitudes de la más nueva a la más vieja y no
  /// trae una fecha de última actividad: el orden de la lista es el único
  /// dato de actividad que hay (`docs/gestion/brechas-api.md`). Cada
  /// propiedad toma el lugar de su solicitud más nueva; las que nunca
  /// tuvieron una van después, en el orden en que llegaron.
  static List<Lote> ordenarPorActividad(
    List<Lote> lotes,
    List<Solicitud> solicitudes,
  ) {
    final porId = {for (final l in lotes) l.id: l};
    final ordenados = <Lote>[];
    final vistos = <String>{};
    for (final s in solicitudes) {
      final lote = porId[s.lote.id];
      if (lote != null && vistos.add(lote.id)) ordenados.add(lote);
    }
    return [
      ...ordenados,
      for (final l in lotes)
        if (!vistos.contains(l.id)) l,
    ];
  }

  /// La fecha que muestra una solicitud terminada en «Recientes»: cuando
  /// finalizó, si el historial lo dice (el detalle lo trae); si no (la
  /// lista no lo trae), el inicio de su ventana de aplicación.
  static DateTime fechaReciente(Solicitud s) =>
      s.momentoDe(EstadoSolicitud.finalizada) ?? s.ventanaDesde;

  static ResumenInicio resumir({
    required String nombre,
    required List<Solicitud> solicitudes,
    String? empresa,
    String? fotoUrl,
    String? cuentaId,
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
      cuentaId: cuentaId,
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
          .where(
            (s) =>
                s.estado == EstadoSolicitud.finalizada ||
                s.estado == EstadoSolicitud.calificada,
          )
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
      misCampos: lotes == null
          ? const []
          : ordenarPorActividad(lotes, solicitudes).take(maximoCampos).toList(),
      franja: FranjaDelDia.de(ahora ?? DateTime.now()),
    );
  }
}
