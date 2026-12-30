import 'package:decimal/decimal.dart';

import '../../paginacion/cursor_api.dart';
import 'aviso_de_cuenta.dart';
import 'canal_aviso.dart';
import 'categoria_aviso.dart';
import 'destino_aviso.dart';

/// Tipo del aviso que recibe el cliente cuando el operador rescinde el
/// trabajo al eliminar su cuenta y su solicitud se vuelve a publicar sola.
const tipoSolicitudRepublicada = 'solicitud_republicada';

/// Tipo del aviso que recibe el cliente cuando un operador con el que negocia
/// deja de estar disponible. La app pone su propio texto, sin motivos.
const tipoOperadorNoDisponible = 'operador_no_disponible';

/// Datos estructurados de un aviso (`datos` en `GET /api/notificaciones`).
/// Todas las claves son opcionales; los avisos viejos no los traen.
class DatosAviso {
  const DatosAviso({
    this.precioPorHectarea,
    this.hectareas,
    this.proveedor,
    this.cultivo,
    this.solicitudRepublicadaEn,
  });

  final Decimal? precioPorHectarea;
  final Decimal? hectareas;
  final String? proveedor;
  final String? cultivo;

  /// En `solicitud_republicada`, el id de la solicitud nueva (la copia ya
  /// publicada); `recurso_id` sigue siendo la rescindida.
  final int? solicitudRepublicadaEn;

  bool get vacio =>
      precioPorHectarea == null &&
      hectareas == null &&
      proveedor == null &&
      cultivo == null &&
      solicitudRepublicadaEn == null;

  /// Lee `datos` con tolerancia: `null`, claves ausentes o valores mal
  /// formados dan campos nulos, nunca una excepción.
  static DatosAviso? deJson(Object? json) {
    if (json is! Map) return null;
    final datos = DatosAviso(
      precioPorHectarea: _decimal(json['precio_por_hectarea']),
      hectareas: _decimal(json['hectareas']),
      proveedor: _texto(json['proveedor']),
      cultivo: _texto(json['cultivo']),
      solicitudRepublicadaEn: idDeSolicitud(json['solicitud_republicada_en']),
    );
    return datos.vacio ? null : datos;
  }

  /// Un id positivo, venga como número o como texto (el push manda todo como
  /// texto); `null` si no lo es.
  static int? idDeSolicitud(Object? v) {
    final id = v is num ? v.toInt() : int.tryParse('${v ?? ''}'.trim());
    return id != null && id > 0 ? id : null;
  }

  static Decimal? _decimal(Object? v) {
    if (v is! String) return null;
    return Decimal.tryParse(v.trim());
  }

  static String? _texto(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }
}

/// Un aviso de la cuenta, tal como lo entrega `GET /api/notificaciones`. El
/// texto llega ya armado en español.
class Aviso {
  const Aviso({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.recursoTipo,
    required this.recursoId,
    required this.leida,
    required this.creadaEn,
    this.estado,
    this.datos,
  });

  final int id;
  final String tipo;
  final String titulo;

  /// Qué recurso abre el aviso (`solicitud`, `oferta`, `proveedor`...).
  final String recursoTipo;
  final int recursoId;
  final bool leida;
  final DateTime creadaEn;

  /// Estado nuevo de la solicitud, si el servidor lo manda en el aviso.
  final String? estado;

  /// Cifras y nombres estructurados; `null` en avisos viejos.
  final DatosAviso? datos;

  CanalAviso get canal => CanalAviso.deTipo(tipo);

  /// Categoría de aviso (canal de Android y sonido) de este aviso.
  CategoriaAviso get categoria => CategoriaAviso.deTipo(tipo);

  /// Pudo cambiar la cuenta: hay que releer `mis-datos`.
  bool get cambiaLaCuenta =>
      avisoCambiaLaCuenta(recursoTipo: recursoTipo, categoria: categoria);

  /// La contraparte rescindió el trabajo al eliminar su cuenta y el servidor
  /// volvió a publicar la solicitud como una copia nueva.
  bool get esRepublicada => tipo == tipoSolicitudRepublicada;

  bool get esOperadorNoDisponible => tipo == tipoOperadorNoDisponible;

  /// A dónde lleva el aviso. En `solicitud_republicada` es la solicitud
  /// nueva (sin el estado, que era el de la rescindida); si el servidor no
  /// mandó su id, la rescindida, que remite a la copia.
  DestinoAviso get destino {
    final nueva = datos?.solicitudRepublicadaEn;
    if (esRepublicada && nueva != null) {
      return DestinoAviso('solicitud', nueva, tipoDeAviso: tipo);
    }
    return DestinoAviso(
      recursoTipo,
      recursoId,
      tipoDeAviso: tipo,
      estado: estado,
    );
  }

