import '../../paginacion/cursor_api.dart';
import '../../paginacion/pagina_demo.dart';
import '../domain/aviso.dart';
import '../domain/canal_aviso.dart';

/// Los avisos propios contra la API (`GET /api/notificaciones` y
/// `POST /api/notificaciones/{id}/leida` y `POST /api/notificaciones/leidas`). Recibe las dos llamadas como
/// funciones para servir a los dos flavors, cada uno con su puerta HTTP.
class BandejaRed implements BandejaRepositorio {
  BandejaRed({
    required Future<Map<String, dynamic>> Function(
      String ruta,
      Map<String, dynamic> query,
    )
    obtener,
    required Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
    enviar,
  }) : _obtener = obtener,
       _enviar = enviar;

  final Future<Map<String, dynamic>> Function(
    String ruta,
    Map<String, dynamic> query,
  )
  _obtener;
  final Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
  _enviar;

  @override
  Future<Bandeja> leer({Object? desde}) async => Bandeja.deJson(
    await _obtener('/api/notificaciones', CursorApi.query(desde)),
  );

  @override
  Future<void> marcarLeida(int id) async {
    await _enviar('/api/notificaciones/$id/leida');
  }

  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async {
    final r = await _enviar(
      '/api/notificaciones/leidas',
      datos: canal == null ? null : {'canal': canal.codigo},
    );
    return MarcadoDeAvisos(
      marcadas: (r['marcadas'] as num?)?.toInt() ?? 0,
      sinLeer: (r['sin_leer'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Bandeja en memoria para el modo demo y las pruebas.
class BandejaDemo implements BandejaRepositorio {
  BandejaDemo(List<Aviso> avisos) : _avisos = [...avisos];

  final List<Aviso> _avisos;

  @override
  Future<Bandeja> leer({Object? desde}) async {
    final pagina = int.tryParse('${desde ?? 1}') ?? 1;
    return Bandeja(
      avisos: PaginaDemo.de(_avisos, pagina),
      noLeidas: _avisos.where((a) => !a.leida).length,
      siguiente: pagina < PaginaDemo.paginas(_avisos.length)
          ? '${pagina + 1}'
          : null,
    );
  }

  @override
  Future<void> marcarLeida(int id) async {
    final i = _avisos.indexWhere((a) => a.id == id);
    if (i >= 0) _avisos[i] = _avisos[i].comoLeida();
  }

  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async {
    var marcadas = 0;
    for (var i = 0; i < _avisos.length; i++) {
      final a = _avisos[i];
      if (!a.leida && (canal == null || a.canal == canal)) {
        _avisos[i] = a.comoLeida();
        marcadas++;
      }
    }
    return MarcadoDeAvisos(
      marcadas: marcadas,
      sinLeer: _avisos.where((a) => !a.leida).length,
    );
  }
}
