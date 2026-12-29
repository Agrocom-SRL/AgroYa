import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/avatar_cuenta_propia.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/saludo_por_hora.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/operador/dron/presentation/aviso_fotos_dron.dart';
import 'package:agroya/operador/negociacion/presentation/mercado_en_espera.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/refresco_por_bus.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/lista_solicitudes_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';

/// El inicio del operador (pestaña «Solicitudes»): el mapa de solicitudes abiertas a
/// pantalla completa, a sangre por detrás de la barra de estado, con un pin
/// de precio por solicitud. Como en Apple Maps, encima flotan controles
/// chicos y translúcidos (44 visibles, con el área de toque de guantes
/// alrededor): bajo la barra de estado, la pastilla de disponibilidad y la
/// campana; a la derecha, «Ver el mapa en pantalla completa» y, abajo a la
/// derecha sobre la hoja, el botón flotante «Usar mi ubicación». No hay
/// botones de zoom: se pellizca
/// (con lector de pantalla aparecen en la cápsula). Las solicitudes se leen
/// en la hoja translúcida de tres alturas (mínima, media y completa), con la
/// búsqueda en una cápsula rellena y los filtros como chips arriba de las
/// tarjetas.
///
/// Tocar un pin resalta su tarjeta, sube la hoja hasta ella y muestra al pie
/// la acción principal («Ver y ofertar»); tocar una tarjeta abre el detalle,
/// donde se oferta. El ámbar del inicio queda para tres cosas: los pines y
/// las pastillas de lo urgente o que vence hoy, el contador de la campana y
/// esa acción principal.
///
/// El mercado es en línea: es una competencia entre operadores y sin red no hay
/// nada que ver ni que ofertar (ADR 0016).
class MapaSolicitudesPantalla extends StatelessWidget {
  const MapaSolicitudesPantalla({
    this.reloj,
    this.alVerPerfil,
    this.estadoCuenta,
    this.avisoAlarma,
    super.key,
  });

  /// Los permisos que le faltan a la alarma (`AvisoPermisosAlarma`), en la
  /// hoja bajo el mapa; nulo con la cuenta sin aprobar, que no recibe
  /// solicitudes.
  final Widget? avisoAlarma;

  /// Lo que el servidor dice de la cuenta (en espera, documentos); nulo en
  /// pruebas mínimas.
  final EstadoCuentaCubit? estadoCuenta;

  /// Abre el perfil del operador (toque en el avatar del saludo); sin él, el
  /// avatar es solo decorativo.
  final VoidCallback? alVerPerfil;

  /// Reloj para decidir qué vence hoy; por defecto, el del dispositivo.
  final DateTime Function()? reloj;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => MapaSolicitudesCubit(
            context.read<MercadoRepositorio>(),
            avisador: context.read<DependenciasNegociacion>().avisador,
          )..cargar(),
        ),
        BlocProvider(
          create: (context) => DisponibilidadCubit(
            context.read<CuentaProveedorRepositorio>(),
            null,
            l10n,
          )..cargar(),
        ),
      ],
      child: Builder(
        builder: (context) => RefrescoPorBus(
          alRefrescar: context.read<MapaSolicitudesCubit>().refrescar,
          child: MapaSolicitudesVista(
            reloj: reloj,
            alVerPerfil: alVerPerfil,
            estadoCuenta: estadoCuenta,
            avisoAlarma: avisoAlarma,
          ),
        ),
      ),
    );
  }
}

class MapaSolicitudesVista extends StatefulWidget {
  const MapaSolicitudesVista({
    this.reloj,
    this.alVerPerfil,
    this.estadoCuenta,
    this.avisoAlarma,
    super.key,
  });

  final Widget? avisoAlarma;
  final EstadoCuentaCubit? estadoCuenta;
  final DateTime Function()? reloj;
  final VoidCallback? alVerPerfil;

  @override
  State<MapaSolicitudesVista> createState() => _MapaSolicitudesVistaState();
}

class _MapaSolicitudesVistaState extends State<MapaSolicitudesVista> {
  final _consulta = TextEditingController();
  bool _soloHoy = false;

  /// Los demás cultivos (grupo `cultivo` del catálogo, sin Soya ni Maíz) que
  /// trajeron las solicitudes cargadas, por nombre en minúsculas. Se acumulan
  /// para que el chip elegido no desaparezca al filtrar.
  final _otrosCultivos = <String, String>{};

