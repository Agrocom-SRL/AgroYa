import 'package:decimal/decimal.dart';

import '../../../nucleo/paginacion/pagina_de.dart';
import 'solicitud.dart';

/// Lo que el servidor calcula sobre todas las solicitudes del cliente
/// (`resumen` de `GET /api/solicitudes`): la cabecera de «Mis solicitudes»
/// no lo recalcula sobre las páginas ya cargadas.
class ResumenSolicitudes {
  const ResumenSolicitudes({
    required this.hectareasFumigadas,
    required this.hectareasPorMes,
    required this.todas,
    required this.activas,
    required this.terminadas,
  });

  final Decimal hectareasFumigadas;

  /// Hectáreas por mes (clave `YYYY-MM`); los meses sin servicios no vienen.
  final Map<String, Decimal> hectareasPorMes;

  final int todas;
  final int activas;
  final int terminadas;

  /// Las hectáreas del [mes] (cero si no hubo servicios).
  Decimal hectareasDe(DateTime mes) =>
      hectareasPorMes['${mes.year}-${mes.month.toString().padLeft(2, '0')}'] ??
      Decimal.zero;

  /// Lee el `resumen` del contrato; `null` si falta o viene incompleto (una
  /// API que aún no lo entrega): quien lo usa cae a calcularlo.
  static ResumenSolicitudes? deJson(Object? json) {
    if (json is! Map) return null;
    final conteos = json['conteos'];
    final porMes = json['hectareas_por_mes'];
    final total = Decimal.tryParse('${json['hectareas_fumigadas']}');
    if (conteos is! Map || porMes is! List || total == null) return null;
    final meses = <String, Decimal>{};
    for (final m in porMes) {
      if (m is! Map) continue;
      final ha = Decimal.tryParse('${m['hectareas']}');
      if (m['mes'] is String && ha != null) meses[m['mes'] as String] = ha;
    }
    return ResumenSolicitudes(
      hectareasFumigadas: total,
      hectareasPorMes: meses,
      todas: (conteos['todas'] as num?)?.toInt() ?? 0,
      activas: (conteos['activas'] as num?)?.toInt() ?? 0,
      terminadas: (conteos['terminadas'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Una página de «Mis solicitudes» con el resumen que la acompaña, si el
/// servidor lo entregó.
class PaginaSolicitudes {
  const PaginaSolicitudes({required this.pagina, this.resumen});

  final PaginaDe<Solicitud> pagina;
  final ResumenSolicitudes? resumen;
}
