import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/paginacion/pagina_de.dart';
import '../../../nucleo/paginacion/pagina_demo.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';

/// Propiedades en memoria (`MODO_DEMO` y pruebas). Lee los lotes de [_lotes]
/// (los de la demo) y les agrega lo que `Terreno` trae en la API: la
/// limpieza del terreno, la distancia y cómo se llega. Lo que se guarda vive
/// mientras la app está abierta; con [almacen] entra además a los lotes de la
/// demo, así la propiedad nueva aparece al publicar una solicitud. Como
/// `POST /api/terrenos`, guardar dos veces con la misma clave de
/// idempotencia devuelve la misma propiedad.
class PropiedadesDemo implements PropiedadesRepositorio {
  PropiedadesDemo(
    this._lotes, {
    this.almacen,
    this.latencia = const Duration(milliseconds: 500),
  });

  final SolicitudRepositorio _lotes;

  /// Estado compartido de la demo: su `sinRed` simula la falta de red.
  final AlmacenDemoCliente? almacen;
  final Duration latencia;

  /// Estado del terreno de los lotes de `DatosDemo`.
  static const _terrenosDemo = {
    'lote-trigo': TipoTerreno.muchosObstaculos,
    'lote-soya-norte': TipoTerreno.algunosObstaculos,
  };

  final _nuevas = <Lote>[];

  /// Los lotes corregidos con «Editar», que mandan sobre los de origen.
  final _editados = <String, Lote>{};
  final _declarado = <String, PropiedadNueva>{};
  final _porClave = <String, String>{};
  var _siguiente = 1;

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    almacen?.exigirRed();
  }

  /// Todos los lotes del cliente, ordenados, sin paginar.
  Future<List<Lote>> _todosLosLotes() async {
    final lotes = [
      for (final l in await _lotes.lotesDelCliente()) _editados[l.id] ?? l,
    ];
    for (final l in _nuevas) {
      if (!lotes.any((o) => o.id == l.id)) lotes.add(l);
    }
    lotes.sort((a, b) => a.nombre.compareTo(b.nombre));
    return lotes;
  }

  @override
  Future<PaginaDe<Propiedad>> propiedades({Object? desde}) async {
    await _esperar();
    final lotes = await _todosLosLotes();
    final pagina = (desde as int?) ?? 1;
    return PaginaDe(
      items: [for (final l in PaginaDemo.de(lotes, pagina)) _propiedad(l)],
      siguiente: pagina < PaginaDemo.paginas(lotes.length) ? pagina + 1 : null,
    );
  }

  @override
  Future<Propiedad> propiedad(String id) async {
    await _esperar();
    for (final l in await _todosLosLotes()) {
      if (l.id == id) return _propiedad(l);
    }
    throw const OperacionRechazada('No encontramos esa propiedad.');
  }

  @override
  Future<CatalogoUbicaciones> catalogoUbicaciones() async {
    await _esperar();
    return CatalogoUbicaciones.demo;
  }

  @override
  Future<Propiedad> actualizar(String id, PropiedadNueva datos) async {
    final actual = await propiedad(id);
    final lote = Lote(
      id: id,
      nombre: datos.lote.nombre,
      ubicacion: datos.lote.ubicacion,
      cultivo: datos.lote.cultivo,
      hectareas: datos.lote.hectareas,
      poligono: [datos.lote.centro],
      fotos: actual.lote.fotos,
      lugar: datos.lote.lugar,
    );
    _editados[id] = lote;
    _declarado[id] = datos;
    final enLaDemo = almacen?.datos.lotes;
    final i = enLaDemo?.indexWhere((l) => l.id == id) ?? -1;
    if (i >= 0) enLaDemo![i] = lote;
    return _propiedad(lote);
  }

  Propiedad _propiedad(Lote lote) {
    lote = _editados[lote.id] ?? lote;
    final declarado = _declarado[lote.id];
    return Propiedad(
      lote: lote,
      terreno:
          declarado?.tipoTerreno ??
          _terrenosDemo[lote.id] ??
          TipoTerreno.limpio,
      distanciaKm: declarado?.distanciaKm,
      accesos: declarado?.accesos,
    );
  }

  @override
  Future<Propiedad> guardar(PropiedadNueva nueva) async {
    await _esperar();
    final clave = nueva.claveIdempotencia;
    final previa = clave == null ? null : _porClave[clave];
    if (previa != null) {
      final todas = [..._nuevas, ...?almacen?.datos.lotes];
      return _propiedad(todas.firstWhere((l) => l.id == previa));
    }
    final lote = Lote(
      id: 'propiedad-demo-${_siguiente++}',
      nombre: nueva.lote.nombre,
      ubicacion: nueva.lote.ubicacion,
      cultivo: nueva.lote.cultivo,
      hectareas: nueva.lote.hectareas,
      poligono: [nueva.lote.centro],
      lugar: nueva.lote.lugar,
    );
    _declarado[lote.id] = nueva;
    if (clave != null) _porClave[clave] = lote.id;
    final enLaDemo = almacen?.datos.lotes;
    if (enLaDemo != null) {
      enLaDemo.add(lote);
    } else {
      _nuevas.add(lote);
    }
    return _propiedad(lote);
  }
}