  /// Los chips «demás cultivos», en orden alfabético; incluye el elegido.
  List<String> _demasCultivos(MapaSolicitudesEstado estado) {
    for (final s in estado.solicitudes) {
      final c = s.cultivo?.trim();
      if (c == null || c.isEmpty || CultivoFiltro.esFijo(c)) continue;
      if (s.categoriaCultivo != CultivoFiltro.categoriaCultivo) continue;
      _otrosCultivos.putIfAbsent(c.toLowerCase(), () => c);
    }
    final elegido = estado.filtros.cultivo?.trim();
    if (elegido != null &&
        elegido.isNotEmpty &&
        !CultivoFiltro.esFijo(elegido)) {
      _otrosCultivos.putIfAbsent(elegido.toLowerCase(), () => elegido);
    }
    final nombres = _otrosCultivos.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return nombres;
  }

  /// Dónde está el operador, solo si lo pidió con «Usar mi ubicación». Vive en
  /// memoria de la pantalla: no se guarda ni se envía.
  GeoPunto? _miUbicacion;

  DateTime get _ahora => (widget.reloj ?? DateTime.now)();

  @override
  void dispose() {
    _consulta.dispose();
    super.dispose();
  }

  /// Lo que se ve: lo cargado, acotado por la búsqueda y «Vence hoy».
  /// «Urgente» lo filtra el servidor (`urgente=1`), como las hectáreas.
  List<SolicitudAbierta> _visibles(List<SolicitudAbierta> todas) {
    final q = _consulta.text.trim().toLowerCase();
    final ahora = _ahora;
    return [
      for (final s in todas)
        if ((!_soloHoy || venceHoy(s, ahora)) &&
            (q.isEmpty ||
                [
                  s.lugar,
                  s.cultivo,
                  s.macrorregion?.etiqueta,
                ].any((t) => t != null && t.toLowerCase().contains(q))))
          s,
    ];
  }

