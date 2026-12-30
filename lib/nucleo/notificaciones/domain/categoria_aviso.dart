import 'canal_aviso.dart';

/// Qué tan fuerte suena una categoría: define la importancia del canal de
/// Android que la lleva.
enum ImportanciaAviso { maxima, alta, normal }

/// Las categorías de aviso del servidor (ADR 0072 de `agroya-web`): cada tipo
/// de aviso pertenece a una sola, y cada una tiene su canal de Android, su
/// sonido y su categoría de iOS (el mismo [id]). Es el contrato estable con la
/// API: el [canalAndroid] lleva versión porque Android no deja cambiar el
/// sonido de un canal ya creado, y un cambio de sonido exige un id nuevo.
///
/// No confundir con [CanalAviso], las cuatro familias viejas que filtran la
/// bandeja y las preferencias de horario de este teléfono.
enum CategoriaAviso {
  /// Solicitudes nuevas del operador: la alarma.
  nuevasSolicitudes(
    id: 'nuevas_solicitudes',
    canalAndroid: 'nuevas_solicitudes_v2',
    sonido: 'agroya_nueva_solicitud',
    importancia: ImportanciaAviso.maxima,
    alarma: true,
    soloOperador: true,
  ),
  ofertasRecibidas(
    id: 'ofertas_recibidas',
    canalAndroid: 'ofertas_v2',
    sonido: 'agroya_oferta',
    importancia: ImportanciaAviso.alta,
  ),
  estadoDeMisOfertas(
    id: 'estado_de_mis_ofertas',
    canalAndroid: 'estado_de_mis_ofertas_v1',
    importancia: ImportanciaAviso.alta,
  ),
  cambiosDeSolicitud(
    id: 'cambios_de_solicitud',
    canalAndroid: 'cambios_de_solicitud_v1',
    importancia: ImportanciaAviso.normal,
    soloOperador: true,
  ),
  adjudicacion(
    id: 'adjudicacion',
    canalAndroid: 'adjudicacion_v1',
    sonido: 'agroya_oferta',
    importancia: ImportanciaAviso.alta,
  ),
  cancelaciones(
    id: 'cancelaciones',
    canalAndroid: 'cancelaciones_v1',
    sonido: 'agroya_rescision',
    importancia: ImportanciaAviso.alta,
  ),
  rescisiones(
    id: 'rescisiones',
    canalAndroid: 'rescisiones_v1',
    sonido: 'agroya_rescision',
    importancia: ImportanciaAviso.alta,
  ),
  mensajes(
    id: 'mensajes',
    canalAndroid: 'mensajes_v2',
    sonido: 'agroya_mensaje',
    importancia: ImportanciaAviso.alta,
  ),
  trabajo(
    id: 'trabajo',
    canalAndroid: 'trabajo_v1',
    importancia: ImportanciaAviso.normal,
  ),

  /// Crítica: el interruptor general no la calla.
  cuenta(
    id: 'cuenta',
    canalAndroid: 'cuenta',
    importancia: ImportanciaAviso.normal,
    critica: true,
  ),
  soporte(
    id: 'soporte',
    canalAndroid: 'soporte_v1',
    importancia: ImportanciaAviso.normal,
  );

  const CategoriaAviso({
    required this.id,
    required this.canalAndroid,
    required this.importancia,
    this.sonido,
    this.alarma = false,
    this.soloOperador = false,
    this.critica = false,
  });

  /// Id estable de la categoría: `data.categoria` del push, la categoría de
  /// iOS y la clave de `GET/PUT /api/preferencias/avisos`.
  final String id;

  /// Id del canal de Android, con versión cuando cambió el sonido.
  final String canalAndroid;

  /// Nombre del recurso de sonido (`res/raw` en Android; con `.caf` en iOS) o
  /// `null` para el sonido por defecto del sistema.
  final String? sonido;
  final ImportanciaAviso importancia;

  /// Suena como alarma: sonido largo, atributos de uso «alarma» y, con la
  /// app viva, pantalla completa.
  final bool alarma;
  final bool soloOperador;

  /// El interruptor general no la calla (aprobación, suspensión, documentos).
  final bool critica;

