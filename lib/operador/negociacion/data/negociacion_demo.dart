import 'dart:typed_data';

import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:agroya/nucleo/paginacion/pagina_demo.dart';
import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/precio/justificacion_precio.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

/// Estado en memoria del mercado y la negociación en modo demo (ADR 0010).
/// Datos ficticios de Santa Cruz: valles y Chiquitania.
/// Mensajes por página del chat de la demo, como el `limite` de la app.
const _ventanaChat = 50;

class AlmacenNegociacionDemo {
  AlmacenNegociacionDemo({
    DateTime Function()? reloj,
    this.latencia = const Duration(milliseconds: 250),
    bool conTrabajoEnMarcha = false,
  }) : reloj = reloj ?? DateTime.now {
    final ahora = this.reloj();
    _solicitudes = _sembrar(ahora);
    _ofertas = [
      OfertaNegociada(
        id: 501,
        uuidCliente: 'demo-oferta-501',
        solicitudId: 4,
        numero: 2,
        autor: AutorOferta.cliente,
        tipo: TipoOferta.contraoferta,
        precioHa: Decimal.parse('122'),
        monto: Decimal.parse('12200'),
        estado: EstadoOferta.vigente,
        esDefinitiva: false,
        venceEn: ahora.add(const Duration(hours: 20)),
        nota: 'Tengo otra oferta más baja. ¿Te acercas a este precio?',
        justificacionPrecio:
            'El lote es parejo y el acceso es bueno; por eso propongo este precio.',
        creadaEn: ahora.subtract(const Duration(hours: 2)),
      ),
      OfertaNegociada(
        id: 502,
        uuidCliente: 'demo-oferta-502',
        solicitudId: 5,
        numero: 1,
        autor: AutorOferta.proveedor,
        tipo: TipoOferta.contraoferta,
        precioHa: Decimal.parse('112'),
        monto: Decimal.parse('28000'),
        estado: EstadoOferta.vigente,
        esDefinitiva: false,
        venceEn: ahora.add(const Duration(hours: 40)),
        creadaEn: ahora.subtract(const Duration(hours: 5)),
      ),
      OfertaNegociada(
        id: 503,
        uuidCliente: 'demo-oferta-503',
        solicitudId: 2,
        numero: 1,
        autor: AutorOferta.proveedor,
        tipo: TipoOferta.aceptaPropuesta,
        precioHa: Decimal.parse('115'),
        monto: Decimal.parse('10350'),
        estado: EstadoOferta.rechazada,
        esDefinitiva: false,
        venceEn: ahora.subtract(const Duration(days: 1)),
        creadaEn: ahora.subtract(const Duration(days: 2)),
      ),
    ];
    if (conTrabajoEnMarcha) _ponerTrabajoEnMarcha(ahora);
    _mensajes = {
      10: [
        MensajeChat(
          id: '1',
          claveCliente: 'demo-msg-1',
          propio: true,
          texto: 'Empezamos. La franja oeste ya está cubierta.',
          creadoEn: ahora.subtract(const Duration(hours: 4)),
        ),
        MensajeChat(
          id: '2',
          claveCliente: 'demo-msg-2',
          propio: false,
          texto: 'Gracias por avisar. Mañana paso por el lote.',
          creadoEn: ahora.subtract(const Duration(hours: 3)),
        ),
      ],
    };
  }

  final DateTime Function() reloj;

  /// El trabajo en marcha de la demo; `null` si no tiene.
  TrabajoEnMarcha? trabajoEnMarcha;

