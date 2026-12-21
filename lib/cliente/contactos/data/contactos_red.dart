import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/paginacion/cursor_api.dart';
import '../../../nucleo/paginacion/pagina_de.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';

/// `GET/POST /api/clientes/mi/contactos` y `PUT/DELETE …/{id}`.
class ContactosRed implements ContactosRepositorio {
  ContactosRed(this._http);

  final MarketplaceHttp _http;

  static const _ruta = '/api/clientes/mi/contactos';

  /// Lee un `ClienteContacto` del contrato.
  static ContactoCliente contacto(Map<dynamic, dynamic> m) => ContactoCliente(
    id: (m['id'] as num).toInt(),
    nombre: '${m['nombre']}',
    telefono: '${m['telefono']}',
    cargo: m['cargo'] as String?,
    esPrincipal: m['es_principal'] == true,
  );

  ContactoCliente _uno(Map<String, dynamic> r) {
    final c = r['contacto'];
    if (c is! Map) {
      throw const OperacionRechazada('No pudimos leer el contacto.');
    }
    return contacto(c);
  }

  /// Una página de contactos; [desde] es el cursor de la anterior.
  Future<PaginaDe<ContactoCliente>> pagina({Object? desde}) async {
    final r = await _http.obtener(_ruta, query: CursorApi.query(desde));
    final lista = r['contactos'];
    return CursorApi.pagina(r, [
      if (lista is List)
        for (final c in lista)
          if (c is Map) contacto(c),
    ]);
  }

  /// Todos los contactos: son pocos y la pantalla los edita juntos (el
  /// principal va primero), así que se recorren las páginas hasta el final.
  @override
  Future<List<ContactoCliente>> listar() async {
    final todos = <ContactoCliente>[];
    Object? desde;
    // El tope evita un bucle si el servidor repite el cursor.
    for (var i = 0; i < 50; i++) {
      final p = await pagina(desde: desde);
      todos.addAll(p.items);
      if (!p.hayMas || p.siguiente == desde) break;
      desde = p.siguiente;
    }
    return todos;
  }

  @override
  Future<ContactoCliente> agregar(DatosContacto datos) async =>
      _uno(await _http.enviar(_ruta, datos: datos.aApi()));

  @override
  Future<ContactoCliente> actualizar(int id, DatosContacto datos) async =>
      _uno(await _http.guardar('$_ruta/$id', datos: datos.aApi()));

  @override
  Future<void> darDeBaja(int id) => _http.borrar('$_ruta/$id');
}
