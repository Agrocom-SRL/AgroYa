/// Foto del estado de un terreno. [url] es firmada y de corta vida
/// (15 minutos): se pide de nuevo junto con el terreno.
class FotoTerreno {
  const FotoTerreno({
    required this.id,
    required this.url,
    this.descripcion,
    this.urlMiniatura,
    this.urlMedia,
  });

  factory FotoTerreno.desdeJson(Map<String, dynamic> j) => FotoTerreno(
    id: (j['id'] as num).toInt(),
    url: '${j['url']}',
    descripcion: j['descripcion'] as String?,
    urlMiniatura: _texto(j['url_miniatura']),
    urlMedia: _texto(j['url_media']),
  );

  static String? _texto(Object? v) => v is String && v.isNotEmpty ? v : null;

  /// Las fotos de un terreno tal como vienen en `terreno.fotos`; ignora lo
  /// que no sea un objeto.
  static List<FotoTerreno> lista(Object? valor) => [
    if (valor is List)
      for (final f in valor)
        if (f is Map) FotoTerreno.desdeJson(Map<String, dynamic>.from(f)),
  ];

  final int id;
  final String url;
  final String? descripcion;

  /// Derivado chico (firmado como [url]) para listas y cuadrículas; el
  /// servidor lo genera en la cola `medios`, así que puede faltar.
  final String? urlMiniatura;

  /// Derivado medio, para la vista previa; puede faltar.
  final String? urlMedia;

  /// Lo que se pide en una lista: la miniatura y, si aún no existe, el
  /// original.
  String get urlParaLista => urlMiniatura ?? url;
}