  /// El caso de la demo: el trabajo 10 en marcha, el lote 6 que no se puede
  /// tomar y una oferta que se retiró sola.
  void _ponerTrabajoEnMarcha(DateTime ahora) {
    trabajoEnMarcha = TrabajoEnMarcha(
      solicitudId: 10,
      inicio: ahora.add(const Duration(days: 4)),
      puedeOfertarHasta: ahora,
    );
    _solicitudes = [
      for (final s in _solicitudes)
        if (s.id == 6)
          _solicitud(
            6,
            ubicacion: s.lugar!,
            macro: s.macrorregion!,
            cultivo: s.cultivo!,
            ha: '180',
            precio: '118',
            centro: s.centro!,
            ahora: ahora,
            diasRestantes: 1,
            permitida: false,
          )
        else
          s,
    ];
    _ofertas = [
      ..._ofertas,
      OfertaNegociada(
        id: 504,
        uuidCliente: 'demo-oferta-504',
        solicitudId: 1,
        numero: 1,
        autor: AutorOferta.proveedor,
        tipo: TipoOferta.contraoferta,
        precioHa: Decimal.parse('118'),
        monto: Decimal.parse('4720'),
        estado: EstadoOferta.retirada,
        esDefinitiva: false,
        venceEn: ahora.add(const Duration(hours: 10)),
        noDisponible: true,
        creadaEn: ahora.subtract(const Duration(hours: 3)),
      ),
    ];
  }

  /// Espera simulada de la red; las pruebas la dejan en cero.
  final Duration latencia;
  late List<SolicitudAbierta> _solicitudes;
  late List<OfertaNegociada> _ofertas;
  late Map<int, List<MensajeChat>> _mensajes;
  PreferenciasAviso preferencias = const PreferenciasAviso();
  bool enLinea = true;
  int _siguienteId = 900;

  List<SolicitudAbierta> get solicitudes => List.unmodifiable(_solicitudes);
  List<OfertaNegociada> get ofertas => List.unmodifiable(_ofertas);

  int nuevoId() => _siguienteId++;

  void reemplazarOferta(OfertaNegociada nueva) {
    _ofertas = [
      nueva,
      for (final o in _ofertas)
        if (o.id != nueva.id) o,
    ];
  }

  void agregarOferta(OfertaNegociada nueva) => _ofertas = [nueva, ..._ofertas];

  /// Sin ofertas hechas: el operador que todavía no negoció.
  void vaciarOfertas() => _ofertas = [];

  List<MensajeChat> mensajesDe(int solicitudId) =>
      List.unmodifiable(_mensajes[solicitudId] ?? const []);

  void agregarMensaje(int solicitudId, MensajeChat m) =>
      _mensajes[solicitudId] = [...?_mensajes[solicitudId], m];

  /// Fotos de ejemplo del terreno (recursos empaquetados).
  static const fotosDemoDeTerreno = [
    FotoTerreno(
      id: 1,
      url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
      descripcion: 'Borde norte',
    ),
    FotoTerreno(id: 2, url: 'assets/imagenes/fondo_dron_sobre_agua.jpg'),
    FotoTerreno(id: 3, url: 'assets/imagenes/fondo_equipo_dron.jpg'),
  ];

  static Lote _lote(
    int id,
    String ubicacion,
    String cultivo,
    String ha,
    GeoPunto c,
  ) {
    const d = 0.006;
    return Lote(
      id: 'demo-terreno-$id',
      nombre: 'Lote ${String.fromCharCode(64 + id)}',
      ubicacion: ubicacion,
      cultivo: cultivo,
      hectareas: Decimal.parse(ha),
      // Las solicitudes impares traen fotos del terreno; las pares no, para
      // ver los dos estados.
      fotos: id.isOdd ? fotosDemoDeTerreno : const [],
      poligono: [
        GeoPunto(c.latitud - d, c.longitud - d),
        GeoPunto(c.latitud - d, c.longitud + d),
        GeoPunto(c.latitud + d, c.longitud + d),
        GeoPunto(c.latitud + d, c.longitud - d),
      ],
    );
  }

