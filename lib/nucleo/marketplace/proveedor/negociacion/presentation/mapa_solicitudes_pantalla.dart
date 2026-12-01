import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../permisos/permiso_app.dart';
import '../../../../permisos/presentation/asegurar_permiso.dart';
import '../../../../permisos/ubicacion_puntual.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/saludo_por_hora.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../dominio/dominio.dart';
import '../../../ui/ambito_mapa_campo.dart';
import '../../../ui/boton_principal_marketplace.dart';
import '../../../ui/campo_formulario_marketplace.dart';
import '../../../ui/mapa_con_hoja_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../../cuenta/domain/cuenta_proveedor.dart';
import '../../cuenta/presentation/disponibilidad_cubit.dart';
import '../../perfil/domain/perfil_repositorio.dart';
import '../di/dependencias_negociacion.dart';
import '../domain/negociacion.dart';
import '../domain/negociacion_repositorios.dart';
import 'cifras_negociacion.dart';
import 'mapa_solicitudes.dart';
import 'mapa_solicitudes_cubit.dart';
import 'pedir_precio_hoja.dart';
import 'piezas_mercado.dart';
import 'solicitud_detalle_pantalla.dart';

/// El inicio del piloto (pestaña «Mapa»): el mapa de solicitudes abiertas a
/// pantalla completa, a sangre por detrás de la barra de estado, con un pin
/// de precio por solicitud. Como en Apple Maps, encima flotan controles
/// chicos y translúcidos (44 visibles, con el área de toque de guantes
/// alrededor): bajo la barra de estado, la pastilla de disponibilidad y la
/// campana; a la derecha, una cápsula con «Ver el mapa en pantalla
/// completa» y «Usar mi ubicación». No hay botones de zoom: se pellizca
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
/// El mercado es en línea: es una competencia entre pilotos y sin red no hay
/// nada que ver ni que ofertar (ADR 0016).
class MapaSolicitudesPantalla extends StatelessWidget {
  const MapaSolicitudesPantalla({this.reloj, super.key});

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
      child: MapaSolicitudesVista(reloj: reloj),
    );
  }
}

class MapaSolicitudesVista extends StatefulWidget {
  const MapaSolicitudesVista({this.reloj, super.key});

  final DateTime Function()? reloj;

  @override
  State<MapaSolicitudesVista> createState() => _MapaSolicitudesVistaState();
}

class _MapaSolicitudesVistaState extends State<MapaSolicitudesVista> {
  final _consulta = TextEditingController();
  bool _soloHoy = false;

  /// Dónde está el piloto, solo si lo pidió con «Usar mi ubicación». Vive en
  /// memoria de la pantalla: no se guarda ni se envía.
  LatLng? _miUbicacion;
  bool _buscandoUbicacion = false;

  DateTime get _ahora => (widget.reloj ?? DateTime.now)();

  @override
  void dispose() {
    _consulta.dispose();
    super.dispose();
  }

  /// «Usar mi ubicación»: el permiso se pide aquí, al tocar el botón, con el
  /// motivo explicado antes. El mapa funciona igual sin él.
  Future<void> _centrarEnMiUbicacion(MapaControladoCampo? mapa) async {
    if (_buscandoUbicacion) return;
    final t = AppLocalizations.of(context);
    final mensajes = ScaffoldMessenger.of(context);
    if (!await asegurarPermiso(context, PermisoApp.ubicacion)) return;
    setState(() => _buscandoUbicacion = true);
    final punto = await UbicacionPuntual.instancia.obtener();
    if (!mounted) return;
    setState(() {
      _buscandoUbicacion = false;
      if (punto != null) _miUbicacion = LatLng(punto.latitud, punto.longitud);
    });
    if (punto == null) {
      mensajes.showSnackBar(
        SnackBar(content: Text(t.permisosUbicacionNoDisponible)),
      );
      return;
    }
    mapa?.irA(GeoPunto(punto.latitud, punto.longitud), 11);
  }

