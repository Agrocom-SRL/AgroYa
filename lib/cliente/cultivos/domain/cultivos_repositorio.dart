import '../../propiedades/domain/propiedad.dart';
import 'cultivo_sugerido.dart';

/// Largo máximo del cultivo de una propiedad (`cultivo`, 80 en la API).
const int cultivoLargoMaximo = 80;

/// Los cultivos del cliente. En la API el cultivo es un texto libre de cada
/// propiedad (uno por propiedad): gestionarlos es cambiar ese texto con
/// `PUT /api/terrenos/{id}`. Online-first, sin copia local.
///
/// Lanzan `SinConexion` sin red y `OperacionRechazada` ante cualquier rechazo
/// del servidor.
abstract interface class CultivosRepositorio {
  /// Todas las propiedades del cliente (recorre las páginas).
  Future<List<Propiedad>> propiedades();

  /// Cultivos sugeridos (catálogo del panel) para autocompletar. Nunca falla:
  /// si el catálogo no existe o no responde, devuelve una lista vacía y el
  /// cliente escribe el cultivo a mano.
  Future<List<CultivoSugerido>> sugerencias();

  /// Cambia el cultivo de [propiedad] a [cultivo], o lo quita con `null`, y
  /// devuelve la propiedad ya actualizada.
  Future<Propiedad> asignar(Propiedad propiedad, String? cultivo);
}

/// Un [cultivo] escrito por la persona, listo para enviar: sin espacios de
/// más y `null` si quedó vacío.
String? cultivoLimpio(String? cultivo) {
  final t = cultivo?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return t == null || t.isEmpty ? null : t;
}