  Future<void> _abrirDetalle(SolicitudAbierta s) async {
    final cubit = context.read<MapaSolicitudesCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SolicitudAbiertaPantalla(solicitud: s, reloj: widget.reloj),
      ),
    );
    if (mounted) await cubit.cargar();
  }

  /// Las etiquetas de los filtros rápidos activos, en el orden de la franja:
  /// el estado vacío las nombra.
  List<String> _filtrosActivos(FiltrosMapa f, AppLocalizations l10n) => [
    if (f.urgente) l10n.operadorMercadoFiltroUrgente,
    for (final t in _TramoHectareas.values)
      if (t.esDe(f)) t.etiqueta(l10n),
    for (final c in CultivoFiltro.values)
      if (c.esDe(f)) _etiquetaCultivo(c, l10n),
    if (f.cultivo != null && !CultivoFiltro.esFijo(f.cultivo!))
      ?cultivoVisible(f.cultivo),
    if (_soloHoy) l10n.proveedorNegociacionVenceHoy,
    if (f.macrorregion != null) f.macrorregion!.etiqueta,
  ];

  /// «Todos» / «Ver todas»: quita los filtros rápidos y la búsqueda.
  void _verTodas() {
    setState(() {
      _soloHoy = false;
      _consulta.clear();
    });
    final cubit = context.read<MapaSolicitudesCubit>();
    if (cubit.state.filtros.hayFiltros) {
      cubit.aplicarFiltros(FiltrosMapa(orden: cubit.state.filtros.orden));
    }
  }

  /// La búsqueda y los filtros rápidos, arriba de las tarjetas de la hoja:
  /// así el mapa queda limpio.
  Widget _filtros(MapaSolicitudesEstado estado) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Busqueda(controlador: _consulta, alCambiar: () => setState(() {})),
      const SizedBox(height: EspaciadoCampo.s),
      _FranjaFiltros(
        filtros: estado.filtros,
        soloHoy: _soloHoy,
        alCambiarHoy: () => setState(() => _soloHoy = !_soloHoy),
        alCambiarFiltros: context.read<MapaSolicitudesCubit>().aplicarFiltros,
        alVerTodos: _verTodas,
        demasCultivos: _demasCultivos(estado),
      ),
    ],
  );

  /// Lo que pasa con la cuenta, primero en la hoja bajo el mapa: así no le
  /// quita alto al mapa ni empuja el saludo y los controles.
  Widget? _avisoDeCuenta(EstadoCuenta servidor) {
    if (!servidor.conAviso && !servidor.faltanFotosDelDron) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (servidor.conAviso)
          AvisoEstadoCuenta(
            estado: servidor,
            paraOperador: true,
            alVolver: widget.estadoCuenta?.cargar,
          ),
        if (servidor.conAviso && servidor.faltanFotosDelDron)
          const SizedBox(height: EspaciadoCampo.m),
        if (servidor.faltanFotosDelDron)
          AvisoFotosDron(
            estado: servidor,
            alVolver: widget.estadoCuenta?.cargar,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    // El mapa llega a sangre bajo la barra de estado: sus íconos van oscuros
    // sobre el mapa claro y claros sobre el oscuro de campo.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: paleta.brillo == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ConEstadoCuentaMercado(
        cubit: widget.estadoCuenta,
        builder: (context, servidor) =>
            BlocBuilder<MapaSolicitudesCubit, MapaSolicitudesEstado>(
              builder: (context, estado) {
                // La cuenta en espera no ve solicitudes nuevas: el motivo y el
                // acceso a los documentos van en lugar de la lista. La cuenta
                // en revisión sí las ve (`ve_solicitudes`, ADR 0058).
                final espera = esperaDelMercado(servidor, estado);
                if (espera != null) {
                  return MercadoEnEspera(
                    estado: espera,
                    alVolver: widget.estadoCuenta?.cargar,
                  );
                }
                final sinRed = estado.estado == EstadoMapa.sinRed;
                return ColoredBox(
                  color: paleta.fondo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sinRed)
                        BannerSinSenalCampo(
                          mensaje:
                              l10n.proveedorNegociacionLasSolicitudesLasOfertas,
                        ),
                      Expanded(
                        // Bajo el banner de red, la barra de estado ya está cubierta.
                        child: MediaQuery.removePadding(
                          context: context,
                          removeTop: sinRed,
                          child: _MapaConLista(
                            key: const ValueKey('mercado-mapa'),
                            estado: estado,
                            visibles: _visibles(estado.solicitudes),
                            ahora: _ahora,
                            aviso: _avisoDeCuenta(servidor),
                            avisoAlarma: widget.avisoAlarma,
                            filtros: _filtros(estado),
                            filtrosActivos: _filtrosActivos(
                              estado.filtros,
                              l10n,
                            ),
                            filtrado:
                                estado.filtros.hayFiltros ||
                                _soloHoy ||
                                _consulta.text.trim().isNotEmpty,
                            alVerTodas: _verTodas,
                            saludo: _Saludo(
                              ahora: _ahora,
                              alVerPerfil: widget.alVerPerfil,
                            ),
                            miUbicacion: _miUbicacion,
                            alUbicar: (p) => setState(() => _miUbicacion = p),
                            alAbrir: _abrirDetalle,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }
}

/// El mapa con un pin de precio por solicitud y las tarjetas en la hoja de
/// tres alturas. Tocar un pin resalta su tarjeta, lleva la hoja hasta ella y
/// muestra al pie la acción principal; tocar la tarjeta abre el detalle.
class _MapaConLista extends StatefulWidget {
  const _MapaConLista({
    required this.estado,
    required this.visibles,
    required this.ahora,
    required this.miUbicacion,
    required this.alUbicar,
    required this.alAbrir,
    this.aviso,
    this.avisoAlarma,
    this.filtros,
    this.filtrosActivos = const [],
    this.filtrado = false,
    this.alVerTodas,
    this.saludo,
    super.key,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final GeoPunto? miUbicacion;
  final ValueChanged<GeoPunto> alUbicar;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// El aviso de la cuenta, antes de los filtros.
  final Widget? aviso;

  /// Los permisos de la alarma, tras el aviso de la cuenta; trae su espacio.
  final Widget? avisoAlarma;

  /// Búsqueda y filtros arriba de las tarjetas.
  final Widget? filtros;

  /// Etiquetas de los filtros rápidos activos y cómo quitarlos, para el
  /// estado vacío.
  final List<String> filtrosActivos;

  /// Si hay filtros o búsqueda acotando la lista: con la lista vacía el
  /// encabezado dice «0 solicitudes con estos filtros» y no que no hay
  /// solicitudes abiertas; con resultados sigue contando las abiertas.
  final bool filtrado;
  final VoidCallback? alVerTodas;

  /// Saludo por hora sobre el mapa.
  final Widget? saludo;

  @override
  State<_MapaConLista> createState() => _MapaConListaState();
}

class _MapaConListaState extends State<_MapaConLista> {
  final _hoja = ControladorMapaConHojaCampo();
  final _claves = <int, GlobalKey>{};

  GlobalKey _clave(int id) => _claves.putIfAbsent(id, GlobalKey.new);

  @override
  void dispose() {
    _hoja.dispose();
    super.dispose();
  }

  /// Varias solicitudes del mismo lugar comparten pin: una hoja las lista
  /// todas y la elegida se abre como si se hubiera tocado su pin.
  Future<void> _elegirDeGrupo(
    BuildContext context,
    List<SolicitudAbierta> grupo,
  ) async {
    final cubit = context.read<MapaSolicitudesCubit>();
    final s = await mostrarHojaInferiorCampo<SolicitudAbierta>(
      context: context,
      builder: (hoja) => ListaSolicitudesDelLugar(
        solicitudes: grupo,
        ahora: widget.ahora,
        alElegir: (s) => Navigator.of(hoja).pop(s),
      ),
    );
    if (s == null) return;
    cubit.seleccionar(s.id);
    _hoja.mostrar(_clave(s.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<MapaSolicitudesCubit>();
    final estado = widget.estado;
    final lado = ladoTactilOperador(context);
    final listo = estado.estado == EstadoMapa.listo;
    final elegida = [
      for (final s in widget.visibles)
        if (s.id == estado.seleccionada) s,
    ].firstOrNull;
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: widget.filtrado && widget.visibles.isEmpty
          ? l10n.operadorMercadoConFiltros(widget.visibles.length)
          : l10n.operadorMercadoAbiertas(widget.visibles.length),
      // Como Apple Maps: controles chicos y translúcidos (el área de toque
      // sigue siendo la del operador) y tres alturas de hoja, la mínima con el
      // mapa casi entero a la vista.
      compacto: true,
      ladoControles: lado,
      // Arriba, bajo la barra de estado: el avatar, el saludo sin fondo y la
      // campana a su altura, a la derecha; debajo, la disponibilidad.
      superior: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.saludo ??
              const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: CampanaMercado(),
              ),
          const SizedBox(height: EspaciadoCampo.s),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: PastillaDisponibilidad(),
          ),
        ],
      ),
      // Debajo, a la derecha, «Ampliar mapa» (baja la hoja a su mínimo).
      // Sin zoom: se pellizca (con lector de pantalla, el zoom aparece en la
      // misma cápsula). Abajo a la derecha, sobre la hoja, «Usar mi
      // ubicación».
      ampliable: true,
      conMiUbicacion: true,
      zoomMiUbicacion: 11,
      alUbicar: widget.alUbicar,
      mapa: _ConVeloSuperior(
        alto: widget.saludo == null
            ? 0
            : MediaQuery.paddingOf(context).top +
                  lado +
                  _Saludo.alto(context) +
                  EspaciadoCampo.xl,
        child: MapaSolicitudes(
          solicitudes: widget.visibles,
          seleccionada: estado.seleccionada,
          ahora: widget.ahora,
          miUbicacion: widget.miUbicacion,
          // La esquina redondeada de la hoja pasa por encima del mapa.
          tapadoAbajo: RadioCampo.hoja,
          // Los pines se encuadran bajo la fila de arriba (y la barra de
          // estado) y a la izquierda de la cápsula, con algo de holgura: no
          // tapan los controles.
          relleno: EdgeInsets.fromLTRB(
            EspaciadoCampo.xxxl,
            MediaQuery.paddingOf(context).top +
                lado +
                (widget.saludo == null ? 0 : _Saludo.alto(context)) +
                EspaciadoCampo.xl,
            lado + EspaciadoCampo.xl,
            EspaciadoCampo.xxxl,
          ),
          alSeleccionar: (s) {
            cubit.seleccionar(s.id);
            _hoja.mostrar(_clave(s.id));
          },
          alSeleccionarGrupo: (grupo) => _elegirDeGrupo(context, grupo),
        ),
      ),
      hoja: [
        if (widget.aviso != null) ...[
          widget.aviso!,
          const SizedBox(height: EspaciadoCampo.l),
        ],
        ?widget.avisoAlarma,
        if (widget.filtros != null) ...[
          widget.filtros!,
          const SizedBox(height: EspaciadoCampo.l),
        ],
        if (listo && widget.visibles.isNotEmpty && elegida == null) ...[
          Text(
            l10n.operadorMercadoTocaPin,
            key: const ValueKey('mercado-toca-pin'),
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        ListaSolicitudesMercado(
          estado: estado,
          visibles: widget.visibles,
          ahora: widget.ahora,
          alAbrir: widget.alAbrir,
          claveDe: _clave,
          filtrosActivos: widget.filtrosActivos,
          alVerTodas: widget.alVerTodas,
        ),
      ],
      // La acción principal, solo con una solicitud elegida en el mapa.
      pie: elegida == null
          ? null
          : _AccionElegida(
              solicitud: elegida,
              alAbrir: () => widget.alAbrir(elegida),
            ),
    );
  }
}

/// El mapa y, si lleva saludo, el degradado del velo en su borde superior
/// (modo campo) que lo hace legible sin darle fondo al texto.
class _ConVeloSuperior extends StatelessWidget {
  const _ConVeloSuperior({required this.alto, required this.child});

  final double alto;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (alto <= 0) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: VeloSuperiorMapaCampo(alto: alto),
        ),
      ],
    );
  }
}

/// El avatar, «Buenos días» / «Hola, Hugo» sobre el mapa (sin fondo) y la
/// campana a la derecha. El nombre de pila y el id de la cuenta salen del
/// perfil del proveedor; mientras llegan (o si falla) se muestra solo la
/// franja y el avatar de iniciales. La hora viene del reloj de la pantalla.
class _Saludo extends StatefulWidget {
  const _Saludo({required this.ahora, this.alVerPerfil});

  final DateTime ahora;
  final VoidCallback? alVerPerfil;

  /// Alto que ocupa la fila (dos líneas de texto o el área táctil del
  /// avatar y la campana, la mayor), con la escala de texto del sistema; sirve
  /// para encuadrar los pines por debajo.
  static double alto(BuildContext context) {
    final sistema = MediaQuery.textScalerOf(context);
    final escala = sistema.clamp(
      maxScaleFactor: SaludoSobreMapaCampo.escalaMaxima,
    );
    // Con letra grande el nombre puede bajar a una segunda línea.
    final lineasNombre = sistema.scale(1) > 1 ? 2 : 1;
    final dosLineas =
        escala.scale(TipografiaCampo.etiquetaCampo.fontSize!) *
            TipografiaCampo.etiquetaCampo.height! +
        escala.scale(TipografiaCampo.tituloPagina.fontSize!) *
            TipografiaCampo.tituloPagina.height! *
            lineasNombre;
    return math.max(dosLineas + EspaciadoCampo.xs, ladoTactilOperador(context));
  }

  @override
  State<_Saludo> createState() => _SaludoState();
}

class _SaludoState extends State<_Saludo> {
  String? _nombre;
  String? _cuentaId;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final perfil = await context.read<PerfilRepositorio>().perfil();
      final pila = perfil.nombre.trim().split(RegExp(r'\s+')).first;
      if (!mounted) return;
      setState(() {
        if (pila.isNotEmpty) _nombre = pila;
        _cuentaId = perfil.id;
      });
    } on Object {
      // Sin perfil el saludo queda en la franja: no estorba al mercado.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nombre = _nombre ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
      child: SaludoConAvatarCampo(
        key: const ValueKey('mercado-saludo'),
        franja: FranjaDelDia.de(widget.ahora),
        nombre: _nombre,
        avatar: AvatarCuentaPropia(
          key: const ValueKey('mercado-avatar'),
          cuentaId: _cuentaId,
          iniciales: nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
          etiqueta: l10n.inicioPerfil,
          alTocar: widget.alVerPerfil,
          ladoTocable: ladoTactilOperador(context),
        ),
        accion: const CampanaMercado(),
      ),
    );
  }
}

