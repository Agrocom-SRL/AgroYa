import 'dart:math' as math;

import 'package:decimal/decimal.dart';

import '../dominio/dominio.dart';

Decimal _d(String v) => Decimal.parse(v);

/// Parcela rectangular con una leve irregularidad, centrada en
/// ([lat], [lng]), de [nsM] metros norte-sur y [eoM] metros este-oeste.
/// A 17° de latitud sur, un grado de latitud son ~111 km y uno de longitud
/// ~106 km.
List<GeoPunto> _parcela(
  double lat,
  double lng, {
  required double nsM,
  required double eoM,
  double giroGrados = 0,
}) {
  final dLat = (nsM / 2) / 111000;
  final dLng = (eoM / 2) / 106000;
  final g = giroGrados * math.pi / 180;
  GeoPunto v(double x, double y) {
    // x: este-oeste, y: norte-sur, normalizados a [-1, 1].
    final rx = x * math.cos(g) - y * math.sin(g);
    final ry = x * math.sin(g) + y * math.cos(g);
    return GeoPunto(lat + ry * dLat, lng + rx * dLng);
  }

  return [v(-1, -1), v(1, -0.94), v(0.96, 1), v(-1, 0.92)];
}

/// Conjunto de datos ficticios pero creíbles del marketplace en el
/// área agrícola de Santa Cruz de la Sierra, Bolivia (Cuatro Cañadas, San Julián,
/// Pailón y Colonia Okinawa). Lo comparten los repositorios demo de los tres
/// flavors; ninguno lo muta: cada fake guarda su propio estado encima.
///
/// Todas las fechas se calculan respecto de [ahora] para que la demo siempre
/// se vea reciente.
class DatosDemo {
  DatosDemo({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now {
    final ahora = _reloj();
    _construir(ahora);
  }

  final DateTime Function() _reloj;
  DateTime get ahora => _reloj();

  late final List<Lote> lotes;
  late final List<Proveedor> proveedores;
  late final List<Dron> drones;
  late final List<Servicio> servicios;
  late final List<HectareasMensuales> hectareasMensuales;
  late final List<CalificacionRecibida> calificacionesDelCliente;
  late final MetricasProveedor metricasOperador;
  late final ResumenCalificaciones calificacionesDelOperador;

  static const clienteNombre = 'Hugo Antelo Suárez';

  /// Id de la cuenta demo del cliente: de él sale su avatar.
  static const clienteId = 'demo-cliente-1';
  static const clienteEmpresa = 'Agropecuaria Los Tajibos';
  static const operadorNombre = 'Rodrigo Sandoval Justiniano';

  /// Proveedor que usa la sesión demo del operador.
  Proveedor get operadorDemo => proveedores.first;

  Proveedor proveedorPorId(String id) =>
      proveedores.firstWhere((p) => p.id == id);

  Lote loteDemoPorId(String id) => lotes.firstWhere((l) => l.id == id);

  void _construir(DateTime ahora) {
    DateTime hace(Duration d) => ahora.subtract(d);

    lotes = [
      Lote(
        id: 'lote-soya-norte',
        nombre: 'Soya Norte',
        ubicacion: 'Cuatro Cañadas · Ñuflo de Chávez, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0711',
          municipio: 'Cuatro Cañadas',
        ),
        cultivo: 'Soya',
        hectareas: _d('120.0'),
        fotos: const [
          FotoTerreno(
            id: 1,
            url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
            descripcion: 'Borde norte',
          ),
          FotoTerreno(id: 2, url: 'assets/imagenes/fondo_dron_sobre_agua.jpg'),
        ],
        poligono: _parcela(
          -17.1830,
          -62.5560,
          nsM: 1000,
          eoM: 1200,
          giroGrados: 6,
        ),
      ),
      Lote(
        id: 'lote-maiz-sur',
        nombre: 'La Curva',
        ubicacion: 'San Julián · Ñuflo de Chávez, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0711',
          municipio: 'San Julián',
        ),
        cultivo: 'Maíz',
        hectareas: _d('85.5'),
        poligono: _parcela(
          -16.9110,
          -62.6180,
          nsM: 780,
          eoM: 1100,
          giroGrados: -9,
        ),
      ),
      Lote(
        id: 'lote-girasol',
        nombre: 'Girasol El Palmar',
        ubicacion: 'Pailón · Chiquitos, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0705',
          municipio: 'Pailón',
        ),
        cultivo: 'Girasol',
        hectareas: _d('64.0'),
        poligono: _parcela(
          -17.6590,
          -62.7290,
          nsM: 640,
          eoM: 1000,
          giroGrados: 14,
        ),
      ),
      Lote(
        id: 'lote-trigo',
        nombre: 'Trigo Okinawa',
        ubicacion: 'Colonia Okinawa · Warnes, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0702',
          municipio: 'Colonia Okinawa',
        ),
        cultivo: 'Trigo',
        hectareas: _d('210.0'),
        poligono: _parcela(
          -17.2040,
          -62.8530,
          nsM: 1400,
          eoM: 1500,
          giroGrados: -4,
        ),
      ),
      Lote(
        id: 'lote-sorgo',
        nombre: 'Sorgo Tres Cruces',
        ubicacion: 'San Julián · Ñuflo de Chávez, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0711',
          municipio: 'San Julián',
        ),
        cultivo: 'Sorgo',
        hectareas: _d('48.5'),
        poligono: _parcela(
          -16.8870,
          -62.6420,
          nsM: 520,
          eoM: 930,
          giroGrados: 3,
        ),
      ),
      Lote(
        id: 'lote-tajibos',
        nombre: 'Los Tajibos',
        ubicacion: 'Cuatro Cañadas · Ñuflo de Chávez, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0711',
          municipio: 'Cuatro Cañadas',
        ),
        cultivo: 'Soya',
        hectareas: _d('150.0'),
        poligono: _parcela(
          -17.2210,
          -62.5120,
          nsM: 1100,
          eoM: 1360,
          giroGrados: -7,
        ),
      ),
      Lote(
        id: 'lote-pozo-azul',
        nombre: 'Pozo Azul',
        ubicacion: 'Pailón · Chiquitos, Santa Cruz',
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0705',
          municipio: 'Pailón',
        ),
        cultivo: 'Maíz',
        hectareas: _d('96.0'),
        poligono: _parcela(
          -17.6230,
          -62.7710,
          nsM: 860,
          eoM: 1120,
          giroGrados: 9,
        ),
      ),
    ];

    final resenasRodrigo = [
      Resena(
        autor: 'Agropecuaria Los Tajibos',
        puntaje: 5,
        fecha: hace(const Duration(days: 6)),
        comentario:
            'Llegó puntual y la cobertura fue pareja. Sin deriva en el borde.',
      ),
      Resena(
        autor: 'Hacienda San Rafael',
        puntaje: 5,
        fecha: hace(const Duration(days: 19)),
        comentario: 'Muy profesional con el equipo y con la mezcla.',
      ),
      Resena(
        autor: 'Familia Roca Vaca',
        puntaje: 4,
        fecha: hace(const Duration(days: 41)),
        comentario: 'Buen trabajo, se atrasó un día por la lluvia.',
      ),
      Resena(
        autor: 'Cooperativa Pailón Verde',
        puntaje: 5,
        fecha: hace(const Duration(days: 63)),
      ),
    ];

    drones = [
      Dron(
        id: 'dron-agras-t50',
        matricula: 'AGR-T50-014',
        modelo: 'DJI Agras T50',
        capacidadLitros: _d('40'),
        estado: EstadoDron.disponible,
        propiedad: PropiedadDron.agrocom,
        ciclosBateria: 212,
        cicloMaximoBateria: 400,
      ),
      Dron(
        id: 'dron-agras-t40',
        matricula: 'AGR-T40-007',
        modelo: 'DJI Agras T40',
        capacidadLitros: _d('40'),
        estado: EstadoDron.enServicio,
        propiedad: PropiedadDron.agrocom,
        ciclosBateria: 318,
        cicloMaximoBateria: 400,
      ),
      Dron(
        id: 'dron-agras-t25',
        matricula: 'TER-T25-031',
        modelo: 'DJI Agras T25',
        capacidadLitros: _d('20'),
        estado: EstadoDron.mantenimiento,
        propiedad: PropiedadDron.tercero,
        ciclosBateria: 96,
        cicloMaximoBateria: 400,
      ),
    ];

    proveedores = [
      Proveedor(
        id: 'prov-rodrigo',
        nombre: operadorNombre,
        tipo: TipoProveedor.propioAgrocom,
        calificacion: 4.8,
        serviciosCompletados: 142,
        drones: [drones[0], drones[1]],
        resenas: resenasRodrigo,
        documentos: [
          const DocumentoProveedor(
            nombre: 'Selfie',
            descripcion:
                'Toma una foto de tu rostro, con buena luz y sin lentes oscuros.',
            estado: EstadoDocumento.vigente,
          ),
          const DocumentoProveedor(
            nombre: 'Cédula de identidad, anverso',
            descripcion:
                'Foto del frente de tu cédula, legible y sin reflejos.',
            estado: EstadoDocumento.vigente,
          ),
          const DocumentoProveedor(
            nombre: 'Cédula de identidad, reverso',
            descripcion: 'Foto del dorso de tu cédula, legible y sin reflejos.',
            estado: EstadoDocumento.vigente,
          ),
        ],
      ),
      Proveedor(
        id: 'prov-marcelo',
        nombre: 'Marcelo Roca Vaca',
        tipo: TipoProveedor.independiente,
        calificacion: 4.7,
        serviciosCompletados: 88,
        drones: [drones[2]],
      ),
      Proveedor(
        id: 'prov-fernando',
        nombre: 'Fernando Parada Añez',
        tipo: TipoProveedor.duenoDeDrones,
        calificacion: 4.5,
        serviciosCompletados: 61,
      ),
      Proveedor(
        id: 'prov-daniela',
        nombre: 'Daniela Egüez Rojas',
        tipo: TipoProveedor.independiente,
        calificacion: 4.9,
        serviciosCompletados: 203,
      ),
    ];

    final rodrigo = proveedores[0];

    servicios = [
      // En ejecución ahora mismo: el que el cliente sigue en vivo.
      Servicio(
        id: 'srv-1042',
        lote: lotes[0],
        producto: 'Glifosato 480 SL + coadyuvante',
        dosisLitrosPorHectarea: _d('2.4'),
        hectareasDeclaradas: _d('120.0'),
        hectareasCubiertas: _d('46.8'),
        fechaDeseada: ahora,
        estado: EstadoServicio.enEjecucion,
        precio: _d('10800.00'),
        solicitadoEn: hace(const Duration(days: 2)),
        proveedor: rodrigo,
        dron: drones[1],
        clienteNombre: clienteNombre,
        etaMinutos: 74,
      ),
      // Con proveedor asignado, aún sin empezar.
      Servicio(
        id: 'srv-1046',
        lote: lotes[3],
        producto: 'Fungicida triazol + estrobilurina',
        dosisLitrosPorHectarea: _d('0.8'),
        hectareasDeclaradas: _d('210.0'),
        hectareasCubiertas: _d('0'),
        fechaDeseada: ahora.add(const Duration(days: 2)),
        estado: EstadoServicio.asignado,
        precio: _d('19950.00'),
        solicitadoEn: hace(const Duration(hours: 20)),
        proveedor: proveedores[3],
        clienteNombre: clienteNombre,
        etaMinutos: 2880,
      ),
      // Recién solicitado: el motor lo ofrece primero a la flota de Agrocom.
      Servicio(
        id: 'srv-1047',
        lote: lotes[4],
        producto: 'Fertilizante foliar',
        dosisLitrosPorHectarea: _d('3.0'),
        hectareasDeclaradas: _d('48.5'),
        hectareasCubiertas: _d('0'),
        fechaDeseada: ahora.add(const Duration(days: 4)),
        estado: EstadoServicio.buscandoProveedor,
        precio: _d('4365.00'),
        solicitadoEn: hace(const Duration(minutes: 6)),
        clienteNombre: clienteNombre,
      ),
      Servicio(
        id: 'srv-1039',
        lote: lotes[1],
        producto: 'Fungicida triazol + estrobilurina',
        dosisLitrosPorHectarea: _d('0.8'),
        hectareasDeclaradas: _d('85.5'),
        hectareasCubiertas: _d('85.5'),
        fechaDeseada: hace(const Duration(days: 9)),
        estado: EstadoServicio.completado,
        precio: _d('8122.50'),
        solicitadoEn: hace(const Duration(days: 14)),
        proveedor: rodrigo,
        dron: drones[0],
        puntajeDelCliente: 5,
        puntajeDelProveedor: 5,
        clienteNombre: clienteNombre,
      ),
      Servicio(
        id: 'srv-1031',
        lote: lotes[2],
        producto: 'Insecticida piretroide',
        dosisLitrosPorHectarea: _d('0.5'),
        hectareasDeclaradas: _d('64.0'),
        hectareasCubiertas: _d('64.0'),
        fechaDeseada: hace(const Duration(days: 27)),
        estado: EstadoServicio.completado,
        precio: _d('6080.00'),
        solicitadoEn: hace(const Duration(days: 31)),
        proveedor: proveedores[3],
        puntajeDelCliente: 4,
        puntajeDelProveedor: 5,
        clienteNombre: clienteNombre,
      ),
      // Completado y aún sin calificar: invita a calificar.
      Servicio(
        id: 'srv-1036',
        lote: lotes[3],
        producto: 'Herbicida de preemergencia',
        dosisLitrosPorHectarea: _d('1.2'),
        hectareasDeclaradas: _d('210.0'),
        hectareasCubiertas: _d('210.0'),
        fechaDeseada: hace(const Duration(days: 4)),
        estado: EstadoServicio.completado,
        precio: _d('19950.00'),
        solicitadoEn: hace(const Duration(days: 8)),
        proveedor: proveedores[1],
        clienteNombre: clienteNombre,
      ),
      Servicio(
        id: 'srv-1020',
        lote: lotes[4],
        producto: 'Fertilizante foliar',
        dosisLitrosPorHectarea: _d('3.0'),
        hectareasDeclaradas: _d('48.5'),
        hectareasCubiertas: _d('0'),
        fechaDeseada: hace(const Duration(days: 52)),
        estado: EstadoServicio.cancelado,
        precio: _d('4607.50'),
        solicitadoEn: hace(const Duration(days: 55)),
        clienteNombre: clienteNombre,
      ),
    ];

    const meses = ['Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov'];
    const valores = ['410.5', '520.0', '688.5', '735.0', '612.5', '478.0'];
    hectareasMensuales = [
      for (var i = 0; i < meses.length; i++)
        HectareasMensuales(etiqueta: meses[i], hectareas: _d(valores[i])),
    ];

    metricasOperador = MetricasProveedor(
      serviciosCompletados: rodrigo.serviciosCompletados,
      hectareasAtendidas: _d('11846.5'),
      tasaAceptacion: 92,
      tasaCancelacion: 2,
    );

    calificacionesDelOperador = ResumenCalificaciones(
      promedio: rodrigo.calificacion,
      total: 128,
      porPuntaje: const {5: 108, 4: 15, 3: 4, 2: 1, 1: 0},
      recientes: [
        for (var i = 0; i < resenasRodrigo.length; i++)
          CalificacionRecibida(
            servicioId: 'srv-res-$i',
            autor: resenasRodrigo[i].autor,
            puntaje: resenasRodrigo[i].puntaje,
            fecha: resenasRodrigo[i].fecha,
            comentario: resenasRodrigo[i].comentario,
          ),
      ],
    );

    calificacionesDelCliente = [
      CalificacionRecibida(
        servicioId: 'srv-1039',
        autor: 'Rodrigo Sandoval',
        puntaje: 5,
        fecha: hace(const Duration(days: 9)),
        comentario: 'Lote bien señalizado y acceso fácil para la camioneta.',
      ),
      CalificacionRecibida(
        servicioId: 'srv-1031',
        autor: 'Fumigaciones Pampa Verde',
        puntaje: 5,
        fecha: hace(const Duration(days: 27)),
      ),
      CalificacionRecibida(
        servicioId: 'srv-1024',
        autor: 'Jorge Suárez Ribera',
        puntaje: 4,
        fecha: hace(const Duration(days: 44)),
        comentario: 'Buen trato. El agua para la mezcla tardó un poco.',
      ),
      CalificacionRecibida(
        servicioId: 'srv-1017',
        autor: 'DronSur Servicios Agrícolas',
        puntaje: 5,
        fecha: hace(const Duration(days: 61)),
        comentario: 'Pago puntual y el lote tal como lo describió.',
      ),
      CalificacionRecibida(
        servicioId: 'srv-1009',
        autor: 'Ana Lucía Gutiérrez',
        puntaje: 3,
        fecha: hace(const Duration(days: 85)),
        comentario: 'Cambió la hora de inicio dos veces.',
      ),
      CalificacionRecibida(
        servicioId: 'srv-1002',
        autor: 'Rodrigo Sandoval',
        puntaje: 5,
        fecha: hace(const Duration(days: 112)),
      ),
    ];
  }

  /// Ofertas de ejemplo para la bandeja del operador, con ventana respecto de
  /// [ahora]. La primera es de la flota propia de Agrocom.
  List<Oferta> ofertasIniciales() {
    final t = ahora;
    return [
      Oferta(
        id: 'of-1',
        lote: lotes[3],
        producto: 'Herbicida de preemergencia',
        pago: _d('1890.00'),
        distanciaKm: _d('14.2'),
        ventana: const Duration(minutes: 3),
        recibidaEn: t,
        fechaServicio: t.add(const Duration(days: 1)),
        esDeAgrocom: true,
      ),
      Oferta(
        id: 'of-2',
        lote: lotes[4],
        producto: 'Fertilizante foliar',
        pago: _d('690.50'),
        distanciaKm: _d('31.7'),
        ventana: const Duration(minutes: 10),
        recibidaEn: t.subtract(const Duration(minutes: 2)),
        fechaServicio: t.add(const Duration(days: 2)),
      ),
      Oferta(
        id: 'of-3',
        lote: lotes[2],
        producto: 'Insecticida piretroide',
        pago: _d('920.00'),
        distanciaKm: _d('48.9'),
        ventana: const Duration(minutes: 15),
        recibidaEn: t.subtract(const Duration(minutes: 5)),
        fechaServicio: t.add(const Duration(days: 3)),
      ),
    ];
  }
}
