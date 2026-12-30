import '../../api/marketplace_http.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';

/// `GET/POST /api/cuenta/contactos` y `PUT/DELETE …/{id}`.
class ContactosRed implements ContactosRepositorio {
  ContactosRed(this._http);

  final MarketplaceHttp _http;

  static const _ruta = '/api/cuenta/contactos';

  @override
  Future<ContactosDeReferencia> listar() async {
    final r = await _http.obtener(_ruta);
    final lista = r['contactos'];
    final contactos = [
      if (lista is List)
        for (final c in lista)
          if (c is Map)
            ContactoReferencia(
              id: (c['id'] as num).toInt(),
              nombre: '${c['nombre']}',
              telefono: '${c['telefono']}',
            ),
    ];
    final maximo = r['maximo'];
    return ContactosDeReferencia(
      contactos: contactos,
      maximo: maximo is num ? maximo.toInt() : contactos.length,
    );
  }

  @override
  Future<void> agregar(DatosContacto datos) async {
    await _http.enviar(_ruta, datos: datos.aApi());
  }

  @override
  Future<void> actualizar(int id, DatosContacto datos) async {
    await _http.guardar('$_ruta/$id', datos: datos.aApi());
  }

  @override
  Future<void> eliminar(int id) => _http.borrar('$_ruta/$id');
}
