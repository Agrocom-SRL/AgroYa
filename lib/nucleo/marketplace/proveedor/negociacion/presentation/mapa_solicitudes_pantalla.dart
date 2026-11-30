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
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../dominio/dominio.dart';
import '../../../ui/ambito_mapa_campo.dart';
import '../../../ui/boton_principal_marketplace.dart';
import '../../../ui/campo_formulario_marketplace.dart';
import '../../../ui/mapa_con_hoja_campo.dart';
import '../../../ui/mapa_expandible_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../../cuenta/domain/cuenta_proveedor.dart';
import '../../cuenta/presentation/disponibilidad_cubit.dart';
import '../di/dependencias_negociacion.dart';
import '../domain/negociacion.dart';
import '../domain/negociacion_repositorios.dart';
import 'cifras_negociacion.dart';
import 'mapa_solicitudes.dart';
import 'mapa_solicitudes_cubit.dart';
import 'pedir_precio_hoja.dart';
import 'piezas_mercado.dart';
import 'solicitud_detalle_pantalla.dart';

/// Cómo se ven las solicitudes abiertas en el inicio del piloto.
enum VistaMercado { lista, mapa }

/// El inicio del piloto (pestaña «Mapa»): la cabecera verde con el saludo,
/// cuántas solicitudes abiertas hay, la campana y la disponibilidad, y el
/// segmentado Lista | Mapa, como el inicio y Propiedades del cliente.
///
/// - **Lista**: búsqueda, filtros rápidos y una tarjeta con la foto del
///   cultivo por solicitud (hectáreas, precio propuesto, dónde queda y sus
///   pastillas); debajo, dónde hay trabajo por zona.
/// - **Mapa**: el mapa con un pin de precio por solicitud y la lista en una
///   hoja de dos alturas (`MapaConHojaCampo`), con zoom, «Usar mi ubicación»
///   y pantalla completa.
///
/// Un toque en una tarjeta abre el detalle, donde se oferta. El mercado es en
/// línea: es una competencia entre pilotos y sin red no hay nada que ver ni
/// que ofertar (ADR 0016).
class MapaSolicitudesPantalla extends StatelessWidget {
  const MapaSolicitudesPantalla({this.reloj, super.key});

  /// Reloj para el saludo y para decidir qué vence hoy; por defecto, el del
  /// dispositivo.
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
  VistaMercado _vista = VistaMercado.lista;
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

  /// La búsqueda y los filtros rápidos: arriba de la lista y de la hoja del
  /// mapa, para que filtrar sirva en las dos vistas.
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

