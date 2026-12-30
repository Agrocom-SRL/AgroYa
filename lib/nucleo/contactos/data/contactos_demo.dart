import '../../marketplace/dominio/dominio.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';

/// Contactos en memoria para la demo y las pruebas. Imita al servidor: hasta
/// cinco y sin números repetidos.
class ContactosDemo implements ContactosRepositorio {
  ContactosDemo({
    List<ContactoReferencia>? iniciales,
    Duration latencia = Duration.zero,
    this.maximo = 5,
  }) : _lista = [...(iniciales ?? _ejemplo)],
       _latencia = latencia;

  static const _ejemplo = [
    ContactoReferencia(
      id: 1,
      nombre: 'Mario Suárez Rojas',
      telefono: '+59171234567',
    ),
    ContactoReferencia(
      id: 2,
      nombre: 'Rosario Antelo Vaca',
      telefono: '+59176543210',
    ),
  ];

  final List<ContactoReferencia> _lista;
  final Duration _latencia;
  final int maximo;
  int _siguiente = 100;

  Future<void> _espera() async {
    if (_latencia > Duration.zero) await Future<void>.delayed(_latencia);
  }

  void _sinRepetir(String telefono, [int? id]) {
    if (_lista.any((c) => c.id != id && c.telefono == telefono)) {
      throw const OperacionRechazada(
        'Ya registraste ese número.',
        motivo: 'contacto_repetido',
      );
    }
  }

  @override
  Future<ContactosDeReferencia> listar() async {
    await _espera();
    return ContactosDeReferencia(contactos: [..._lista], maximo: maximo);
  }

  @override
  Future<void> agregar(DatosContacto datos) async {
    await _espera();
    if (_lista.length >= maximo) {
      throw const OperacionRechazada(
        'Ya tienes el máximo de contactos.',
        motivo: 'limite_de_contactos',
      );
    }
    _sinRepetir(datos.telefono.trim());
    _lista.add(
      ContactoReferencia(
        id: _siguiente++,
        nombre: datos.nombre.trim(),
        telefono: datos.telefono.trim(),
      ),
    );
  }

  @override
  Future<void> actualizar(int id, DatosContacto datos) async {
    await _espera();
    final i = _lista.indexWhere((c) => c.id == id);
    if (i < 0) throw const OperacionRechazada('No existe ese contacto.');
    _sinRepetir(datos.telefono.trim(), id);
    _lista[i] = ContactoReferencia(
      id: id,
      nombre: datos.nombre.trim(),
      telefono: datos.telefono.trim(),
    );
  }

  @override
  Future<void> eliminar(int id) async {
    await _espera();
    _lista.removeWhere((c) => c.id == id);
  }
}