  /// Lo que se ve: lo cargado, acotado por la búsqueda y por «Vence hoy».
  List<SolicitudAbierta> _visibles(List<SolicitudAbierta> todas) {
    final q = _consulta.text.trim().toLowerCase();
    final ahora = _ahora;
    return [
      for (final s in todas)
        if ((!_soloHoy || venceHoy(s, ahora)) &&
            (q.isEmpty ||
                [
                  s.zona,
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
            SolicitudDetallePantalla(solicitud: s, reloj: widget.reloj),
      ),
    );
    if (mounted) await cubit.cargar();
  }

  Future<void> _filtrar() async {
    final cubit = context.read<MapaSolicitudesCubit>();
    final nuevos = await showModalBottomSheet<FiltrosMapa>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HojaFiltros(inicial: cubit.state.filtros),
    );
    if (nuevos != null) cubit.aplicarFiltros(nuevos);
  }

  /// La búsqueda y los filtros rápidos, arriba de las tarjetas de la hoja:
  /// así el mapa queda limpio.
  Widget _filtros(MapaSolicitudesEstado estado) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Busqueda(
        controlador: _consulta,
        hayFiltros: estado.filtros.hayFiltros,
        alCambiar: () => setState(() {}),
        alFiltrar: _filtrar,
      ),
      const SizedBox(height: EspaciadoCampo.s),
      _FranjaFiltros(
        filtros: estado.filtros,
        soloHoy: _soloHoy,
        alCambiarHoy: () => setState(() => _soloHoy = !_soloHoy),
        alCambiarFiltros: context.read<MapaSolicitudesCubit>().aplicarFiltros,
      ),
    ],
  );

  /// El mapa a pantalla completa (sin la barra de navegación), sobre los
  /// mismos cubits: lo elegido allí sigue elegido al cerrar.
  void _abrirPantallaCompleta() {
    final mercado = context.read<MapaSolicitudesCubit>();
    final disponibilidad = context.read<DisponibilidadCubit>();
    MapaConHojaCampo.abrir<void>(
      context,
      (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: mercado),
          BlocProvider.value(value: disponibilidad),
        ],
        child: BlocBuilder<MapaSolicitudesCubit, MapaSolicitudesEstado>(
          builder: (context, estado) => _MapaConLista(
            key: const ValueKey('mercado-mapa-completo'),
            estado: estado,
            visibles: _visibles(estado.solicitudes),
            ahora: _ahora,
            miUbicacion: _miUbicacion,
            buscandoUbicacion: _buscandoUbicacion,
            alCentrar: _centrarEnMiUbicacion,
            alAbrir: _abrirDetalle,
            alCerrar: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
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
      child: BlocBuilder<MapaSolicitudesCubit, MapaSolicitudesEstado>(
        builder: (context, estado) {
          final sinRed = estado.estado == EstadoMapa.sinRed;
          return ColoredBox(
            color: paleta.fondo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sinRed)
                  BannerSinSenalCampo(
                    mensaje: l10n.proveedorNegociacionLasSolicitudesLasOfertas,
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
                      filtros: _filtros(estado),
                      saludo: _Saludo(ahora: _ahora),
                      miUbicacion: _miUbicacion,
                      buscandoUbicacion: _buscandoUbicacion,
                      alCentrar: _centrarEnMiUbicacion,
                      alAbrir: _abrirDetalle,
                      alPantallaCompleta: _abrirPantallaCompleta,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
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
    required this.buscandoUbicacion,
    required this.alCentrar,
    required this.alAbrir,
    this.filtros,
    this.saludo,
    this.alPantallaCompleta,
    this.alCerrar,
    super.key,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final LatLng? miUbicacion;
  final bool buscandoUbicacion;
  final ValueChanged<MapaControladoCampo?> alCentrar;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// Búsqueda y filtros arriba de las tarjetas (no a pantalla completa).
  final Widget? filtros;

  /// Saludo por hora sobre el mapa (solo en el inicio, no a pantalla
  /// completa).
  final Widget? saludo;
  final VoidCallback? alPantallaCompleta;
  final VoidCallback? alCerrar;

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<MapaSolicitudesCubit>();
    final estado = widget.estado;
    final lado = ladoTactilPiloto(context);
    final listo = estado.estado == EstadoMapa.listo;
    final elegida = [
      for (final s in widget.visibles)
        if (s.id == estado.seleccionada) s,
    ].firstOrNull;
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: l10n.pilotoMercadoAbiertas(widget.visibles.length),
      // Como Apple Maps: controles chicos y translúcidos (el área de toque
      // sigue siendo la del piloto) y tres alturas de hoja, la mínima con el
      // mapa casi entero a la vista.
      compacto: true,
      ladoControles: lado,
      alCerrar: widget.alCerrar,
      // Arriba, bajo la barra de estado: la disponibilidad a la izquierda y
      // la campana a la derecha; justo debajo, el saludo sin fondo.
      superior: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Expanded(child: PastillaDisponibilidad()),
              SizedBox(width: EspaciadoCampo.s),
              CampanaMercado(),
            ],
          ),
          if (widget.saludo != null) widget.saludo!,
        ],
      ),
      // Debajo, a la derecha, una sola cápsula: pantalla completa y «Usar mi
      // ubicación». Sin zoom: se pellizca (con lector de pantalla, el zoom
      // aparece en la misma cápsula).
      grupo: [
        if (widget.alPantallaCompleta != null)
          AccionMapaCampo(
            clave: const ValueKey('mercado-pantalla-completa'),
            icono: Icons.open_in_full_rounded,
            tooltip: l10n.mapaExpandibleAbrir,
            onPressed: widget.alPantallaCompleta,
          ),
        AccionMapaCampo(
          clave: const ValueKey('mapa-mi-ubicacion'),
          icono: widget.buscandoUbicacion
              ? Icons.more_horiz_rounded
              : Icons.near_me_outlined,
          tooltip: l10n.permisosMiUbicacion,
          onPressed: () => widget.alCentrar(_hoja.mapa),
        ),
      ],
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
        ),
      ),
      hoja: [
        if (widget.filtros != null) ...[
          widget.filtros!,
          const SizedBox(height: EspaciadoCampo.l),
        ],
        if (listo && widget.visibles.isNotEmpty && elegida == null) ...[
          Text(
            l10n.pilotoMercadoTocaPin,
            key: const ValueKey('mercado-toca-pin'),
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        _Cuerpo(
          estado: estado,
          visibles: widget.visibles,
          ahora: widget.ahora,
          alAbrir: widget.alAbrir,
          claveDe: _clave,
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

/// «Buenos días» / «Hola, Hugo» sobre el mapa, sin fondo. El nombre de pila
/// sale del perfil del proveedor; mientras llega (o si falla) se muestra solo
/// la franja. La hora viene del reloj de la pantalla.
class _Saludo extends StatefulWidget {
  const _Saludo({required this.ahora});

  final DateTime ahora;

  /// Alto que ocupa (dos líneas), con la escala de texto del sistema; sirve
  /// para encuadrar los pines por debajo.
  static double alto(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context);
    final dosLineas =
        escala.scale(TipografiaCampo.etiquetaCampo.fontSize!) *
            TipografiaCampo.etiquetaCampo.height! +
        escala.scale(TipografiaCampo.tituloPagina.fontSize!) *
            TipografiaCampo.tituloPagina.height!;
    return dosLineas + EspaciadoCampo.xs;
  }

  @override
  State<_Saludo> createState() => _SaludoState();
}

class _SaludoState extends State<_Saludo> {
  String? _nombre;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final perfil = await context.read<PerfilRepositorio>().perfil();
      final pila = perfil.nombre.trim().split(RegExp(r'\s+')).first;
      if (mounted && pila.isNotEmpty) setState(() => _nombre = pila);
    } on Object {
      // Sin perfil el saludo queda en la franja: no estorba al mercado.
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
    child: SaludoSobreMapaCampo(
      key: const ValueKey('mercado-saludo'),
      franja: FranjaDelDia.de(widget.ahora),
      nombre: _nombre,
    ),
  );
}

/// La acción principal de la hoja con una solicitud elegida: «Ver y ofertar»
/// en ámbar, que abre el detalle donde se oferta. Si ya ofertaste o la
/// negociación se cerró, «Ver la solicitud» en verde de marca: el detalle
/// dice el estado (lo decide el servidor) y no hay nada nuevo que ofertar.
class _AccionElegida extends StatelessWidget {
  const _AccionElegida({required this.solicitud, required this.alAbrir});

  final SolicitudAbierta solicitud;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ofertable = solicitud.miNegociacion == MiNegociacion.ninguna;
    return BotonPrincipalMarketplace(
      key: const ValueKey('mercado-accion-elegida'),
      texto: ofertable
          ? l10n.pilotoMercadoVerYOfertar
          : l10n.pilotoMercadoVerSolicitud,
      tono: ofertable ? TonoBotonCampo.accion : TonoBotonCampo.marca,
      alto: ladoTactilPiloto(context),
      onPressed: alAbrir,
    );
  }
}

/// Las tarjetas y los estados (carga, vacío, error y sin red) con su
/// salida y, al final, dónde hay trabajo por zona.
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({
    required this.estado,
    required this.visibles,
    required this.ahora,
    required this.alAbrir,
    required this.claveDe,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// Clave de cada tarjeta, para que la hoja la muestre al tocar su pin.
  final GlobalKey Function(int id) claveDe;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<MapaSolicitudesCubit>();
    switch (estado.estado) {
      case EstadoMapa.cargando:
        return Semantics(
          label: l10n.pilotoMercadoCargando,
          liveRegion: true,
          excludeSemantics: true,
          child: const Column(
            children: [
              EsqueletoTarjetaSolicitud(),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoTarjetaSolicitud(),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoTarjetaSolicitud(),
            ],
          ),
        );
      case EstadoMapa.sinRed:
        return EstadoErrorMarketplace(
          sinConexion: true,
          compacto: true,
          titulo: l10n.proveedorNegociacionSinConexion,
          detalle: l10n.proveedorNegociacionMapaSolicitudesNecesitaSenal,
          onReintentar: cubit.cargar,
        );
      case EstadoMapa.error:
        return EstadoErrorMarketplace(
          compacto: true,
          titulo: l10n.proveedorNegociacionPudimosCargarLasSolicitudes,
          detalle:
              estado.mensaje ?? l10n.proveedorNegociacionIntentaNuevoMomento,
          onReintentar: cubit.cargar,
        );
      case EstadoMapa.listo:
        if (visibles.isEmpty) {
          final hay =
              estado.filtros.hayFiltros || estado.solicitudes.isNotEmpty;
          if (!hay) {
            // Sin nada abierto: la foto del equipo listo orienta mejor que
            // un ícono suelto.
            return TarjetaFotoProgresoCampo(
              key: const ValueKey('mercado-vacio'),
              foto: ImagenesCampo.pilotoCargandoDron,
              titulo: l10n.proveedorNegociacionHaySolicitudesAbiertasAhora,
              descripcion: l10n.proveedorNegociacionActivaLosAvisosPerfil,
            );
          }
          return EstadoVacioMarketplace(
            icono: Icons.filter_alt_off_outlined,
            titulo: l10n.proveedorNegociacionNingunaSolicitudConEstos,
            detalle: l10n.proveedorNegociacionQuitaAlgunFiltroPrueba,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, s) in visibles.indexed) ...[
              if (i > 0) const SizedBox(height: EspaciadoCampo.m),
              KeyedSubtree(
                key: claveDe(s.id),
                child: TarjetaSolicitudAbierta(
                  solicitud: s,
                  ahora: ahora,
                  seleccionada: s.id == estado.seleccionada,
                  alTocar: () => alAbrir(s),
                ),
              ),
            ],
            if (estado.hayMas) ...[
              const SizedBox(height: EspaciadoCampo.l),
              BotonSecundarioCampo(
                enAcento: true,
                texto: estado.cargandoMas
                    ? l10n.proveedorNegociacionCargando
                    : l10n.proveedorNegociacionVerMasSolicitudes,
                onPressed: estado.cargandoMas ? null : cubit.cargarMas,
              ),
            ],
            if (estado.zonas.isNotEmpty) ...[
              const SizedBox(height: EspaciadoCampo.xl),
              _ResumenZonas(zonas: estado.zonas),
            ],
          ],
        );
    }
  }
}

