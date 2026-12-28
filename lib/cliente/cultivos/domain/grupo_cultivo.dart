import 'package:decimal/decimal.dart';

import '../../solicitudes/domain/solicitud.dart';

/// Un cultivo con las solicitudes en que el cliente lo pidió y las hectáreas
/// que suman.
class GrupoCultivo {
  const GrupoCultivo(this.nombre, this.solicitudes, this.hectareas);

  final String nombre;

  /// De la más reciente a la más antigua, como las entrega el servidor.
  final List<Solicitud> solicitudes;
  final Decimal hectareas;

  int get cantidad => solicitudes.length;

  /// Los nombres de las propiedades donde se pidió, sin repetir.
  List<String> get propiedades =>
      {for (final s in solicitudes) s.lote.id: s.lote.nombre}.values.toList();

  /// La clave con la que se reconoce el cultivo: sin mayúsculas ni espacios
  /// de más, así «Soya» y «soya » son el mismo.
  String get clave => claveDeCultivo(nombre);
}

/// Clave de comparación de un cultivo.
String claveDeCultivo(String nombre) => nombre.trim().toLowerCase();

/// Agrupa las solicitudes por cultivo. No cuentan los borradores ni las
/// canceladas (volver a publicar una cancelada crea otra y la contaría dos
/// veces), ni las que no traen cultivo. Orden: más hectáreas primero.
List<GrupoCultivo> agruparCultivos(List<Solicitud> solicitudes) {
  final porClave = <String, List<Solicitud>>{};
  for (final s in solicitudes) {
    if (s.estado == EstadoSolicitud.borrador ||
        s.estado == EstadoSolicitud.cancelada) {
      continue;
    }
    final clave = claveDeCultivo(s.cultivo);
    if (clave.isNotEmpty) (porClave[clave] ??= []).add(s);
  }
  return [
    for (final lista in porClave.values)
      GrupoCultivo(
        lista.first.cultivo.trim(),
        lista,
        lista.fold(Decimal.zero, (suma, s) => suma + s.hectareas),
      ),
  ]..sort((a, b) => b.hectareas.compareTo(a.hectareas));
}
