import 'dart:typed_data';

import '../../api/marketplace_http.dart';
import '../domain/avances.dart';

/// Las fotos del avance contra la API.
class AvancesRed implements AvancesRepositorio {
  AvancesRed(this._http);

  final MarketplaceHttp _http;

  static String _ruta(int solicitudId) =>
      '/api/solicitudes/$solicitudId/avances';

  @override
  Future<AvancesDelTrabajo> listar(int solicitudId) async {
    final r = await _http.obtener(_ruta(solicitudId));
    final lista = r['avances'];
    const reserva = AvancesDelTrabajo();
    return AvancesDelTrabajo(
      fotos: [
        if (lista is List)
          for (final a in lista) ?avance(a),
      ],
      puedeSubir: r['puede_subir'] == true,
      maximo: r['maximo'] is num
          ? (r['maximo'] as num).toInt()
          : reserva.maximo,
    );
  }

  @override
  Future<Avance> subir(
    int solicitudId, {
    required String uuid,
    required Uint8List bytes,
    String? comentario,
    void Function(double avance)? alAvanzar,
  }) async {
    final texto = comentario?.trim() ?? '';
    final r = await _http.subir(
      _ruta(solicitudId),
      campos: {
        'uuid_cliente': uuid,
        'comentario': texto.isEmpty ? null : texto,
      },
      campoArchivo: 'archivo',
      bytes: bytes,
      alAvanzar: alAvanzar,
    );
    // Con un 2xx la foto ya está guardada; la pantalla vuelve a leer la lista.
    return avance(r['avance']) ??
        Avance(id: 0, url: '', creadoEn: DateTime.now());
  }

  @override
  Future<void> quitar(int solicitudId, int avanceId) =>
      _http.borrar('${_ruta(solicitudId)}/$avanceId');

  /// Una foto (`AvanceDelTrabajo`); `null` si no se puede leer.
  static Avance? avance(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    final url = _texto(j['url']);
    final creado = DateTime.tryParse('${j['creado_en']}');
    if (id is! num || url == null || creado == null) return null;
    return Avance(
      id: id.toInt(),
      url: url,
      urlMiniatura: _texto(j['url_miniatura']),
      comentario: _texto(j['comentario']),
      puedeQuitar: j['puede_quitar'] == true,
      creadoEn: creado.toLocal(),
    );
  }

  static String? _texto(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;
}
