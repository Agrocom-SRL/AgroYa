import '../../api/marketplace_http.dart';
import '../../marketplace/dominio/falla.dart';
import '../domain/catalogo_ubicaciones.dart';

/// Lee el catálogo de ubicaciones (`GET /api/catalogos/ubicaciones`, sin
/// token) una sola vez y lo guarda en memoria.
class UbicacionesRed {
  UbicacionesRed(this._http);

  final MarketplaceHttp _http;
  CatalogoUbicaciones? _cache;
  Future<CatalogoUbicaciones>? _enCurso;

  /// Si el catálogo no responde devuelve [CatalogoUbicaciones.vacio] sin
  /// guardarlo: la pantalla muestra lo que haya y la próxima lectura lo
  /// vuelve a intentar.
  Future<CatalogoUbicaciones> cargar() {
    final previo = _cache;
    if (previo != null) return Future.value(previo);
    return _enCurso ??= _pedir().whenComplete(() => _enCurso = null);
  }

  Future<CatalogoUbicaciones> _pedir() async {
    try {
      final r = await _http.obtener('/api/catalogos/ubicaciones');
      return _cache = CatalogoUbicaciones.deJson(r['data']);
    } on FallaMarketplace {
      return CatalogoUbicaciones.vacio;
    }
  }
}