/// La acción principal de la hoja con una solicitud elegida: «Ver y ofertar»
/// en ámbar, que abre el detalle donde se oferta. Si ya ofertaste o la
/// negociación se cerró, «Ver la solicitud» es un botón secundario: el detalle
/// dice el estado (lo decide el servidor) y no hay nada nuevo que ofertar.
class _AccionElegida extends StatelessWidget {
  const _AccionElegida({required this.solicitud, required this.alAbrir});

  final SolicitudAbierta solicitud;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ofertable = solicitud.miNegociacion == MiNegociacion.ninguna;
    if (!ofertable) {
      return BotonSecundarioCampo(
        key: const ValueKey('mercado-accion-elegida'),
        texto: l10n.operadorMercadoVerSolicitud,
        enAcento: true,
        anchoCompleto: true,
        onPressed: alAbrir,
      );
    }
    return BotonPrincipalMarketplace(
      key: const ValueKey('mercado-accion-elegida'),
      texto: l10n.operadorMercadoVerYOfertar,
      alto: ladoTactilOperador(context),
      onPressed: alAbrir,
    );
  }
}

/// La búsqueda en un campo compacto con borde de 1 px y radio chico. Se ve de
/// 44 dp (56 en el modo campo) y se toca en todo el alto táctil del operador.
class _Busqueda extends StatefulWidget {
  const _Busqueda({required this.controlador, required this.alCambiar});