  /// Nombre del archivo de sonido de iOS, o `default`.
  String? get sonidoIos => sonido == null ? null : '$sonido.caf';

  /// Canales de Android que existieron antes de este catálogo (sin versión) y
  /// que la app borra al iniciar. `cuenta` sigue vigente.
  static const canalesAndroidViejos = [
    'nuevas_solicitudes',
    'ofertas',
    'mensajes',
  ];

  /// Las categorías que ofrece una app (el cliente no recibe solicitudes
  /// nuevas ni cambios de solicitud).
  static List<CategoriaAviso> deApp({required bool operador}) => [
    for (final c in values)
      if (operador || !c.soloOperador) c,
  ];

  /// Categoría por su id; `null` si la app no la conoce (una categoría que el
  /// servidor agregue después).
  static CategoriaAviso? deId(String? id) {
    if (id == null) return null;
    for (final c in values) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// La categoría de un tipo de aviso del servidor. Un tipo que la app no
  /// conoce cae en [cuenta]: se muestra, nunca se pierde.
  static CategoriaAviso deTipo(String tipo) => switch (tipo) {
    'nueva_solicitud_abierta' => nuevasSolicitudes,
    'oferta_recibida' ||
    'oferta_creada' ||
    'operador_no_disponible' => ofertasRecibidas,
    'oferta_rechazada' ||
    'oferta_retirada_por_autor' ||
    'oferta_no_adjudicada' ||
    'oferta_vencida' ||
    'oferta_retirada' => estadoDeMisOfertas,
    'precio_cambiado' ||
    'solicitud_editada' ||
    'solicitud_reabierta' => cambiosDeSolicitud,
    'solicitud_adjudicada' ||
    'solicitud_asignada' ||
    'solicitud_reasignada' => adjudicacion,
    'solicitud_cancelada' || 'solicitud_sin_proveedor' => cancelaciones,
    'solicitud_rescindida' ||
    'solicitud_republicada' ||
    'rescision_mutua_propuesta' ||
    'rescision_mutua_resuelta' ||
    'penalizacion_resuelta' => rescisiones,
    'mensaje_nuevo' => mensajes,
    'trabajo_iniciado' ||
    'avance_registrado' ||
    'inicio_vencido' ||
    'solicitud_finalizada' ||
    'calificacion_registrada' => trabajo,
    'ticket_respondido' ||
    'ticket_creado' ||
    'ticket_con_respuesta' ||
    'reclamo_respondido' ||
    'reporte_revisado' => soporte,
    final t when t.startsWith('reprogramacion_') => trabajo,
    _ => cuenta,
  };

  /// Si [tipo] es de un tipo que la app conoce (y no cae en [cuenta] por
  /// descarte).
  static bool conoceElTipo(String tipo) =>
      deTipo(tipo) != cuenta ||
      tipo.startsWith('sujeto_') ||
      tipo.startsWith('documento_') ||
      tipo.startsWith('restriccion_') ||
      tipo == 'dron_principal_cambiado' ||
      tipo == 'reincidencia_aviso';

  /// La categoría de un push, con compatibilidad hacia atrás: manda
  /// `data.categoria`; sin ella, el `tipo` del aviso si la app lo conoce (es
  /// más preciso que el canal); y si no, la categoría por defecto del
  /// `data.canal` viejo (`nuevas_solicitudes`, `ofertas`, `mensajes` o
  /// `cuenta`). Sin nada de eso, cae en [cuenta].
  static CategoriaAviso deDatos(Map<String, dynamic> datos) {
    final nueva = deId(datos['categoria']?.toString());
    if (nueva != null) return nueva;
    final tipo = datos['tipo']?.toString() ?? '';
    if (tipo.isNotEmpty && conoceElTipo(tipo)) return deTipo(tipo);
    return switch (CanalAviso.deCodigo(datos['canal']?.toString() ?? '')) {
      CanalAviso.nuevasSolicitudes => nuevasSolicitudes,
      CanalAviso.ofertas => ofertasRecibidas,
      CanalAviso.mensajes => mensajes,
      CanalAviso.cuenta || null => cuenta,
    };
  }
}
