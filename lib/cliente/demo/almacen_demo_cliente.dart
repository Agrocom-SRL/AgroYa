import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'dart:async';

import 'package:decimal/decimal.dart';

import '../../nucleo/marketplace/demo/datos_demo.dart';
import '../../nucleo/marketplace/dominio/dominio.dart';
import '../acceso/domain/acceso_repositorio.dart';
import '../ofertas/domain/oferta_recibida.dart';

import 'package:agroya/nucleo/chat/domain/chat.dart';

import '../solicitudes/domain/solicitud.dart';

Decimal _d(String v) => Decimal.parse(v);

/// Estado en memoria del flavor cliente en modo demo: los repositorios fake
/// de cada feature lo comparten para que una solicitud nueva aparezca en la
/// lista, una oferta aceptada adjudique y una calificación quede guardada. Se
/// pierde al cerrar la app.
///
/// Con [respuestasAutomaticas] la demo simula a los operadores: ofertan unos
/// segundos después de publicar, responden las contraofertas y contestan el
/// chat. Las pruebas lo apagan para controlar el tiempo.
class AlmacenDemoCliente {
  AlmacenDemoCliente({
    DatosDemo? datos,
    this.respuestasAutomaticas = false,
    this.espera = const Duration(seconds: 3),
    this.conOperadorNoDisponible = false,
  }) : datos = datos ?? DatosDemo() {
    _sembrar();
  }

  final DatosDemo datos;
  final bool respuestasAutomaticas;

  /// Suma una oferta retirada porque su operador ya no está disponible.
  final bool conOperadorNoDisponible;

  /// Cuánto tarda un operador simulado en responder.
  final Duration espera;

  final _solicitudes = <Solicitud>[];
  final _ofertas = <String, List<OfertaRecibida>>{};
  final _mensajes = <String, List<MensajeChat>>{};
  final _cambios = StreamController<List<Solicitud>>.broadcast();
  final _porClave = <String, Solicitud>{};
  final _temporizadores = <Timer>[];
  var _siguiente = 5000;

  /// Sesión del cliente en la demo; `null` mientras nadie haya entrado.
  SesionCliente? sesion;

  /// Calificaciones que el cliente emitió en esta sesión, por solicitud.
  final calificaciones = <String, CalificacionEmitida>{};

  /// Problemas reportados en esta sesión, por solicitud (uno por solicitud).
  final problemas = <String, ProblemaReportado>{};

  /// Simula la falta de red: con `true`, los repositorios demo lanzan
  /// [SinConexion]. Sirve para ver y probar los estados sin conexión.
  bool sinRed = false;

  /// Lanza [SinConexion] si la demo está simulando la falta de red.
  void exigirRed() {
    if (sinRed) throw const SinConexion();
  }

  DateTime get ahora => datos.ahora;

  // ── Solicitudes ───────────────────────────────────────────────────────

  List<Solicitud> get solicitudes => List.unmodifiable(_solicitudes);

  Stream<List<Solicitud>> observar() async* {
    yield solicitudes;
    yield* _cambios.stream;
  }

  Solicitud? porId(String id) {
    for (final s in _solicitudes) {
      if (s.id == id) return s;
    }
    return null;
  }

  void reemplazar(Solicitud actualizada) {
    final i = _solicitudes.indexWhere((s) => s.id == actualizada.id);
    if (i < 0) return;
    _solicitudes[i] = actualizada;
    _avisar();
  }

  /// Avisa a quienes observan sin cambiar nada (equivale a refrescar).
  void reemplazarTodas() => _avisar();

  void _avisar() {
    // Con las ofertas al día, cada solicitud sabe cuántas vigentes tiene.
    for (var i = 0; i < _solicitudes.length; i++) {
      final s = _solicitudes[i];
      _solicitudes[i] = s.copiarCon(ofertasVigentes: _vigentes(s.id));
    }
    if (!_cambios.isClosed) _cambios.add(solicitudes);
  }