/// Dónde hay trabajo: cuántas solicitudes y hectáreas por macrorregión.
class _ResumenZonas extends StatelessWidget {
  const _ResumenZonas({required this.zonas});

  final List<ResumenZona> zonas;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final porMacro = <Macrorregion?, List<ResumenZona>>{};
    for (final z in zonas) {
      porMacro.putIfAbsent(z.macrorregion, () => []).add(z);
    }
    return TarjetaResumenCampo(
      key: const ValueKey('mercado-zonas'),
      titulo: l10n.proveedorNegociacionDondeHayTrabajo,
      filas: [
        for (final e in porMacro.entries)
          FilaResumenCampo(
            etiqueta: e.key?.etiqueta ?? l10n.proveedorNegociacionOtrasZonas,
            valor: l10n.proveedorNegociacionHa(
              e.value.fold(0, (a, z) => a + z.solicitudes),
              CifrasNegociacion.ha(
                e.value.fold(Decimal.zero, (a, z) => a + z.hectareas),
              ),
            ),
          ),
      ],
    );
  }
}

/// La búsqueda en una cápsula rellena (como la de Apple Maps), del alto
/// táctil del piloto, con el botón de filtros a la derecha.
class _Busqueda extends StatelessWidget {
  const _Busqueda({
    required this.controlador,
    required this.hayFiltros,
    required this.alCambiar,
    required this.alFiltrar,
  });

