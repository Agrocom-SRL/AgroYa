import 'package:decimal/decimal.dart';

/// Lectura de lo que el cliente escribe en el formulario de una propiedad.
/// Solo interpreta el número: los límites (máximos, decimales, cliente
/// suspendido) los valida el servidor y la pantalla muestra su respuesta.
abstract final class ReglasPropiedad {
  static final _numero = RegExp(r'^\d+([.,]\d+)?$');

  /// Un número decimal exacto escrito con punto o coma («85,5»); `null` si
  /// el texto no es un número.
  static Decimal? decimal(String texto) {
    final limpio = texto.trim();
    if (!_numero.hasMatch(limpio)) return null;
    return Decimal.tryParse(limpio.replaceAll(',', '.'));
  }

  /// Hectáreas válidas para enviar: un número mayor que cero.
  static Decimal? hectareas(String texto) {
    final valor = decimal(texto);
    return valor == null || valor <= Decimal.zero ? null : valor;
  }

  /// Distancia opcional: vacía es válida (`null`); escrita, un número.
  static ({bool valida, Decimal? km}) distancia(String texto) {
    if (texto.trim().isEmpty) return (valida: true, km: null);
    final valor = decimal(texto);
    return (valida: valor != null, km: valor);
  }
}