  static SolicitudAbierta _solicitud(
    int id, {
    required String ubicacion,
    required Macrorregion macro,
    required String cultivo,
    required String ha,
    required String precio,
    required GeoPunto centro,
    required DateTime ahora,
    int ofertas = 0,
    MiNegociacion mia = MiNegociacion.ninguna,
    String? observaciones,
    String? detalleHectareas,
    String? limpieza,
    String? disposicionLotes,
    Duration vence = const Duration(days: 6),
    int? diasRestantes,
    bool permitida = true,
  }) => SolicitudAbierta(
    id: id,
    permitidaPorTrabajo: permitida,
    centro: centro,
    hectareas: Decimal.parse(ha),
    precioHaPropuesto: Decimal.parse(precio),
    ofertasVigentes: ofertas,
    lugar: ubicacion,
    macrorregion: macro,
    cultivo: cultivo,
    // Soya, Maíz y Maní: todos del grupo de cultivos del catálogo.
    categoriaCultivo: CultivoFiltro.categoriaCultivo,
    tipoAplicacion: 'herbicida',
    ventanaDesde: ahora.add(const Duration(days: 2)),
    ventanaHasta: ahora.add(const Duration(days: 8)),
    miNegociacion: mia,
    venceEn: ahora.add(vence),
    productoIndicado: 'Glifosato 480 SL, 2 L/ha',
    aportaProducto: 'cliente',
    observaciones: observaciones,
    detalleHectareas: detalleHectareas,
    terreno: _lote(id, ubicacion, cultivo, ha, centro),
    fotoPortadaUrl: id.isOdd ? fotosDemoDeTerreno.first.url : null,
    limpieza: limpieza,
    referenciasAcceso: 'Camino vecinal a 3 km de la ruta principal.',
    disposicionLotes: disposicionLotes,
    // Urgente es la que trae fecha límite: así el filtro «Urgente» muestra
    // algo en modo demo.
    urgente: diasRestantes != null,
    diasRestantes: diasRestantes,
  );

  static List<SolicitudAbierta> _sembrar(DateTime ahora) => [
    _solicitud(
      1,
      ubicacion: 'Warnes · Warnes, Santa Cruz',
      macro: Macrorregion.norteIntegrado,
      cultivo: 'Soya',
      ha: '40',
      precio: '121',
      centro: const GeoPunto(-17.5351, -63.1978),
      ahora: ahora,
      // Vence hoy: el lote sale en ámbar en el mapa.
      vence: const Duration(hours: 6),
      observaciones: 'Hay una línea de alta tensión en el borde sur.',
      detalleHectareas:
          'Son 3 lotes: dos juntos de 20 ha y uno aparte de 10 ha cruzando '
          'el camino.',
      limpieza: 'limpio',
      disposicionLotes: 'continuos',
    ),
    _solicitud(
      2,
      ubicacion: 'Montero · Obispo Santistevan, Santa Cruz',
      macro: Macrorregion.norteIntegrado,
      cultivo: 'Maíz',
      ha: '90',
      precio: '115',
      centro: const GeoPunto(-17.3205, -63.2838),
      ahora: ahora,
      ofertas: 1,
      mia: MiNegociacion.cerrada,
    ),
    _solicitud(
      3,
      ubicacion: 'Vallegrande · Vallegrande, Santa Cruz',
      macro: Macrorregion.valles,
      cultivo: 'Maní',
      ha: '60',
      precio: '130',
      centro: const GeoPunto(-18.49, -64.08),
      ahora: ahora,
      limpieza: 'muchos_obstaculos',
      diasRestantes: 3,
      observaciones: 'Terreno con pendiente. Acceso por camino de ripio.',
      disposicionLotes: 'distantes',
    ),
    _solicitud(
      4,
      ubicacion: 'Santa Cruz de la Sierra · Andrés Ibáñez, Santa Cruz',
      macro: Macrorregion.cercado,
      cultivo: 'Soya',
      ha: '100',
      precio: '125',
      centro: const GeoPunto(-17.7843, -63.2131),
      ahora: ahora,
      ofertas: 2,
      mia: MiNegociacion.vigente,
    ),
    _solicitud(
      5,
      ubicacion: 'San Ignacio de Velasco · José Miguel de Velasco, Santa Cruz',
      macro: Macrorregion.chiquitania,
      cultivo: 'Soya',
      ha: '250',
      precio: '105',
      centro: const GeoPunto(-16.3543, -60.9343),
      ahora: ahora,
      ofertas: 1,
      mia: MiNegociacion.vigente,
    ),
    _solicitud(
      6,
      ubicacion: 'San José de Chiquitos · Chiquitos, Santa Cruz',
      macro: Macrorregion.chiquitania,
      cultivo: 'Sorgo',
      ha: '180',
      precio: '118',
      centro: const GeoPunto(-17.846, -60.74),
      ahora: ahora,
      diasRestantes: 1,
    ),
  ];
}