  Aviso comoLeida() => Aviso(
    id: id,
    tipo: tipo,
    titulo: titulo,
    recursoTipo: recursoTipo,
    recursoId: recursoId,
    leida: true,
    creadaEn: creadaEn,
    estado: estado,
    datos: datos,
  );

  /// Lee un aviso del JSON del servidor; `null` si le falta lo esencial.
  static Aviso? deJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final creada = DateTime.tryParse('${json['creada_en']}');
    if (id is! int || creada == null) return null;
    return Aviso(
      id: id,
      tipo: '${json['tipo']}',
      titulo: '${json['titulo'] ?? ''}',
      recursoTipo: '${json['recurso_tipo'] ?? ''}',
      recursoId: (json['recurso_id'] as num?)?.toInt() ?? 0,
      leida: json['leida'] == true,
      creadaEn: creada,
      estado: json['estado'] is String ? json['estado'] as String : null,
      datos: DatosAviso.deJson(json['datos']),
    );
  }
}

/// Lo que devuelve la bandeja: los avisos más recientes (los no leídos
/// primero) y cuántos hay pendientes en total, aunque no entren en la lista.
class Bandeja {
  const Bandeja({this.avisos = const [], this.noLeidas = 0, this.siguiente});

  final List<Aviso> avisos;
  final int noLeidas;

  /// Cursor de la página que sigue (`siguiente_cursor`); `null` si ya no
  /// hay más.
  final String? siguiente;

  bool get hayMas => siguiente != null;

  /// Suma la página [otra] a los avisos ya cargados (sin repetir ninguno);
  /// el total de no leídos y el cursor son los de [otra].
  Bandeja seguidaPor(Bandeja otra) {
    final conocidos = {for (final a in avisos) a.id};
    return Bandeja(
      avisos: [
        ...avisos,
        for (final a in otra.avisos)
          if (!conocidos.contains(a.id)) a,
      ],
      noLeidas: otra.noLeidas,
      siguiente: otra.siguiente,
    );
  }

  List<Aviso> delCanal(CanalAviso? canal) => canal == null
      ? avisos
      : [
          for (final a in avisos)
            if (a.canal == canal) a,
        ];

  int noLeidasDelCanal(CanalAviso canal) =>
      avisos.where((a) => !a.leida && a.canal == canal).length;

  Bandeja conLeida(int id) {
    final marcado = [
      for (final a in avisos) a.id == id && !a.leida ? a.comoLeida() : a,
    ];
    final cambio = avisos.any((a) => a.id == id && !a.leida);
    return Bandeja(
      avisos: marcado,
      noLeidas: cambio && noLeidas > 0 ? noLeidas - 1 : noLeidas,
      siguiente: siguiente,
    );
  }

  /// Marca como leídos los avisos cargados (solo los de [canal], si se da) y
  /// toma [sinLeer] como el contador, que es el que dice el servidor.
  Bandeja conTodasLeidas({CanalAviso? canal, required int sinLeer}) => Bandeja(
    avisos: [
      for (final a in avisos)
        !a.leida && (canal == null || a.canal == canal) ? a.comoLeida() : a,
    ],
    noLeidas: sinLeer,
    siguiente: siguiente,
  );

  static Bandeja deJson(Map<String, dynamic> json) {
    final datos = json['data'];
    final avisos = <Aviso>[
      if (datos is List)
        for (final d in datos) ?Aviso.deJson(d),
    ];
    return Bandeja(
      avisos: avisos,
      noLeidas:
          (json['no_leidas'] as num?)?.toInt() ??
          avisos.where((a) => !a.leida).length,
      siguiente: CursorApi.siguiente(json),
    );
  }
}

/// Lectura de los avisos propios y marca de leído. Requiere red: la bandeja
/// vive en el servidor.
abstract interface class BandejaRepositorio {
  /// Una página de la bandeja; [desde] es `null` para la primera y el
  /// `siguiente` de la anterior después.
  Future<Bandeja> leer({Object? desde});

  Future<void> marcarLeida(int id);

  /// Marca como leídos, en una sola llamada, todos los avisos sin leer de la
  /// cuenta (o solo los de [canal]). Idempotente. Si el servidor aún no tiene
  /// la ruta lanza `OperacionRechazada` con código 404 o 405.
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal});
}

/// Respuesta de «marcar todas»: cuántos se marcaron y el contador que queda
/// en el servidor.
class MarcadoDeAvisos {
  const MarcadoDeAvisos({required this.marcadas, required this.sinLeer});

  final int marcadas;
  final int sinLeer;
}