  int _vigentes(String id) => (_ofertas[id] ?? const [])
      .where((o) => o.estado == EstadoOferta.vigente)
      .length;

  /// Números y texto de mentira para ver el trabajo adjudicado en la demo.
  static const _otrosNumeros = [
    PersonaContacto(nombre: 'Ayudante de Ejemplo', telefono: '+59170000001'),
    PersonaContacto(
      nombre: 'Segundo Número Ficticio',
      telefono: '+59170000002',
    ),
  ];

  static const _detalleDemo =
      'Ejemplo: son 2 lotes, uno junto al portón y otro cruzando el camino.';

  /// Agrega la solicitud de un formulario; la misma clave devuelve la misma
  /// solicitud (idempotencia).
  Solicitud agregarSolicitud(String clave, Solicitud nueva) {
    final previa = _porClave[clave];
    if (previa != null) return previa;
    _porClave[clave] = nueva;
    _solicitudes.insert(0, nueva);
    _ofertas[nueva.id] = [];
    _avisar();
    if (respuestasAutomaticas) _simularOfertas(nueva);
    return nueva;
  }

  String nuevoId() => '${_siguiente++}';

  // ── Ofertas ───────────────────────────────────────────────────────────

  List<OfertaRecibida> ofertasDe(String solicitudId) =>
      List.unmodifiable(_ofertas[solicitudId] ?? const []);

  void agregarOferta(OfertaRecibida oferta) {
    final lista = _ofertas.putIfAbsent(oferta.solicitudId, () => []);
    lista.add(oferta);
    final s = porId(oferta.solicitudId);
    if (s != null &&
        (s.estado == EstadoSolicitud.abierta ||
            s.estado == EstadoSolicitud.conOfertas)) {
      reemplazar(s.copiarCon(estado: EstadoSolicitud.conOfertas));
    } else {
      _avisar();
    }
  }

  void _cambiarOferta(String id, OfertaRecibida Function(OfertaRecibida) f) {
    for (final lista in _ofertas.values) {
      final i = lista.indexWhere((o) => o.id == id);
      if (i >= 0) {
        lista[i] = f(lista[i]);
        return;
      }
    }
  }

  OfertaRecibida? ofertaPorId(String id) {
    for (final lista in _ofertas.values) {
      for (final o in lista) {
        if (o.id == id) return o;
      }
    }
    return null;
  }

  OfertaRecibida _copiar(OfertaRecibida o, EstadoOferta estado) =>
      OfertaRecibida(
        id: o.id,
        solicitudId: o.solicitudId,
        numero: o.numero,
        autor: o.autor,
        precioHa: o.precioHa,
        montoEstimado: o.montoEstimado,
        estado: estado,
        proveedor: o.proveedor,
        esDefinitiva: o.esDefinitiva,
        aceptaPropuesta: o.aceptaPropuesta,
        puedeConversar: o.puedeConversar,
        nota: o.nota,
        justificacionPrecio: o.justificacionPrecio,
        venceEn: o.venceEn,
        creadaEn: o.creadaEn,
        ronda: o.ronda,
      );

  /// Celular de relleno del operador, estable por proveedor.
  static String _telefonoDemo(String proveedorId) {
    final n = proveedorId.codeUnits.fold<int>(0, (a, c) => a * 31 + c) % 10000;
    return '+591 7123 ${n.toString().padLeft(4, '0')}';
  }

  static String? _nombreDron(ProveedorOfertante p) {
    final nombre = [?p.marcaDron, ?p.modeloDron].join(' ').trim();
    return nombre.isEmpty ? null : nombre;
  }