bool _coincide(SolicitudAbierta s, FiltrosMapa f) {
  if (f.macrorregion != null && s.macrorregion != f.macrorregion) return false;
  if (f.urgente && !s.urgente) return false;
  if (f.hectareasMin != null && s.hectareas < f.hectareasMin!) return false;
  if (f.hectareasMax != null && s.hectareas > f.hectareasMax!) return false;
  if (f.precioHaMin != null && s.precioHaPropuesto < f.precioHaMin!) {
    return false;
  }
  if (f.precioHaMax != null && s.precioHaPropuesto > f.precioHaMax!) {
    return false;
  }
  final cultivo = f.cultivo?.trim().toLowerCase();
  if (cultivo != null &&
      cultivo.isNotEmpty &&
      !(s.cultivo ?? '').toLowerCase().contains(cultivo)) {
    return false;
  }
  if (f.categoriaCultivo != null && s.categoriaCultivo != f.categoriaCultivo) {
    return false;
  }
  return true;
}

Future<T> _conRed<T>(AlmacenNegociacionDemo a, Future<T> Function() f) async {
  await Future<void>.delayed(a.latencia);
  if (!a.enLinea) throw const SinConexion();
  return f();
}

class MercadoDemo implements MercadoRepositorio {
  MercadoDemo(this._a);

  final AlmacenNegociacionDemo _a;

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
  }) => _conRed(_a, () async {
    final lista = [
      for (final s in _a.solicitudes)
        if (_coincide(s, filtros)) s,
    ];
    switch (filtros.orden) {
      case OrdenMapa.precioHa:
        lista.sort(
          (x, y) => y.precioHaPropuesto.compareTo(x.precioHaPropuesto),
        );
      case OrdenMapa.hectareas:
        lista.sort((x, y) => y.hectareas.compareTo(x.hectareas));
      case OrdenMapa.reciente:
        break;
    }
    return PaginaSolicitudesAbiertas(solicitudes: lista);
  });

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) => _conRed(_a, () async {
    for (final s in _a.solicitudes) {
      if (s.id == solicitudId) return s;
    }
    throw const OperacionRechazada('Esta solicitud ya no está abierta.');
  });

  @override
  Future<OfertaNegociada> ofertar({
    required int solicitudId,
    required String uuidCliente,
    required TipoOferta tipo,
    Decimal? precioHa,
    String? nota,
    String? justificacionPrecio,
    String? dronId,
  }) => _conRed(_a, () async {
    for (final o in _a.ofertas) {
      if (o.uuidCliente == uuidCliente) return o;
    }
    final s = _a.solicitudes.firstWhere((s) => s.id == solicitudId);
    final precio = tipo == TipoOferta.aceptaPropuesta
        ? s.precioHaPropuesto
        : precioHa!;
    final oferta = OfertaNegociada(
      id: _a.nuevoId(),
      uuidCliente: uuidCliente,
      solicitudId: solicitudId,
      numero: 1,
      autor: AutorOferta.proveedor,
      tipo: tipo,
      precioHa: precio,
      monto: s.hectareas * precio,
      estado: EstadoOferta.vigente,
      esDefinitiva: false,
      venceEn: _a.reloj().add(const Duration(hours: 48)),
      nota: nota,
      justificacionPrecio: JustificacionPrecio.normalizar(justificacionPrecio),
      creadaEn: _a.reloj(),
    );
    _a.agregarOferta(oferta);
    return oferta;
  });
}

