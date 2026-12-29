/// A quién llamar o escribir: nombre y número, sin más (ADR 0067).
class PersonaContacto {
  const PersonaContacto({required this.nombre, required this.telefono});

  final String nombre;
  final String telefono;

  /// Lee la lista que la otra parte recibe tras adjudicar; ausente o mal
  /// formada es una lista vacía.
  static List<PersonaContacto> lista(Object? crudo) => [
    if (crudo is List)
      for (final c in crudo)
        if (c is Map && c['telefono'] is String)
          PersonaContacto(
            nombre: '${c['nombre'] ?? ''}',
            telefono: c['telefono'] as String,
          ),
  ];

  @override
  bool operator ==(Object other) =>
      other is PersonaContacto &&
      other.nombre == nombre &&
      other.telefono == telefono;

  @override
  int get hashCode => Object.hash(nombre, telefono);
}

/// Un contacto de referencia propio (`/api/cuenta/contactos`).
class ContactoReferencia extends PersonaContacto {
  const ContactoReferencia({
    required this.id,
    required super.nombre,
    required super.telefono,
  });

  final int id;

  @override
  bool operator ==(Object other) =>
      other is ContactoReferencia && other.id == id && super == other;

  @override
  int get hashCode => Object.hash(id, nombre, telefono);
}

/// Los contactos propios y cuántos admite el servidor.
class ContactosDeReferencia {
  const ContactosDeReferencia({required this.contactos, required this.maximo});

  final List<ContactoReferencia> contactos;
  final int maximo;

  bool get lleno => contactos.length >= maximo;
}

/// Lo que la persona escribe al agregar o corregir un contacto.
class DatosContacto {
  const DatosContacto({required this.nombre, required this.telefono});

  final String nombre;
  final String telefono;

  Map<String, dynamic> aApi() => {
    'nombre': nombre.trim(),
    'telefono': telefono.trim(),
  };
}