  /// Adjudica la solicitud a [oferta]: las demás ofertas vigentes se cierran
  /// y se abre el chat con el operador.
  void adjudicar(OfertaRecibida oferta) {
    final s = porId(oferta.solicitudId);
    if (s == null) return;
    for (final o in List.of(_ofertas[s.id] ?? const <OfertaRecibida>[])) {
      if (o.id == oferta.id) {
        _cambiarOferta(o.id, (x) => _copiar(x, EstadoOferta.aceptada));
      } else if (o.estado == EstadoOferta.vigente) {
        _cambiarOferta(o.id, (x) => _copiar(x, EstadoOferta.cerrada));
      }
    }
    reemplazar(
      Solicitud(
        id: s.id,
        lote: s.lote,
        hectareas: s.hectareas,
        cultivo: s.cultivo,
        producto: s.producto,
        tipoAplicacion: s.tipoAplicacion,
        ventanaDesde: s.ventanaDesde,
        ventanaHasta: s.ventanaHasta,
        observaciones: s.observaciones,
        detalleHectareas: s.detalleHectareas,
        accesos: s.accesos,
        precioHaPropuesto: s.precioHaPropuesto,
        precioHaAcordado: oferta.precioHa,
        montoEstimado: s.hectareas * oferta.precioHa,
        estado: EstadoSolicitud.adjudicada,
        proveedorId: oferta.proveedor.id,
        ofertaAdjudicadaId: oferta.id,
        venceEn: s.venceEn,
        publicadaEn: s.publicadaEn,
        historial: [
          ...s.historial,
          CambioEstado(estado: EstadoSolicitud.adjudicada, momento: ahora),
        ],
        nombreProveedor: oferta.proveedor.nombre,
        telefonoProveedor: _telefonoDemo(oferta.proveedor.id),
        dronProveedor: _nombreDron(oferta.proveedor),
        contactosDelOperador: _otrosNumeros,
        disposicionLotes: s.disposicionLotes,
      ),
    );
    // Al adjudicar, el sistema abre el chat con su evento, como el servidor.
    _mensajes[s.id] = [
      MensajeChat(
        id: 'm-${_siguiente++}',
        texto: 'La solicitud quedó adjudicada. Ya pueden coordinar por aquí.',
        creadoEn: ahora,
        propio: false,
        tipo: TipoMensajeChat.sistema,
        evento: 'solicitud_adjudicada',
      ),
    ];
    if (respuestasAutomaticas) {
      _tras(
        () => agregarMensaje(
          s.id,
          MensajeChat(
            id: 'm-${_siguiente++}',
            texto:
                'Hola, soy ${oferta.proveedor.nombre.split(' ').first}. '
                'Quedamos en el precio; ¿coordinamos el día de la visita?',
            creadoEn: ahora,
            propio: false,
          ),
        ),
      );
    }
  }

  /// Reemplaza la oferta vigente por la siguiente ronda de la contraparte.
  OfertaRecibida contraofertar(
    OfertaRecibida anterior,
    AutorOferta autor,
    Decimal precioHa, {
    String? nota,
    String? justificacionPrecio,
  }) {
    _cambiarOferta(anterior.id, (x) => _copiar(x, EstadoOferta.reemplazada));
    final numero = anterior.numero + 1;
    final s = porId(anterior.solicitudId);
    final nueva = OfertaRecibida(
      id: 'of-${_siguiente++}',
      solicitudId: anterior.solicitudId,
      numero: numero,
      autor: autor,
      precioHa: precioHa,
      montoEstimado: (s?.hectareas ?? Decimal.zero) * precioHa,
      estado: EstadoOferta.vigente,
      proveedor: anterior.proveedor,
      esDefinitiva: numero >= 5,
      nota: nota,
      justificacionPrecio: justificacionPrecio,
      venceEn: ahora.add(const Duration(hours: 24)),
      creadaEn: ahora,
      ronda: [...anterior.ronda, anterior],
    );
    _ofertas[anterior.solicitudId]!.add(nueva);
    _avisar();
    return nueva;
  }