class TrabajoEnMarchaDemo implements TrabajoEnMarchaRepositorio {
  TrabajoEnMarchaDemo(this._a);

  final AlmacenNegociacionDemo _a;

  @override
  Future<TrabajoEnMarcha?> leer() =>
      _conRed(_a, () async => _a.trabajoEnMarcha);
}

class NegociacionDemo implements NegociacionRepositorio {
  NegociacionDemo(this._a);

  final AlmacenNegociacionDemo _a;

  /// Como el servidor, completa el departamento de la solicitud de cada
  /// oferta.
  OfertaNegociada _conUbicacion(OfertaNegociada o) {
    final ubicacion = _a.solicitudes
        .where((s) => s.id == o.solicitudId)
        .map((s) => s.lugar?.split(', ').last)
        .firstOrNull;
    return ubicacion == null
        ? o
        : OfertaNegociada(
            id: o.id,
            uuidCliente: o.uuidCliente,
            solicitudId: o.solicitudId,
            numero: o.numero,
            autor: o.autor,
            tipo: o.tipo,
            precioHa: o.precioHa,
            monto: o.monto,
            estado: o.estado,
            esDefinitiva: o.esDefinitiva,
            venceEn: o.venceEn,
            nota: o.nota,
            justificacionPrecio: o.justificacionPrecio,
            creadaEn: o.creadaEn,
            respondidaEn: o.respondidaEn,
            lugar: ubicacion,
            lote: o.lote,
            noDisponible: o.noDisponible,
          );
  }

  OfertaNegociada _buscar(int id) => _a.ofertas.firstWhere((o) => o.id == id);

  OfertaNegociada _con(OfertaNegociada o, EstadoOferta estado) {
    final nueva = OfertaNegociada(
      id: o.id,
      uuidCliente: o.uuidCliente,
      solicitudId: o.solicitudId,
      numero: o.numero,
      autor: o.autor,
      tipo: o.tipo,
      precioHa: o.precioHa,
      monto: o.monto,
      estado: estado,
      esDefinitiva: o.esDefinitiva,
      venceEn: o.venceEn,
      nota: o.nota,
      justificacionPrecio: o.justificacionPrecio,
      creadaEn: o.creadaEn,
      respondidaEn: _a.reloj(),
      lugar: o.lugar,
      lote: o.lote,
      noDisponible: o.noDisponible,
    );
    _a.reemplazarOferta(nueva);
    return nueva;
  }

  @override
  Future<PaginaDe<OfertaNegociada>> misOfertasPagina({Object? desde}) async {
    final todas = await misOfertas();
    final pagina = (desde as int?) ?? 1;
    return PaginaDe(
      items: PaginaDemo.de(todas, pagina),
      siguiente: pagina < PaginaDemo.paginas(todas.length) ? pagina + 1 : null,
    );
  }

  @override
  Future<List<OfertaNegociada>> misOfertas() =>
      _conRed(_a, () async => [for (final o in _a.ofertas) _conUbicacion(o)]);

  @override
  Future<OfertaNegociada> contraofertar(
    int ofertaId, {
    required Decimal precioHa,
    required String uuidCliente,
    String? nota,
    String? justificacionPrecio,
  }) => _conRed(_a, () async {
    final anterior = _buscar(ofertaId);
    _con(anterior, EstadoOferta.reemplazada);
    final s = _a.solicitudes.firstWhere((s) => s.id == anterior.solicitudId);
    final nueva = OfertaNegociada(
      id: _a.nuevoId(),
      uuidCliente: uuidCliente,
      solicitudId: anterior.solicitudId,
      numero: anterior.numero + 1,
      autor: AutorOferta.proveedor,
      tipo: TipoOferta.contraoferta,
      precioHa: precioHa,
      monto: s.hectareas * precioHa,
      estado: EstadoOferta.vigente,
      esDefinitiva: false,
      venceEn: _a.reloj().add(const Duration(hours: 48)),
      nota: nota,
      justificacionPrecio: JustificacionPrecio.normalizar(justificacionPrecio),
      creadaEn: _a.reloj(),
    );
    _a.agregarOferta(nueva);
    return nueva;
  });

