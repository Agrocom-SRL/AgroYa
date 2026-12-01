import 'dart:async';

import '../../nucleo/marketplace/dominio/dominio.dart';
import '../../nucleo/paginacion/pagina_de.dart';
import '../solicitudes/domain/resumen_solicitudes.dart';
import '../solicitudes/domain/solicitud.dart';
import 'cliente_http.dart';
import 'mapeo_solicitud.dart';

/// Catálogo de zonas (`GET /api/zonas`, sin autenticación). Se pide una vez y
/// se reutiliza: sirve para ponerle nombre a la zona de cada terreno.
class ZonasRed {
  ZonasRed(this._http);

  final ClienteHttp _http;
  Map<int, ZonaCatalogo>? _cache;

  /// Si el catálogo no responde, devuelve un mapa vacío: el terreno se
  /// muestra «Sin zona asignada» en vez de bloquear la pantalla.
  Future<Map<int, ZonaCatalogo>> cargar() async {
    final previo = _cache;
    if (previo != null) return previo;
    try {
      final r = await _http.obtener('/api/zonas');
      final zonas = <int, ZonaCatalogo>{};
      final datos = r['data'];
      if (datos is List) {
        for (final z in datos) {
          if (z is! Map || z['id'] is! int) continue;
          final lat = double.tryParse('${z['centroide_lat']}');
          final lng = double.tryParse('${z['centroide_lng']}');
          if (lat == null || lng == null) continue;
          zonas[z['id'] as int] = ZonaCatalogo(
            id: z['id'] as int,
            nombre: '${z['nombre']}',
            centro: GeoPunto(lat, lng),
          );
        }
      }
      return _cache = zonas;
    } on FallaMarketplace {
      return const {};
    }
  }
}

/// Solicitudes del cliente leídas de la API, compartidas por los
/// repositorios de solicitudes, inicio, calificación y reclamo.
///
/// Es online-first: cada lectura va a la red y guarda en memoria lo último
/// conocido, que se muestra cuando falla la conexión. Quien escribe algo que
/// cambia una solicitud llama [invalidar] y todas las pantallas se
/// actualizan.
class FuenteSolicitudes {
  FuenteSolicitudes(this._http, this._zonas);

  final ClienteHttp _http;
  final ZonasRed _zonas;

  List<Solicitud>? _cache;
  final _cambios = StreamController<List<Solicitud>>.broadcast();

  /// Estrellas y nombre del piloto de las solicitudes ya conocidas: no
  /// cambian una vez calificadas o adjudicadas.
  final _puntajes = <String, int>{};
  final _nombresProveedor = <String, String>{};
  final _contactosProveedor = <String, ({String? telefono, String? dron})>{};

  /// Solicitudes cuyo piloto ya se leyó completo (con su dron).
  final _proveedorCompleto = <String>{};

  /// Avisa que algo cambió (sin la lista): «Mis solicitudes» vuelve a pedir
  /// su primera página.
  final _alCambiar = StreamController<void>.broadcast();
  Stream<void> get alCambiar => _alCambiar.stream;

  /// Calificada, o cancelada por rescisión (también se califica).
  static bool _puedeTenerCalificacion(Map<String, dynamic> s) =>
      s['estado'] == 'calificada' ||
      (s['estado'] == 'cancelada' && s['rescindida_por'] != null);

  Future<Map<int, ZonaCatalogo>> zonas() => _zonas.cargar();

  /// Todas las solicitudes (excepto borradores) del cliente, de la más
  /// reciente a la más antigua. Recorre las páginas: lo usan el inicio y el
  /// detalle, que necesitan la lista entera; «Mis solicitudes» pide
  /// [pagina] de a una.
  Future<List<Solicitud>> cargar() async {
    final zonas = await _zonas.cargar();
    final crudos = <Map<String, dynamic>>[];
    var pagina = 1;
    var paginas = 1;
    do {
      final r = await _http.obtener(
        '/api/solicitudes',
        query: {'page': pagina},
      );
      crudos.addAll(_crudos(r));
      paginas = (r['paginas'] as int?) ?? 1;
      pagina++;
    } while (pagina <= paginas);
    final solicitudes = await _armarLista(crudos, zonas);
    _cache = solicitudes;
    return solicitudes;
  }

