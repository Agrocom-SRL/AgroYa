import 'contacto.dart';

/// Los contactos de referencia de la cuenta, en las dos apps. En línea: nada
/// se guarda en el teléfono. El servidor decide el máximo y los repetidos.
abstract interface class ContactosRepositorio {
  Future<ContactosDeReferencia> listar();

  Future<void> agregar(DatosContacto datos);

  Future<void> actualizar(int id, DatosContacto datos);

  Future<void> eliminar(int id);
}
