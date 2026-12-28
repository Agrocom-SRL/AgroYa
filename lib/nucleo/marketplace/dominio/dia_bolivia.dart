/// El día calendario de Bolivia (America/La_Paz), que es el que usa el
/// servidor para decidir qué fecha ya pasó. Bolivia está siempre en UTC-4,
/// sin horario de verano, así que no hace falta una base de zonas horarias.
abstract final class DiaBolivia {
  static const _desfase = Duration(hours: 4);

  /// El día en Bolivia en el [instante] dado, sin hora, sea cual sea la zona
  /// del teléfono.
  static DateTime de(DateTime instante) {
    final local = instante.toUtc().subtract(_desfase);
    return DateTime(local.year, local.month, local.day);
  }
}