  final TextEditingController controlador;
  final VoidCallback alCambiar;

  /// Alto dibujado fuera del modo campo.
  static const double altoVisible = 44;

  @override
  State<_Busqueda> createState() => _BusquedaState();
}

class _BusquedaState extends State<_Busqueda> {
  final _foco = FocusNode();

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final lado = ladoTactilOperador(context);
    final alto = paleta.esCampo ? math.min(lado, 56.0) : _Busqueda.altoVisible;
    // Con texto grande la caja crece con su línea de texto, como antes.
    final linea = TextPainter(
      text: TextSpan(text: ' ', style: TipografiaCampo.cuerpo),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final altoCaja = math.max(alto, linea.height + 2 * EspaciadoCampo.s);
    linea.dispose();
    final tactil = math.max(lado, altoCaja);
    // La caja se dibuja con su alto visible, pero el campo de texto ocupa
    // todo el alto táctil: el objetivo táctil es el campo, no solo la caja.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _foco.requestFocus,
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: SizedBox(
                height: altoCaja,
                width: double.infinity,
                child: DecoratedBox(
                  key: const ValueKey('mercado-buscar-caja'),
                  decoration: BoxDecoration(
                    color: paleta.superficie2,
                    borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                    border: Border.all(color: paleta.borde),
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: tactil),
            child: Row(
              children: [
                const SizedBox(width: EspaciadoCampo.m),
                ExcludeSemantics(
                  child: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: paleta.textoSecundario,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Semantics(
                    textField: true,
                    label: l10n.proveedorNegociacionBuscarUbicacion,
                    child: TextField(
                      key: const ValueKey('mercado-buscar'),
                      controller: widget.controlador,
                      focusNode: _foco,
                      onChanged: (_) => widget.alCambiar(),
                      style: TipografiaCampo.cuerpo.copyWith(
                        color: paleta.texto,
                      ),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        // Sin isDense: el campo mide al menos 48 dp y
                        // centra el texto, aunque la caja dibujada sea menor.
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: EspaciadoCampo.s,
                        ),
                        hintText: l10n.proveedorNegociacionBuscarUbicacion,
                        hintStyle: TipografiaCampo.cuerpo.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tramo de hectáreas de los filtros rápidos: se elige uno a la vez.
enum _TramoHectareas {
  hasta100(null, '100'),
  hasta200('100.0001', '200'),
  mas200('200.0001', null);

  const _TramoHectareas(this._min, this._max);
  final String? _min;
  final String? _max;

  Decimal? get min => _min == null ? null : Decimal.parse(_min);
  Decimal? get max => _max == null ? null : Decimal.parse(_max);

  bool esDe(FiltrosMapa f) => f.hectareasMin == min && f.hectareasMax == max;

  String etiqueta(AppLocalizations l10n) => switch (this) {
    hasta100 => l10n.operadorMercadoFiltroHasta100,
    hasta200 => l10n.operadorMercadoFiltroHasta200,
    mas200 => l10n.operadorMercadoFiltroMas200,
  };
}

String _etiquetaCultivo(CultivoFiltro c, AppLocalizations l10n) => switch (c) {
  CultivoFiltro.soya => l10n.operadorMercadoFiltroSoya,
  CultivoFiltro.maiz => l10n.operadorMercadoFiltroMaiz,
  CultivoFiltro.potrero => l10n.operadorMercadoFiltroPotrero,
};

/// Filtros rápidos: lo que más se decide en el campo, de un toque. Las
/// hectáreas, «Urgente», el cultivo y la región los filtra el servidor
/// (`/api/solicitudes-abiertas`); «Vence hoy», la pantalla sobre lo cargado. Todos se aplican al mapa y a la lista a la vez.
class _FranjaFiltros extends StatelessWidget {
  const _FranjaFiltros({
    required this.filtros,
    required this.soloHoy,
    required this.alCambiarHoy,
    required this.alCambiarFiltros,
    required this.alVerTodos,
    this.demasCultivos = const [],
  });

  final FiltrosMapa filtros;

  /// «Maíz (demás cultivos)»: los nombres de los demás cultivos, tal como
  /// los manda el servidor; van entre Maíz y Potrero.
  final List<String> demasCultivos;
  final bool soloHoy;
  final VoidCallback alCambiarHoy;
  final ValueChanged<FiltrosMapa> alCambiarFiltros;
  final VoidCallback alVerTodos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final todos = !filtros.hayFiltros && !soloHoy;
    final alto = ladoTactilOperador(context);
    // La fila crece con el texto ampliado en vez de cortar las etiquetas;
    // el chip se ve chico, pero su área de toque es la del operador.
    final altoFila = math.max(
      alto,
      MediaQuery.textScalerOf(
                context,
              ).scale(TipografiaCampo.etiquetaCampo.fontSize!) *
              1.5 +
          EspaciadoCampo.xs * 2,
    );
    final chips = <Widget>[
      ChipCompactoCampo.filtro(
        etiqueta: l10n.operadorMercadoFiltroTodos,
        seleccionado: todos,
        alTocar: alVerTodos,
      ),
      ChipCompactoCampo.filtro(
        etiqueta: l10n.operadorMercadoFiltroUrgente,
        seleccionado: filtros.urgente,
        alTocar: () =>
            alCambiarFiltros(filtros.copiarCon(urgente: !filtros.urgente)),
      ),
      for (final t in _TramoHectareas.values)
        ChipCompactoCampo.filtro(
          etiqueta: t.etiqueta(l10n),
          seleccionado: t.esDe(filtros),
          alTocar: () {
            final quitar = t.esDe(filtros);
            alCambiarFiltros(
              filtros.copiarCon(
                hectareasMin: () => quitar ? null : t.min,
                hectareasMax: () => quitar ? null : t.max,
              ),
            );
          },
        ),
      for (final c in CultivoFiltro.values) ...[
        // Los demás cultivos, después de Soya y Maíz y antes de Potrero.
        if (c == CultivoFiltro.potrero)
          for (final nombre in demasCultivos)
            ChipCompactoCampo.filtro(
              key: ValueKey('filtro-cultivo-${nombre.toLowerCase()}'),
              etiqueta: cultivoVisible(nombre) ?? nombre,
              seleccionado: filtros.cultivo == nombre,
              alTocar: () => alCambiarFiltros(
                filtros.copiarCon(
                  cultivo: () => filtros.cultivo == nombre ? null : nombre,
                  categoriaCultivo: () => null,
                ),
              ),
            ),
        ChipCompactoCampo.filtro(
          etiqueta: _etiquetaCultivo(c, l10n),
          seleccionado: c.esDe(filtros),
          alTocar: () => alCambiarFiltros(c.alternar(filtros)),
        ),
      ],
      ChipCompactoCampo.filtro(
        etiqueta: l10n.proveedorNegociacionVenceHoy,
        seleccionado: soloHoy,
        alTocar: alCambiarHoy,
      ),
      // Las regiones cierran la franja, en el orden del mapa (Valles y
      // Chiquitania primero entre ellas).
      for (final m in Macrorregion.ordenDeMapa)
        ChipCompactoCampo.filtro(
          etiqueta: m.etiqueta,
          seleccionado: filtros.macrorregion == m,
          alTocar: () => alCambiarFiltros(
            filtros.copiarCon(
              macrorregion: () => filtros.macrorregion == m ? null : m,
            ),
          ),
        ),
    ];
    return SizedBox(
      height: altoFila,
      child: ListView(
        key: const ValueKey('mercado-filtros'),
        scrollDirection: Axis.horizontal,
        children: [
          for (final chip in chips)
            Padding(
              padding: const EdgeInsets.only(right: EspaciadoCampo.s),
              child: chip,
            ),
        ],
      ),
    );
  }
}