  /// El mapa a pantalla completa, sobre el mismo cubit: lo elegido allí sigue
  /// elegido al cerrar.
  void _abrirPantallaCompleta() {
    final cubit = context.read<MapaSolicitudesCubit>();
    MapaConHojaCampo.abrir<void>(
      context,
      (context) => BlocProvider.value(
        value: cubit,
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
    return BlocBuilder<MapaSolicitudesCubit, MapaSolicitudesEstado>(
      builder: (context, estado) {
        final visibles = _visibles(estado.solicitudes);
        final sinRed = estado.estado == EstadoMapa.sinRed;
        final cabecera = _Cabecera(
          ahora: _ahora,
          abiertas: estado.estado == EstadoMapa.listo ? visibles.length : null,
          vista: _vista,
          alCambiarVista: (v) => setState(() => _vista = v),
          // Bajo el banner de red, la barra de estado ya está cubierta.
          bajoBarraEstado: !sinRed,
        );
        final cuerpo = switch (_vista) {
          VistaMercado.lista => _Lista(
            key: const ValueKey('mercado-lista'),
            estado: estado,
            visibles: visibles,
            ahora: _ahora,
            filtros: _filtros(estado),
            alAbrir: _abrirDetalle,
            cabecera: cabecera,
          ),
          // La cabecera ya ocupa la barra de estado.
          VistaMercado.mapa => MediaQuery.removePadding(
            key: const ValueKey('mercado-mapa'),
            context: context,
            removeTop: true,
            child: _MapaConLista(
              estado: estado,
              visibles: visibles,
              ahora: _ahora,
              filtros: _filtros(estado),
              miUbicacion: _miUbicacion,
              buscandoUbicacion: _buscandoUbicacion,
              alCentrar: _centrarEnMiUbicacion,
              alAbrir: _abrirDetalle,
              alPantallaCompleta: _abrirPantallaCompleta,
            ),
          ),
        };
        return ColoredBox(
          color: paleta.fondo,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (sinRed)
                BannerSinSenalCampo(
                  mensaje: l10n.proveedorNegociacionLasSolicitudesLasOfertas,
                ),
              if (_vista == VistaMercado.mapa)
                _Cabecera(
                  ahora: _ahora,
                  abiertas: null,
                  vista: _vista,
                  alCambiarVista: (v) => setState(() => _vista = v),
                  bajoBarraEstado: !sinRed,
                  compacta: true,
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.media,
                  ),
                  switchInCurve: MovimientoCampo.entrada,
                  switchOutCurve: MovimientoCampo.salida,
                  layoutBuilder: (actual, anteriores) => Stack(
                    fit: StackFit.expand,
                    children: [...anteriores, ?actual],
                  ),
                  child: cuerpo,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// La cabecera verde del inicio: saludo por la hora del día, cuántas
/// solicitudes abiertas hay, la campana, la disponibilidad y Lista | Mapa.
class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.ahora,
    required this.abiertas,
    required this.vista,
    required this.alCambiarVista,
    required this.bajoBarraEstado,
    this.compacta = false,
  });

  final bool bajoBarraEstado;
  final DateTime ahora;

  /// En el mapa: solo Lista | Mapa y la campana, para dejarle la pantalla
  /// al mapa (también con el texto ampliado).
  final bool compacta;

  /// Nulo mientras carga o si falló.
  final int? abiertas;
  final VistaMercado vista;
  final ValueChanged<VistaMercado> alCambiarVista;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hora = ahora.hour;
    final saludo = hora < 12
        ? l10n.inicioBuenosDias
        : hora < 19
        ? l10n.inicioBuenasTardes
        : l10n.inicioBuenasNoches;
    final lado = ladoTactilPiloto(context);
    final segmentado = SegmentadoSobreCabeceraCampo<VistaMercado>(
      key: const Key('mercado-vista'),
      altoMinimo: lado - EspaciadoCampo.xs * 2,
      opciones: [
        OpcionCampo(
          VistaMercado.lista,
          l10n.pilotoMercadoVistaLista,
          icono: Icons.view_agenda_outlined,
        ),
        OpcionCampo(
          VistaMercado.mapa,
          l10n.pilotoMercadoVistaMapa,
          icono: Icons.map_outlined,
        ),
      ],
      seleccionado: vista,
      onSeleccionar: alCambiarVista,
    );
    if (compacta) {
      final paleta = context.paleta;
      final arriba = bajoBarraEstado ? MediaQuery.paddingOf(context).top : 0.0;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Container(
          decoration: BoxDecoration(
            color: paleta.cabecera,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(CabeceraVerdeCampo.radio),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            EspaciadoCampo.l,
            arriba + EspaciadoCampo.s,
            EspaciadoCampo.l,
            EspaciadoCampo.m,
          ),
          child: Row(
            children: [
              Expanded(child: segmentado),
              const SizedBox(width: EspaciadoCampo.s),
              const CampanaMercado(),
            ],
          ),
        ),
      );
    }
    return CabeceraVerdeCampo(
      titulo: saludo,
      subtitulo: abiertas == null
          ? null
          : l10n.pilotoMercadoAbiertas(abiertas!),
      acciones: const [CampanaMercado()],
      bajoBarraEstado: bajoBarraEstado,
      pie: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const PastillaDisponibilidad(),
          const SizedBox(height: EspaciadoCampo.s),
          segmentado,
        ],
      ),
    );
  }
}