  /// La página [numero] (desde 1) de las solicitudes, con el `resumen` del
  /// servidor sobre todas ellas.
  Future<PaginaSolicitudes> pagina(int numero) async {
    final zonas = await _zonas.cargar();
    final r = await _http.obtener('/api/solicitudes', query: {'page': numero});
    final paginas = (r['paginas'] as int?) ?? 1;
    final solicitudes = await _armarLista(_crudos(r), zonas);
    return PaginaSolicitudes(
      pagina: PaginaDe(
        items: solicitudes,
        siguiente: numero < paginas ? numero + 1 : null,
      ),
      resumen: ResumenSolicitudes.deJson(r['resumen']),
    );
  }

  static List<Map<String, dynamic>> _crudos(Map<String, dynamic> r) {
    final lista = r['solicitudes'];
    return [
      if (lista is List)
        for (final s in lista)
          if (s is Map) Map<String, dynamic>.from(s),
    ];
  }

  /// Arma las solicitudes (sin borradores). Lo que el servidor ya trae en
  /// cada ítem (`oferta_adjudicada`, `puntaje_cliente`, `ofertas_vigentes`)
  /// se usa tal cual; si falta, se pide por solicitud como antes.
  Future<List<Solicitud>> _armarLista(
    List<Map<String, dynamic>> crudos,
    Map<int, ZonaCatalogo> zonas,
  ) async {
    final visibles = [
      for (final s in crudos)
        if (s['estado'] != 'borrador') s,
    ];
    final conteos = <String, int>{};
    final tareas = <Future<void>>[];
    for (final s in visibles) {
      final id = '${s['id']}';
      if (s.containsKey('puntaje_cliente')) {
        final p = s['puntaje_cliente'];
        if (p is num) _puntajes[id] = p.toInt();
      } else if (_puedeTenerCalificacion(s)) {
        tareas.add(_conocerCalificacion(id));
      }
      final adjudicada = s['oferta_adjudicada'];
      if (adjudicada is Map) {
        _anotarProveedor(
          id,
          nombre: adjudicada['proveedor_nombre'],
          telefono: adjudicada['proveedor_telefono'],
        );
      } else if (!s.containsKey('oferta_adjudicada') &&
          s['oferta_adjudicada_id'] != null) {
        tareas.add(_conocerProveedor(id, '${s['oferta_adjudicada_id']}'));
      }
      if (s.containsKey('ofertas_vigentes')) {
        conteos[id] = (s['ofertas_vigentes'] as num?)?.toInt() ?? 0;
      } else if (s['estado'] == 'abierta' || s['estado'] == 'con_ofertas') {
        tareas.add(_contarOfertas(id, conteos));
      }
    }
    await Future.wait(tareas);
    return [for (final s in visibles) _armar(s, zonas, conteos['${s['id']}'])];
  }

  /// Anota nombre y teléfono del piloto adjudicado que trae la lista (sin el
  /// dron: ese se completa al abrir el detalle).
  void _anotarProveedor(String id, {Object? nombre, Object? telefono}) {
    if (nombre is! String || nombre.trim().isEmpty) return;
    _nombresProveedor[id] = nombre.trim();
    final previo = _contactosProveedor[id];
    _contactosProveedor[id] = (
      telefono: telefono is String && telefono.trim().isNotEmpty
          ? telefono.trim()
          : previo?.telefono,
      dron: previo?.dron,
    );
  }

  Solicitud _armar(
    Map<String, dynamic> crudo,
    Map<int, ZonaCatalogo> zonas, [
    int? ofertasVigentes,
  ]) {
    final id = '${crudo['id']}';
    return MapeoSolicitud.solicitud(
      crudo,
      zonas: zonas,
      puntajeDelCliente: _puntajes[id],
      nombreProveedor: _nombresProveedor[id],
      ofertasVigentes: ofertasVigentes,
      telefonoProveedor: _contactosProveedor[id]?.telefono,
      dronProveedor: _contactosProveedor[id]?.dron,
    );
  }

  /// Un fallo del servidor no bloquea la lista; la falta de red sí, para no
  /// mostrar «sin calificar» o «sin piloto» por error.
  Future<void> _tolerar(Future<void> Function() accion) async {
    try {
      await accion();
    } on OperacionRechazada {
      return;
    }
  }

