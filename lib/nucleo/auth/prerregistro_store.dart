import 'package:shared_preferences/shared_preferences.dart';

/// Lo que la persona escribió en «Crear cuenta» antes de que el servidor
/// cree la cuenta: nombre, apellido y, si ya lo escribió, el celular.
class Prerregistro {
  const Prerregistro({
    required this.nombre,
    required this.apellido,
    this.telefono = '',
  });

  final String nombre;
  final String apellido;

  /// Celular ya normalizado; vacío si aún no lo escribió.
  final String telefono;

  /// Hay un registro a medias que se puede retomar.
  bool get hayNombre => nombre.isNotEmpty;

  /// «Nombre Apellido» para el aviso de retomar.
  String get nombreCompleto =>
      [nombre, apellido].where((p) => p.isNotEmpty).join(' ');

  @override
  bool operator ==(Object other) =>
      other is Prerregistro &&
      other.nombre == nombre &&
      other.apellido == apellido &&
      other.telefono == telefono;

  @override
  int get hashCode => Object.hash(nombre, apellido, telefono);
}

/// Guarda en las preferencias del teléfono el nombre, el apellido y el
/// celular del registro a medias (ADR 0045, nota 2026-12-15), para retomarlo
/// al volver a abrir la app. Nunca el código, el token ni otro dato.
///
/// Se borra con [borrar] al crear la cuenta, al ingresar a una cuenta, con
/// «No soy yo», al cerrar sesión y al eliminar la cuenta; el enganche a esos
/// momentos vive en quien los orquesta.
class PrerregistroStore {
  const PrerregistroStore();

  static const claveNombre = 'prerregistro_nombre';
  static const claveApellido = 'prerregistro_apellido';
  static const claveTelefono = 'prerregistro_telefono';

  /// Recorta y guarda; si ambos quedan vacíos no guarda nada. Conserva el
  /// celular ya guardado.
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

  /// Guarda el celular solo si ya hay un nombre guardado: sin nombre no hay
  /// registro que retomar.
  Future<void> guardarTelefono(String telefono) async {
    final t = telefono.trim();
    if (t.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(claveNombre) == null) return;
    await prefs.setString(claveTelefono, t);
  }

  Future<Prerregistro?> leer() async {
    final prefs = await SharedPreferences.getInstance();
    final n = prefs.getString(claveNombre);
    final a = prefs.getString(claveApellido);
    if (n == null && a == null) return null;
    return Prerregistro(
      nombre: n ?? '',
      apellido: a ?? '',
      telefono: prefs.getString(claveTelefono) ?? '',
    );
  }

  Future<void> borrar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(claveNombre);
    await prefs.remove(claveApellido);
    await prefs.remove(claveTelefono);
  }
}
