import 'package:shared_preferences/shared_preferences.dart';

/// Nombre y apellido que la persona escribe en «¿Cómo te llamas?» antes de
/// que el servidor cree la cuenta.
class Prerregistro {
  const Prerregistro({required this.nombre, required this.apellido});

  final String nombre;
  final String apellido;

  @override
  bool operator ==(Object other) =>
      other is Prerregistro &&
      other.nombre == nombre &&
      other.apellido == apellido;

  @override
  int get hashCode => Object.hash(nombre, apellido);
}

/// Guarda solo el nombre y el apellido del registro en las preferencias del
/// teléfono (ADR 0045). Nunca el teléfono, el código, el token ni otro dato.
///
/// Se borra con [borrar] al crear la cuenta, al cerrar sesión y al eliminar
/// la cuenta; el enganche a esos momentos vive en quien los orquesta.
class PrerregistroStore {
  const PrerregistroStore();

  static const claveNombre = 'prerregistro_nombre';
  static const claveApellido = 'prerregistro_apellido';

  /// Recorta y guarda; si ambos quedan vacíos no guarda nada.
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async {
    final n = nombre.trim();
    final a = apellido.trim();
    if (n.isEmpty && a.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(claveNombre, n);
    await prefs.setString(claveApellido, a);
  }

  Future<Prerregistro?> leer() async {
    final prefs = await SharedPreferences.getInstance();
    final n = prefs.getString(claveNombre);
    final a = prefs.getString(claveApellido);
    if (n == null && a == null) return null;
    return Prerregistro(nombre: n ?? '', apellido: a ?? '');
  }

  Future<void> borrar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(claveNombre);
    await prefs.remove(claveApellido);
  }
}