  void rechazarOferta(OfertaRecibida oferta) {
    _cambiarOferta(oferta.id, (x) => _copiar(x, EstadoOferta.rechazada));
    final s = porId(oferta.solicitudId);
    if (s != null && _vigentes(s.id) == 0 && s.estado.negociando) {
      reemplazar(s.copiarCon(estado: EstadoSolicitud.abierta));
    } else {
      _avisar();
    }
  }

  // ── Chat ───────────────────────────────────────────────────────────

  List<MensajeChat> mensajesDe(String id) =>
      List.unmodifiable(_mensajes[id] ?? const []);

  void agregarMensaje(String id, MensajeChat mensaje) {
    (_mensajes[id] ??= []).add(mensaje);
    if (!_cambios.isClosed) _cambios.add(solicitudes);
  }

  // ── Operadores simulados ─────────────────────────────────────────────────

  void _tras(void Function() accion, [Duration? tras]) {
    if (_cambios.isClosed) return;
    _temporizadores.add(
      Timer(tras ?? espera, () {
        if (!_cambios.isClosed) accion();
      }),
    );
  }

  ProveedorOfertante ofertante(String idProveedor, Dron dron) {
    final p = datos.proveedorPorId(idProveedor);
    return ProveedorOfertante(
      id: p.id,
      nombre: p.nombre,
      calificacion: p.calificacion,
      calificaciones: p.serviciosCompletados,
      tasaCancelacion: 0.02,
      marcaDron: 'DJI',
      modeloDron: dron.modelo.replaceFirst('DJI ', ''),
      capacidadLitros: dron.capacidadLitros,
      tipo: p.tipo,
    );
  }

  /// Dos operadores simulados ofertan sobre una solicitud nueva: uno acepta el
  /// precio y otro contraoferta.
  void _simularOfertas(Solicitud s) {
    final drones = datos.drones;
    _tras(() {
      agregarOferta(
        OfertaRecibida(
          id: 'of-${_siguiente++}',
          solicitudId: s.id,
          numero: 1,
          autor: AutorOferta.proveedor,
          precioHa: s.precioHaPropuesto,
          montoEstimado: s.hectareas * s.precioHaPropuesto,
          estado: EstadoOferta.vigente,
          aceptaPropuesta: true,
          proveedor: ofertante('prov-rodrigo', drones.first),
          venceEn: ahora.add(const Duration(hours: 24)),
          creadaEn: ahora,
        ),
      );
    });
    _tras(() {
      final mas = s.precioHaPropuesto * _d('1.12');
      agregarOferta(
        OfertaRecibida(
          id: 'of-${_siguiente++}',
          solicitudId: s.id,
          numero: 1,
          autor: AutorOferta.proveedor,
          precioHa: mas.round(scale: 0),
          montoEstimado: s.hectareas * mas.round(scale: 0),
          estado: EstadoOferta.vigente,
          nota: 'Tengo el dron libre esa semana.',
          proveedor: ofertante('prov-daniela', drones[1 % drones.length]),
          venceEn: ahora.add(const Duration(hours: 24)),
          creadaEn: ahora,
        ),
      );
    }, espera * 2);
  }

  /// Un operador simulado responde a la contraoferta del cliente con el punto
  /// medio, hasta que la ronda es definitiva.
  void responderContraoferta(OfertaRecibida cliente, Decimal precioPrevio) {
    if (!respuestasAutomaticas) return;
    _tras(() {
      final vigente = ofertaPorId(cliente.id);
      if (vigente == null || vigente.estado != EstadoOferta.vigente) return;
      final medio = ((cliente.precioHa + precioPrevio) / _d('2'))
          .toDecimal(scaleOnInfinitePrecision: 2)
          .round(scale: 0);
      contraofertar(vigente, AutorOferta.proveedor, medio);
    });
  }

