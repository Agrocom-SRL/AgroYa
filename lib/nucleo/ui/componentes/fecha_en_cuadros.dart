import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Lo elegido en los tres cuadros «Año | Mes | Día» de
/// `SelectorFechaTresCuadrosCampo`: una fecha completa o una a medias (solo
/// el año, o el año y el mes) mientras la persona la va armando.
///
/// Es un valor sin reglas de negocio: solo sabe mantenerse dentro de un
/// rango de días elegibles. Lo guarda quien usa el selector (el cubit de la
/// feature), no el widget.
///
/// Coherencia al cambiar el año o el mes de una fecha completa: se conserva
/// el día si existe en el mes nuevo (si no, el último del mes: 31 → 28 en
/// febrero) y, si la fecha resultante cae fuera del rango, se acerca al
/// primer o al último día elegible. Así la fecha nunca queda inválida ni
/// vacía por un cambio de año o de mes, y los tres cuadros muestran siempre
/// lo que se va a enviar. A medias, un mes que deja de tener días elegibles
/// en el año nuevo se acerca al mes elegible más próximo.
@immutable
class FechaEnCuadros {
  const FechaEnCuadros({this.anio, this.mes, this.dia})
    : assert(
        dia == null || (anio != null && mes != null),
        'Un día elegido necesita su año y su mes.',
      ),
      assert(mes == null || anio != null, 'Un mes necesita su año.');

  /// Los tres cuadros de [fecha] (la hora no cuenta).
  FechaEnCuadros.de(DateTime fecha)
    : anio = fecha.year,
      mes = fecha.month,
      dia = fecha.day;

  /// Nada elegido.
  static const vacia = FechaEnCuadros();

  final int? anio;
  final int? mes;
  final int? dia;

  /// La fecha completa, o `null` mientras falte algún cuadro.
  DateTime? get fecha => anio != null && mes != null && dia != null
      ? DateTime(anio!, mes!, dia!)
      : null;

  bool get estaVacia => anio == null && mes == null && dia == null;

  /// El año que muestran las hojas de mes y de día: el elegido o, sin él, el
  /// del primer día elegible.
  int anioVista(DateTime primerDia, DateTime ultimoDia) {
    final a = anio;
    if (a == null) return primerDia.year;
    return a.clamp(primerDia.year, ultimoDia.year);
  }

  /// El mes que muestra la hoja de días: el elegido o, sin él, el primero
  /// con días elegibles del [anioVista].
  int mesVista(DateTime primerDia, DateTime ultimoDia) {
    final a = anioVista(primerDia, ultimoDia);
    return _mesCercano(a, mes ?? 1, primerDia, ultimoDia);
  }

  /// Cambia el año (ver la coherencia en la documentación de la clase).
  FechaEnCuadros conAnio(int nuevo, DateTime primerDia, DateTime ultimoDia) {
    final a = nuevo.clamp(primerDia.year, ultimoDia.year);
    final m = mes;
    final d = dia;
    if (m != null && d != null) {
      return FechaEnCuadros.de(_cercana(a, m, d, primerDia, ultimoDia));
    }
    return FechaEnCuadros(
      anio: a,
      mes: m == null ? null : _mesCercano(a, m, primerDia, ultimoDia),
    );
  }

  /// Cambia el mes dentro del [anioVista].
  FechaEnCuadros conMes(int nuevo, DateTime primerDia, DateTime ultimoDia) {
    final a = anioVista(primerDia, ultimoDia);
    final d = dia;
    if (d != null) {
      return FechaEnCuadros.de(_cercana(a, nuevo, d, primerDia, ultimoDia));
    }
    return FechaEnCuadros(
      anio: a,
      mes: _mesCercano(a, nuevo, primerDia, ultimoDia),
    );
  }

  /// La misma elección llevada al rango (cuando el rango cambia).
  FechaEnCuadros ajustadaA(DateTime primerDia, DateTime ultimoDia) {
    final a = anio;
    if (a == null) return this;
    final m = mes;
    final d = dia;
    if (m != null && d != null) {
      return FechaEnCuadros.de(_cercana(a, m, d, primerDia, ultimoDia));
    }
    // Un año fuera del rango se acerca a su borde, con el mes de ese borde.
    if (a < primerDia.year) {
      return FechaEnCuadros(
        anio: primerDia.year,
        mes: m == null ? null : primerDia.month,
      );
    }
    if (a > ultimoDia.year) {
      return FechaEnCuadros(
        anio: ultimoDia.year,
        mes: m == null ? null : ultimoDia.month,
      );
    }
    return FechaEnCuadros(
      anio: a,
      mes: m == null ? null : _mesCercano(a, m, primerDia, ultimoDia),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FechaEnCuadros &&
      other.anio == anio &&
      other.mes == mes &&
      other.dia == dia;

  @override
  int get hashCode => Object.hash(anio, mes, dia);

  @override
  String toString() => 'FechaEnCuadros($anio-$mes-$dia)';
}

/// Días del mes [mes] de [anio].
int diasDelMes(int anio, int mes) => DateTime(anio, mes + 1, 0).day;

DateTime _sinHora(DateTime f) => DateTime(f.year, f.month, f.day);

/// El día [dia] de [mes]/[anio] (o el último del mes si no existe), llevado
/// al rango.
DateTime _cercana(
  int anio,
  int mes,
  int dia,
  DateTime primerDia,
  DateTime ultimoDia,
) {
  final f = DateTime(anio, mes, math.min(dia, diasDelMes(anio, mes)));
  final primero = _sinHora(primerDia);
  final ultimo = _sinHora(ultimoDia);
  if (f.isBefore(primero)) return primero;
  if (f.isAfter(ultimo)) return ultimo;
  return f;
}

/// [mes] si tiene días elegibles en [anio]; si no, el mes elegible más
/// cercano de ese año.
int _mesCercano(int anio, int mes, DateTime primerDia, DateTime ultimoDia) {
  if (anio == primerDia.year && mes < primerDia.month) return primerDia.month;
  if (anio == ultimoDia.year && mes > ultimoDia.month) return ultimoDia.month;
  return mes;
}