  Future<void> _conocerCalificacion(String id) => _tolerar(() async {
    if (_puntajes.containsKey(id)) return;
    final r = await _http.obtener('/api/solicitudes/$id/calificaciones');
    final sujetos = r['sujetos'];
    if (sujetos is! List) return;
    for (final s in sujetos) {
      if (s is Map && s['tipo'] == 'proveedor') {
        final calificacion = s['calificacion'];
        if (calificacion is Map && calificacion['estrellas'] is int) {
          _puntajes[id] = calificacion['estrellas'] as int;
        }
      }
    }
  });

  Future<void> _conocerProveedor(String id, String ofertaId) =>
      _tolerar(() async {
        if (_proveedorCompleto.contains(id)) return;
        final r = await _http.obtener('/api/ofertas/$ofertaId');
        final oferta = r['oferta'];
        if (oferta is! Map) return;
        final proveedor = oferta['proveedor'];
        if (proveedor is Map && proveedor['nombre'] is String) {
          _nombresProveedor[id] = proveedor['nombre'] as String;
          final dron = proveedor['dron'] is Map
              ? proveedor['dron'] as Map
              : const {};
          final marcaModelo = [
            for (final p in [dron['marca'], dron['modelo']])
              if (p is String && p.trim().isNotEmpty) p.trim(),
          ].join(' ');
          final telefono = proveedor['telefono'];
          _contactosProveedor[id] = (
            telefono: telefono is String && telefono.trim().isNotEmpty
                ? telefono.trim()
                : null,
            dron: marcaModelo.isEmpty ? null : marcaModelo,
          );
          _proveedorCompleto.add(id);
        }
      });

  Future<void> _contarOfertas(String id, Map<String, int> conteos) =>
      _tolerar(() async {
        final r = await _http.obtener('/api/solicitudes/$id/ofertas');
        final ofertas = r['ofertas'];
        if (ofertas is! List) return;
        conteos[id] = ofertas
            .where((o) => o is Map && o['estado'] == 'vigente')
            .length;
      });

  /// Emite la lista y vuelve a emitir cuando algo cambia. Sin red, y con una
  /// lista ya conocida, muestra esa; sin lista, el error llega al `Stream`.
  Stream<List<Solicitud>> observar() async* {
    try {
      yield await cargar();
    } on SinConexion {
      final previo = _cache;
      if (previo == null) rethrow;
      yield previo;
    }
    yield* _cambios.stream;
  }

  /// La solicitud tal como la devuelve el servidor, con su historial.
  Future<Map<String, dynamic>> crudo(String id) async {
    final r = await _http.obtener('/api/solicitudes/$id');
    final s = r['solicitud'];
    if (s is! Map) {
      throw const OperacionRechazada('No encontramos la solicitud.');
    }
    return Map<String, dynamic>.from(s);
  }

  Future<Solicitud> armar(Map<String, dynamic> crudo) async {
    final id = '${crudo['id']}';
    if (_puedeTenerCalificacion(crudo)) await _conocerCalificacion(id);
    if (crudo['oferta_adjudicada_id'] != null) {
      await _conocerProveedor(id, '${crudo['oferta_adjudicada_id']}');
    }
    return _armar(crudo, await _zonas.cargar());
  }

  /// La solicitud [id], o `null` si no existe o no es del cliente (el
  /// servidor responde `404` en los dos casos).
  Future<Solicitud?> detalle(String id) async {
    final r = await _http.obtenerOpcional('/api/solicitudes/$id');
    final s = r?['solicitud'];
    if (s is! Map) return null;
    return armar(Map<String, dynamic>.from(s));
  }

  /// Anota la calificación que el cliente acaba de dar.
  void registrarPuntaje(String id, int puntaje) => _puntajes[id] = puntaje;

  /// Algo cambió (solicitud nueva, oferta aceptada, calificación): vuelve a
  /// leer y avisa a quienes observan. Un fallo se ignora; la próxima lectura
  /// lo vuelve a intentar.
  Future<void> invalidar() async {
    if (!_alCambiar.isClosed) _alCambiar.add(null);
    // Sin quien observe la lista entera no hace falta recorrer sus páginas.
    if (!_cambios.hasListener) return;
    try {
      final lista = await cargar();
      if (!_cambios.isClosed) _cambios.add(lista);
    } on FallaMarketplace {
      return;
    }
  }

  /// Descarta todo lo guardado: se llama al cerrar sesión para que el
  /// próximo usuario no vea datos ajenos.
  void olvidar() {
    _cache = null;
    _puntajes.clear();
    _nombresProveedor.clear();
    _contactosProveedor.clear();
    _proveedorCompleto.clear();
  }
}