/// Vista de lista: búsqueda, filtros y las tarjetas. Deslizar hacia abajo
/// vuelve a leer.
class _Lista extends StatelessWidget {
  const _Lista({
    required this.estado,
    required this.visibles,
    required this.ahora,
    required this.filtros,
    required this.alAbrir,
    required this.cabecera,
    super.key,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final Widget filtros;
  final ValueChanged<SolicitudAbierta> alAbrir;
  final Widget cabecera;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final cubit = context.read<MapaSolicitudesCubit>();
    final lado = EspaciadoCampo.margenLateral(MediaQuery.sizeOf(context).width);
    return RefreshIndicator(
      color: paleta.acentoTexto,
      backgroundColor: paleta.superficieElevada,
      onRefresh: cubit.cargar,
      child: ListView(
        key: const ValueKey('mercado-lista-desplazable'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: EspaciadoCampo.xl),
        children: [
          // En la lista la cabecera se desplaza con el contenido: con el
          // texto ampliado no se come la pantalla.
          cabecera,
          Padding(
            padding: EdgeInsets.fromLTRB(lado, EspaciadoCampo.l, lado, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                filtros,
                const SizedBox(height: EspaciadoCampo.l),
                _Cuerpo(
                  estado: estado,
                  visibles: visibles,
                  ahora: ahora,
                  alAbrir: alAbrir,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista de mapa: el mapa con un pin de precio por solicitud y la lista en
/// la hoja de dos alturas. Tocar un pin resalta su tarjeta y lleva la hoja
/// hasta ella; tocar la tarjeta abre el detalle.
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

  /// Búsqueda y filtros arriba de la hoja (no a pantalla completa).
  final Widget? filtros;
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
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: l10n.pilotoMercadoAbiertas(widget.visibles.length),
      ladoControles: lado,
      alCerrar: widget.alCerrar,
      acciones: [
        if (widget.alPantallaCompleta != null)
          ControlMapaCampo(
            key: const ValueKey('mercado-pantalla-completa'),
            icono: Icons.open_in_full_rounded,
            tooltip: l10n.mapaExpandibleAbrir,
            onPressed: widget.alPantallaCompleta,
            lado: lado,
          ),
        Builder(
          builder: (context) => ControlMapaCampo(
            key: const ValueKey('mapa-mi-ubicacion'),
            icono: widget.buscandoUbicacion
                ? Icons.more_horiz_rounded
                : Icons.my_location_rounded,
            tooltip: l10n.permisosMiUbicacion,
            onPressed: () => widget.alCentrar(AmbitoMapaCampo.de(context)),
            lado: lado,
          ),
        ),
      ],
      mapa: MapaSolicitudes(
        solicitudes: widget.visibles,
        seleccionada: estado.seleccionada,
        ahora: widget.ahora,
        miUbicacion: widget.miUbicacion,
        // Los pines se encuadran a la izquierda de la columna de controles
        // (pantalla completa, mi ubicación y zoom), que tapa el borde derecho.
        relleno: EdgeInsets.fromLTRB(
          EspaciadoCampo.xxxl,
          EspaciadoCampo.xxxl,
          // La columna, sus márgenes y media pastilla de precio.
          lado + EspaciadoCampo.xxxl * 2,
          EspaciadoCampo.xxxl,
        ),
        alSeleccionar: (s) {
          cubit.seleccionar(s.id);
          _hoja.mostrar(_clave(s.id));
        },
      ),
      hoja: [
        if (widget.filtros != null) ...[
          widget.filtros!,
          const SizedBox(height: EspaciadoCampo.l),
        ],
        if (listo &&
            widget.visibles.isNotEmpty &&
            estado.seleccionada == null) ...[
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
          conZonas: false,
        ),
      ],
    );
  }
}

/// Las tarjetas y los estados (carga, vacío, error y sin red) con su
/// salida; en la lista, además, dónde hay trabajo por zona.
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({
    required this.estado,
    required this.visibles,
    required this.ahora,
    required this.alAbrir,
    this.claveDe,
    this.conZonas = true,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// Clave de cada tarjeta, para que la hoja del mapa la muestre.
  final GlobalKey Function(int id)? claveDe;
  final bool conZonas;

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
                key: claveDe?.call(s.id),
                child: TarjetaSolicitudAbierta(
                  solicitud: s,
                  ahora: ahora,
                  seleccionada: claveDe != null && s.id == estado.seleccionada,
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
            if (conZonas && estado.zonas.isNotEmpty) ...[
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

/// La búsqueda del lado táctil del piloto, con el botón de filtros a la
/// derecha.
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
      decoration: BoxDecoration(
        color: paleta.superficie,
        border: Border.all(color: paleta.borde),
        borderRadius: BorderRadius.circular(RadioCampo.media),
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
              icon: Badge(
                isLabelVisible: hayFiltros,
                backgroundColor: paleta.ambar,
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
    // La fila crece con el texto ampliado en vez de cortar las etiquetas.
    final altoFila = math.max(
      alto,
      MediaQuery.textScalerOf(
                context,
              ).scale(TipografiaCampo.etiquetaCampo.fontSize!) *
              1.5 +
          EspaciadoCampo.l * 2,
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

/// Filtro con el lenguaje de selección del cliente: activo en
/// `acentoContenedor` con borde de 1,5 en el acento y un check (el estado no
/// depende solo del color); inactivo en superficie con borde.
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
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(RadioCampo.chip),
      side: activo
          ? BorderSide(color: paleta.acento, width: 1.5)
          : BorderSide(color: paleta.borde),
    );
    return Padding(
      padding: const EdgeInsets.only(right: EspaciadoCampo.s),
      child: Semantics(
        button: true,
        selected: activo,
        label: etiqueta,
        excludeSemantics: true,
        child: Material(
          color: activo ? paleta.acentoContenedor : paleta.superficie,
          shape: forma,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticaCampo.seleccion();
              alToque();
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: ladoTactilPiloto(context)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: EspaciadoCampo.l,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activo) ...[
                      Icon(Icons.check_rounded, size: 18, color: tinta),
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