  @override
  Future<OfertaNegociada> aceptar(int ofertaId) =>
      _conRed(_a, () async => _con(_buscar(ofertaId), EstadoOferta.aceptada));

  @override
  Future<OfertaNegociada> rechazar(int ofertaId) =>
      _conRed(_a, () async => _con(_buscar(ofertaId), EstadoOferta.rechazada));

  @override
  Future<OfertaNegociada> retirar(int ofertaId) =>
      _conRed(_a, () async => _con(_buscar(ofertaId), EstadoOferta.retirada));
}

class MensajesDemo implements ChatRepositorio {
  MensajesDemo(this._a);

  @override
  MensajeChat? mensajeDeEvento(Map<String, dynamic> json) => null;

  final AlmacenNegociacionDemo _a;

  static int _id(String? id) => int.tryParse(id ?? '') ?? 0;

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) => _conRed(_a, () async {
    final todos = _a.mensajesDe(_id(solicitudId));
    final ultimo = todos.lastOrNull?.id;
    if (antes != null) {
      final tope = _id(antes);
      final previos = [
        for (final m in todos)
          if (tope == 0 || _id(m.id) < tope) m,
      ];
      final ventana = previos.length > _ventanaChat
          ? previos.sublist(previos.length - _ventanaChat)
          : previos;
      return PaginaMensajes(
        mensajes: ventana,
        cursor: ultimo,
        cursorAntes: previos.length > _ventanaChat ? ventana.first.id : null,
      );
    }
    return PaginaMensajes(
      mensajes: [
        for (final m in todos)
          if (despues == null || _id(m.id) > _id(despues)) m,
      ],
      cursor: ultimo ?? despues,
    );
  });

  @override
  Future<MensajeChat> enviarMensaje(
    String solicitudId, {
    required String texto,
    required String claveCliente,
  }) => _conRed(_a, () async {
    final solicitud = _id(solicitudId);
    for (final m in _a.mensajesDe(solicitud)) {
      if (m.claveCliente == claveCliente) return m;
    }
    final m = MensajeChat(
      id: '${_a.nuevoId()}',
      claveCliente: claveCliente,
      propio: true,
      texto: texto.trim(),
      creadoEn: _a.reloj(),
    );
    _a.agregarMensaje(solicitud, m);
    return m;
  });

  @override
  Future<MensajeChat> enviarFoto(
    String solicitudId, {
    required Uint8List bytes,
    required String claveCliente,
    String? pie,
  }) => _conRed(_a, () async {
    final solicitud = _id(solicitudId);
    for (final m in _a.mensajesDe(solicitud)) {
      if (m.claveCliente == claveCliente) return m;
    }
    final m = MensajeChat(
      id: '${_a.nuevoId()}',
      claveCliente: claveCliente,
      propio: true,
      texto: (pie ?? '').trim(),
      creadoEn: _a.reloj(),
      tipo: TipoMensajeChat.foto,
      ruta: 'assets/imagenes/fondo_dron_pulverizando.jpg',
    );
    _a.agregarMensaje(solicitud, m);
    return m;
  });

  @override
  Future<Uint8List> archivo(String ruta) async => Uint8List(0);

  @override
  Future<void> marcarLeidos(String solicitudId, String cursor) async {}
}

class AvisosDemo implements AvisosRepositorio {
  AvisosDemo(this._a);

  final AlmacenNegociacionDemo _a;

  @override
  Future<PreferenciasAviso> leer() => _conRed(_a, () async => _a.preferencias);

  @override
  Future<PreferenciasAviso> guardar(PreferenciasAviso preferencias) =>
      _conRed(_a, () async => _a.preferencias = preferencias);
}