  void responderMensaje(String solicitudId) {
    if (!respuestasAutomaticas) return;
    _tras(
      () => agregarMensaje(
        solicitudId,
        MensajeChat(
          id: 'm-${_siguiente++}',
          texto: 'Perfecto, quedamos así. Te aviso cuando salga hacia el lote.',
          creadoEn: ahora,
          propio: false,
        ),
      ),
      espera ~/ 2,
    );
  }

  void cerrar() {
    for (final t in _temporizadores) {
      t.cancel();
    }
    _cambios.close();
  }

  // ── Datos de arranque ─────────────────────────────────────────────────

  void _sembrar() {
    final ahora = datos.ahora;
    DateTime hace(Duration d) => ahora.subtract(d);
    final lotes = datos.lotes;
    final drones = datos.drones;

    Solicitud base(
      String id,
      Lote lote,
      Decimal ha,
      String producto,
      Decimal propuesto,
      EstadoSolicitud estado, {
      DateTime? desde,
      Decimal? acordado,
      Decimal? montoFinal,
      String? proveedorId,
      String? nombreProveedor,
      int? puntaje,
      String? motivo,
      String? dron,
      String? disposicionLotes,
      required List<CambioEstado> historial,
    }) => Solicitud(
      id: id,
      lote: lote,
      hectareas: ha,
      cultivo: lote.cultivo,
      producto: producto,
      ventanaDesde: desde ?? ahora.add(const Duration(days: 3)),
      ventanaHasta: (desde ?? ahora.add(const Duration(days: 3))).add(
        const Duration(days: 3),
      ),
      accesos: 'Camino vecinal a 3 km de la ruta; portón azul.',
      precioHaPropuesto: propuesto,
      precioHaAcordado: acordado,
      montoEstimado: ha * (acordado ?? propuesto),
      montoFinal: montoFinal,
      estado: estado,
      proveedorId: proveedorId,
      ofertaAdjudicadaId: acordado == null ? null : 'of-$id',
      publicadaEn: historial.isEmpty ? null : historial.first.momento,
      venceEn: ahora.add(const Duration(days: 5)),
      historial: historial,
      nombreProveedor: nombreProveedor,
      puntajeDelCliente: puntaje,
      motivoCancelacion: motivo,
      telefonoProveedor: proveedorId == null
          ? null
          : _telefonoDemo(proveedorId),
      dronProveedor: dron,
      contactosDelOperador: proveedorId == null ? const [] : _otrosNumeros,
      detalleHectareas: proveedorId == null ? null : _detalleDemo,
      disposicionLotes: disposicionLotes,
    );

    // 1. Abierta con tres ofertas para comparar.
    final abierta = base(
      '4101',
      lotes[0],
      lotes[0].hectareas,
      'Glifosato 480 SL, 2 L/ha',
      _d('110'),
      EstadoSolicitud.conOfertas,
      disposicionLotes: 'separados',
      historial: [
        CambioEstado(
          estado: EstadoSolicitud.abierta,
          momento: hace(const Duration(hours: 20)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.conOfertas,
          momento: hace(const Duration(hours: 18)),
        ),
      ],
    );
    _solicitudes.add(abierta);
    OfertaRecibida oferta(
      String n,
      String proveedor,
      Dron dron,
      String precio, {
      AutorOferta autor = AutorOferta.proveedor,
      bool acepta = false,
      int numero = 1,
      String? nota,
      String? justificacion,
    }) => OfertaRecibida(
      id: 'of-$n',
      solicitudId: abierta.id,
      numero: numero,
      autor: autor,
      precioHa: _d(precio),
      montoEstimado: abierta.hectareas * _d(precio),
      estado: EstadoOferta.vigente,
      aceptaPropuesta: acepta,
      nota: nota,
      justificacionPrecio: justificacion,
      proveedor: ofertante(proveedor, dron),
      venceEn: ahora.add(const Duration(hours: 22)),
      creadaEn: hace(const Duration(hours: 17)),
    );
    _ofertas[abierta.id] = [
      oferta('4101-a', 'prov-rodrigo', drones[0], '110', acepta: true),
      oferta(
        '4101-b',
        'prov-marcelo',
        drones[1 % drones.length],
        '104',
        nota: 'Puedo ir el jueves en la mañana.',
        justificacion:
            'Incluye el traslado del dron y dos pasadas sobre el lote.',
      ),
      oferta('4101-c', 'prov-daniela', drones[2 % drones.length], '121'),
      if (conOperadorNoDisponible)
        OfertaRecibida(
          id: 'of-4101-d',
          solicitudId: abierta.id,
          numero: 1,
          autor: AutorOferta.proveedor,
          precioHa: _d('112'),
          montoEstimado: abierta.hectareas * _d('112'),
          estado: EstadoOferta.retirada,
          noDisponible: true,
          proveedor: ofertante('prov-fernando', drones[0]),
          creadaEn: hace(const Duration(hours: 20)),
        ),
    ];

    // 2. En ejecución, con su chat.
    final lote2 = lotes[1];
    final marcelo = datos.proveedorPorId('prov-marcelo');
    final ejecucion = base(
      '4102',
      lote2,
      lote2.hectareas,
      'Insecticida piretroide',
      _d('115'),
      EstadoSolicitud.enEjecucion,
      desde: ahora,
      acordado: _d('118'),
      proveedorId: marcelo.id,
      nombreProveedor: marcelo.nombre,
      dron: drones[1 % drones.length].modelo,
      historial: [
        CambioEstado(
          estado: EstadoSolicitud.abierta,
          momento: hace(const Duration(days: 3)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.adjudicada,
          momento: hace(const Duration(days: 2)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.enEjecucion,
          momento: hace(const Duration(hours: 5)),
        ),
      ],
    );
    _solicitudes.add(ejecucion);
    _mensajes[ejecucion.id] = [
      MensajeChat(
        id: 'm1',
        texto: 'Buen día. Empezamos por el lado oeste, el viento está calmo.',
        creadoEn: hace(const Duration(hours: 4)),
        propio: false,
      ),
      MensajeChat(
        id: 'm2',
        texto: 'Gracias por avisar. Mañana paso por el lote.',
        creadoEn: hace(const Duration(hours: 3, minutes: 40)),
        propio: true,
      ),
    ];
    _ofertas[ejecucion.id] = [
      OfertaRecibida(
        id: 'of-4102',
        solicitudId: ejecucion.id,
        numero: 2,
        autor: AutorOferta.cliente,
        precioHa: _d('118'),
        montoEstimado: ejecucion.hectareas * _d('118'),
        estado: EstadoOferta.aceptada,
        proveedor: ofertante(marcelo.id, drones[1 % drones.length]),
        creadaEn: hace(const Duration(days: 2, hours: 2)),
      ),
    ];

    // 3. Finalizada, con su monto acordado.
    final lote3 = lotes[2];
    final fernando = datos.proveedorPorId('prov-fernando');
    final finalizada = base(
      '4103',
      lote3,
      lote3.hectareas,
      'Fungicida triazol + estrobilurina',
      _d('120'),
      EstadoSolicitud.finalizada,
      desde: hace(const Duration(days: 2)),
      acordado: _d('125'),
      montoFinal: lote3.hectareas * _d('125'),
      proveedorId: fernando.id,
      nombreProveedor: fernando.nombre,
      historial: [
        CambioEstado(
          estado: EstadoSolicitud.abierta,
          momento: hace(const Duration(days: 6)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.adjudicada,
          momento: hace(const Duration(days: 5)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.enEjecucion,
          momento: hace(const Duration(days: 2)),
        ),
        CambioEstado(
          estado: EstadoSolicitud.finalizada,
          momento: hace(const Duration(hours: 6)),
        ),
      ],
    );
    _solicitudes.add(finalizada);
    _mensajes[finalizada.id] = [
      MensajeChat(
        id: 'm3',
        texto: 'Terminamos el lote. Gracias por la confianza.',
        creadoEn: hace(const Duration(hours: 6)),
        propio: false,
      ),
    ];

    // 4. Calificada, en el historial.
    final lote4 = lotes[3];
    final daniela = datos.proveedorPorId('prov-daniela');
    _solicitudes.add(
      base(
        '4104',
        lote4,
        lote4.hectareas,
        'Herbicida de preemergencia',
        _d('100'),
        EstadoSolicitud.calificada,
        desde: hace(const Duration(days: 20)),
        acordado: _d('102'),
        montoFinal: lote4.hectareas * _d('102'),
        proveedorId: daniela.id,
        nombreProveedor: daniela.nombre,
        puntaje: 5,
        historial: [
          CambioEstado(
            estado: EstadoSolicitud.abierta,
            momento: hace(const Duration(days: 26)),
          ),
          CambioEstado(
            estado: EstadoSolicitud.adjudicada,
            momento: hace(const Duration(days: 24)),
          ),
          CambioEstado(
            estado: EstadoSolicitud.finalizada,
            momento: hace(const Duration(days: 19)),
          ),
          CambioEstado(
            estado: EstadoSolicitud.calificada,
            momento: hace(const Duration(days: 18)),
          ),
        ],
      ),
    );

    // 5. Expirada: nadie la tomó.
    _solicitudes.add(
      base(
        '4105',
        lotes[4],
        lotes[4].hectareas,
        'Fertilizante foliar',
        _d('60'),
        EstadoSolicitud.expirada,
        desde: hace(const Duration(days: 12)),
        historial: [
          CambioEstado(
            estado: EstadoSolicitud.abierta,
            momento: hace(const Duration(days: 15)),
          ),
          CambioEstado(
            estado: EstadoSolicitud.expirada,
            momento: hace(const Duration(days: 8)),
          ),
        ],
      ),
    );
    // 6 y 7. Calificadas más antiguas, en el historial.
    final rodrigo = datos.proveedorPorId('prov-rodrigo');
    for (final (id, lote, dias, precio, puntaje, proveedor) in [
      ('4106', lotes[5], 30, '98', 4, rodrigo),
      ('4107', lotes[6], 45, '105', 5, marcelo),
    ]) {
      _solicitudes.add(
        base(
          id,
          lote,
          lote.hectareas,
          'Insecticida piretroide',
          _d(precio),
          EstadoSolicitud.calificada,
          desde: hace(Duration(days: dias + 2)),
          acordado: _d(precio),
          montoFinal: lote.hectareas * _d(precio),
          proveedorId: proveedor.id,
          nombreProveedor: proveedor.nombre,
          puntaje: puntaje,
          historial: [
            CambioEstado(
              estado: EstadoSolicitud.abierta,
              momento: hace(Duration(days: dias + 6)),
            ),
            CambioEstado(
              estado: EstadoSolicitud.adjudicada,
              momento: hace(Duration(days: dias + 4)),
            ),
            CambioEstado(
              estado: EstadoSolicitud.finalizada,
              momento: hace(Duration(days: dias + 1)),
            ),
            CambioEstado(
              estado: EstadoSolicitud.calificada,
              momento: hace(Duration(days: dias)),
            ),
          ],
        ),
      );
    }
    for (var i = 0; i < _solicitudes.length; i++) {
      _solicitudes[i] = _solicitudes[i].copiarCon(
        ofertasVigentes: _vigentes(_solicitudes[i].id),
        // Como lo diría el servidor: terminada y sin calificar, se puede.
        calificacion:
            _solicitudes[i].estado == EstadoSolicitud.finalizada &&
                _solicitudes[i].puntajeDelCliente == null
            ? const CalificacionDeSolicitud(puedeCalificar: true)
            : null,
      );
    }
  }
}