  final TextEditingController controlador;
  final bool hayFiltros;
  final VoidCallback alCambiar;
  final VoidCallback alFiltrar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final lado = ladoTactilPiloto(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: paleta.superficie2,
        // En el modo campo, el borde separa la cápsula de la hoja.
        shape: StadiumBorder(
          side: paleta.esCampo
              ? BorderSide(color: paleta.borde)
              : BorderSide.none,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: lado),
        child: Row(
          children: [
            const SizedBox(width: EspaciadoCampo.l),
            ExcludeSemantics(
              child: Icon(Icons.search_rounded, color: paleta.textoSecundario),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Semantics(
                textField: true,
                label: l10n.proveedorNegociacionBuscarZonaLote,
                child: TextField(
                  key: const ValueKey('mercado-buscar'),
                  controller: controlador,
                  onChanged: (_) => alCambiar(),
                  style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: EspaciadoCampo.l,
                    ),
                    hintText: l10n.proveedorNegociacionBuscarZonaLote,
                    hintStyle: TipografiaCampo.cuerpo.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: hayFiltros
                  ? l10n.proveedorNegociacionFiltrosHayFiltrosAplicados
                  : l10n.proveedorNegociacionFiltros,
              constraints: BoxConstraints.tightFor(width: lado, height: lado),
              onPressed: alFiltrar,
              // El punto de «hay filtros» va en verde: el ámbar del inicio
              // es solo para lo urgente, el contador y la acción principal.
              icon: Badge(
                key: const ValueKey('mercado-filtros-aplicados'),
                isLabelVisible: hayFiltros,
                backgroundColor: paleta.acento,
                child: Icon(Icons.tune_rounded, color: paleta.acentoTexto),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filtros rápidos: lo que más se decide en el campo, de un toque.
class _FranjaFiltros extends StatelessWidget {
  const _FranjaFiltros({
    required this.filtros,
    required this.soloHoy,
    required this.alCambiarHoy,
    required this.alCambiarFiltros,
  });

  final FiltrosMapa filtros;
  final bool soloHoy;
  final VoidCallback alCambiarHoy;
  final ValueChanged<FiltrosMapa> alCambiarFiltros;

  static final _cincuenta = Decimal.fromInt(50);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cerca = filtros.orden == OrdenMapa.distancia;
    final grandes = filtros.hectareasMin == _cincuenta;
    final alto = ladoTactilPiloto(context);
    // La fila crece con el texto ampliado en vez de cortar las etiquetas;
    // el chip se ve chico, pero su área de toque es la del piloto.
    final altoFila = math.max(
      alto,
      MediaQuery.textScalerOf(
                context,
              ).scale(TipografiaCampo.etiquetaCampo.fontSize!) *
              1.5 +
          EspaciadoCampo.xs * 2,
    );
    return SizedBox(
      height: altoFila,
      child: ListView(
        key: const ValueKey('mercado-filtros'),
        scrollDirection: Axis.horizontal,
        children: [
          _FiltroChip(
            etiqueta: l10n.proveedorNegociacionCerca,
            activo: cerca,
            alToque: () => alCambiarFiltros(
              filtros.copiarCon(
                orden: cerca ? OrdenMapa.reciente : OrdenMapa.distancia,
              ),
            ),
          ),
          _FiltroChip(
            etiqueta: l10n.proveedorNegociacion50Ha,
            activo: grandes,
            alToque: () => alCambiarFiltros(
              filtros.copiarCon(
                hectareasMin: () => grandes ? null : _cincuenta,
              ),
            ),
          ),
          _FiltroChip(
            etiqueta: l10n.proveedorNegociacionVenceHoy,
            activo: soloHoy,
            alToque: alCambiarHoy,
          ),
          // Valles y Chiquitania primero: es la decisión que más se toma.
          for (final m in Macrorregion.ordenDeMapa)
            _FiltroChip(
              etiqueta: m.etiqueta,
              activo: filtros.macrorregion == m,
              alToque: () => alCambiarFiltros(
                filtros.copiarCon(
                  macrorregion: () => filtros.macrorregion == m ? null : m,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Filtro como chip chico (32 visibles, como los de Apple Maps), con el
/// lenguaje de selección del cliente: activo en `acentoContenedor` con borde
/// de 1,5 en el acento y un check (el estado no depende solo del color);
/// inactivo relleno en `superficie2`. El área de toque es la de guantes:
/// todo el alto de la fila, no solo el chip dibujado.
class _FiltroChip extends StatelessWidget {
  const _FiltroChip({
    required this.etiqueta,
    required this.activo,
    required this.alToque,
  });

  final String etiqueta;
  final bool activo;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tinta = activo ? paleta.sobreAcentoContenedor : paleta.texto;
    return Padding(
      padding: const EdgeInsets.only(right: EspaciadoCampo.s),
      child: Semantics(
        button: true,
        selected: activo,
        label: etiqueta,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticaCampo.seleccion();
            alToque();
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: ladoTactilPiloto(context)),
            child: Center(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: activo ? paleta.acentoContenedor : paleta.superficie2,
                  shape: StadiumBorder(
                    side: activo
                        ? BorderSide(color: paleta.acento, width: 1.5)
                        : paleta.esCampo
                        ? BorderSide(color: paleta.borde)
                        : BorderSide.none,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: EspaciadoCampo.xxl,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.m,
                      vertical: EspaciadoCampo.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (activo) ...[
                          Icon(Icons.check_rounded, size: 16, color: tinta),
                          const SizedBox(width: EspaciadoCampo.xs),
                        ],
                        Text(
                          etiqueta,
                          style: TipografiaCampo.etiquetaCampo.copyWith(
                            color: tinta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HojaFiltros extends StatefulWidget {
  const _HojaFiltros({required this.inicial});

  final FiltrosMapa inicial;

  @override
  State<_HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<_HojaFiltros> {
  late final _haMin = TextEditingController(
    text: widget.inicial.hectareasMin?.toString() ?? '',
  );
  late final _haMax = TextEditingController(
    text: widget.inicial.hectareasMax?.toString() ?? '',
  );
  late final _precioMin = TextEditingController(
    text: widget.inicial.precioHaMin?.toString() ?? '',
  );
  late final _precioMax = TextEditingController(
    text: widget.inicial.precioHaMax?.toString() ?? '',
  );
  late final _cultivo = TextEditingController(
    text: widget.inicial.cultivo ?? '',
  );
  late OrdenMapa _orden = widget.inicial.orden;

  @override
  void dispose() {
    for (final c in [_haMin, _haMax, _precioMin, _precioMax, _cultivo]) {
      c.dispose();
    }
    super.dispose();
  }

  void _aplicar() {
    final cultivo = _cultivo.text.trim();
    Navigator.pop(
      context,
      FiltrosMapa(
        macrorregion: widget.inicial.macrorregion,
        zonaId: widget.inicial.zonaId,
        hectareasMin: leerPrecio(_haMin.text),
        hectareasMax: leerPrecio(_haMax.text),
        precioHaMin: leerPrecio(_precioMin.text),
        precioHaMax: leerPrecio(_precioMax.text),
        cultivo: cultivo.isEmpty ? null : cultivo,
        orden: _orden,
      ),
    );
  }

  void _limpiar() => Navigator.pop(
    context,
    FiltrosMapa(macrorregion: widget.inicial.macrorregion),
  );

  Widget _par(
    String a,
    TextEditingController ca,
    String b,
    TextEditingController cb,
  ) => Row(
    children: [
      Expanded(child: _numero(a, ca)),
      const SizedBox(width: EspaciadoCampo.m),
      Expanded(child: _numero(b, cb)),
    ],
  );

  Widget _numero(String etiqueta, TextEditingController c) =>
      CampoFormularioMarketplace(
        etiqueta: etiqueta,
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          EspaciadoCampo.l,
          0,
          EspaciadoCampo.l,
          EspaciadoCampo.l + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.proveedorNegociacionFiltrarSolicitudes,
                style: TipografiaCampo.tituloPagina.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            _par(
              l10n.proveedorNegociacionHectareasDesde,
              _haMin,
              l10n.proveedorNegociacionHectareasHasta,
              _haMax,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            _par(
              l10n.proveedorNegociacionPorDesde,
              _precioMin,
              l10n.proveedorNegociacionPorHasta,
              _precioMax,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            CampoFormularioMarketplace(
              etiqueta: l10n.proveedorNegociacionCultivo,
              controller: _cultivo,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: EspaciadoCampo.l),
            Text(
              l10n.proveedorNegociacionOrdenarPor,
              style: TipografiaCampo.tituloSeccion.copyWith(
                color: paleta.texto,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                for (final o in OrdenMapa.values)
                  _FiltroChip(
                    etiqueta: o.etiqueta,
                    activo: _orden == o,
                    alToque: () => setState(() => _orden = o),
                  ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.xl),
            BotonPrincipalMarketplace(
              texto: l10n.proveedorNegociacionVerSolicitudes,
              alto: ladoTactilPiloto(context),
              onPressed: _aplicar,
            ),
            const SizedBox(height: EspaciadoCampo.s),
            BotonSecundarioCampo(
              enAcento: true,
              texto: l10n.proveedorNegociacionQuitarFiltros,
              onPressed: _limpiar,
            ),
          ],
        ),
      ),
    );
  }
}
