import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/saludo_por_hora.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_cuenta_en_espera.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/mercado_en_espera.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/refresco_por_bus.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_detalle_pantalla.dart';

/// El inicio del operador (pestaña «Mapa»): el mapa de solicitudes abiertas a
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
    super.key,
  });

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
    super.key,
  });

  final EstadoCuentaCubit? estadoCuenta;
  final DateTime Function()? reloj;
  final VoidCallback? alVerPerfil;

  @override
  State<MapaSolicitudesVista> createState() => _MapaSolicitudesVistaState();
}

class _MapaSolicitudesVistaState extends State<MapaSolicitudesVista> {
  final _consulta = TextEditingController();
  bool _soloHoy = false;

  /// Dónde está el operador, solo si lo pidió con «Usar mi ubicación». Vive en
  /// memoria de la pantalla: no se guarda ni se envía.
  GeoPunto? _miUbicacion;

  DateTime get _ahora => (widget.reloj ?? DateTime.now)();

  @override
  void dispose() {
    _consulta.dispose();
    super.dispose();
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
            SolicitudDetallePantalla(solicitud: s, reloj: widget.reloj),
      ),
    );
    if (mounted) await cubit.cargar();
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
      ),
    ],
  );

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
      child: _ConEstadoCuenta(
        cubit: widget.estadoCuenta,
        builder: (context, servidor) =>
            BlocBuilder<MapaSolicitudesCubit, MapaSolicitudesEstado>(
              builder: (context, estado) {
                // La cuenta en espera no ve solicitudes nuevas: el motivo y el
                // acceso a los documentos van en lugar de la lista. La cuenta
                // en revisión sí las ve (`ve_solicitudes`, ADR 0058).
                if (!servidor.veSolicitudes ||
                    estado.estado == EstadoMapa.enEspera) {
                  return MercadoEnEspera(
                    estado: EstadoCuenta(
                      enEspera: true,
                      motivoEspera:
                          servidor.motivoEspera ?? estado.motivoEspera,
                      documentosFaltantes: servidor.documentosFaltantes,
                      puedePublicar: false,
                      recibeSolicitudes: false,
                      veSolicitudes: false,
                      puedeOfertar: false,
                    ),
                    alVolver: widget.estadoCuenta?.cargar,
                  );
                }
                final sinRed = estado.estado == EstadoMapa.sinRed;
                return ColoredBox(
                  color: paleta.fondo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (servidor.faltanDocumentos)
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.all(EspaciadoCampo.m),
                            child: AvisoCuentaEnEspera(
                              estado: servidor,
                              paraOperador: true,
                              accion: AccesoSubirDocumentosOperador(
                                alVolver: widget.estadoCuenta?.cargar,
                              ),
                            ),
                          ),
                        ),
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
                            filtros: _filtros(estado),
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

/// Entrega el estado de la cuenta del servidor; sin cubit (pruebas mínimas),
/// no bloquea nada.
class _ConEstadoCuenta extends StatelessWidget {
  const _ConEstadoCuenta({required this.cubit, required this.builder});

  final EstadoCuentaCubit? cubit;
  final Widget Function(BuildContext, EstadoCuenta) builder;

  @override
  Widget build(BuildContext context) => cubit == null
      ? builder(context, EstadoCuenta.sinDato)
      : BlocBuilder<EstadoCuentaCubit, EstadoCuenta>(
          bloc: cubit,
          builder: builder,
        );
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
    this.filtros,
    this.saludo,
    super.key,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final GeoPunto? miUbicacion;
  final ValueChanged<GeoPunto> alUbicar;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// Búsqueda y filtros arriba de las tarjetas.
  final Widget? filtros;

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
      titulo: l10n.operadorMercadoAbiertas(widget.visibles.length),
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
    final escala = MediaQuery.textScalerOf(context);
    final dosLineas =
        escala.scale(TipografiaCampo.etiquetaCampo.fontSize!) *
            TipografiaCampo.etiquetaCampo.height! +
        escala.scale(TipografiaCampo.tituloPagina.fontSize!) *
            TipografiaCampo.tituloPagina.height!;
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
        avatar: AvatarCuenta(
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

/// Las tarjetas y los estados (carga, vacío, error y sin red) con su
/// salida.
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
          label: l10n.operadorMercadoCargando,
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
      case EstadoMapa.enEspera:
        return const SizedBox.shrink();
      case EstadoMapa.listo:
        if (visibles.isEmpty) {
          final hay =
              estado.filtros.hayFiltros || estado.solicitudes.isNotEmpty;
          if (!hay) {
            // Sin nada abierto: la foto del equipo listo orienta mejor que
            // un ícono suelto.
            return TarjetaFotoProgresoCampo(
              key: const ValueKey('mercado-vacio'),
              foto: ImagenesCampo.operadorCargandoDron,
              titulo: l10n.proveedorNegociacionHaySolicitudesAbiertasAhora,
              descripcion: l10n.proveedorNegociacionActivaLosAvisosPerfil,
            );
          }
          return EstadoVacioMarketplace(
            icono: Icons.filter_alt_off_outlined,
            ilustracion: IlustracionCampo.vacioMapaOperador,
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
          ],
        );
    }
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
    final grandes = filtros.hectareasMin == _cincuenta;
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
    return SizedBox(
      height: altoFila,
      child: ListView(
        key: const ValueKey('mercado-filtros'),
        scrollDirection: Axis.horizontal,
        children: [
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
/// inactivo relleno en `superficie2` con borde de 1 px del tema. El área de toque es la de guantes:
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
            constraints: BoxConstraints(minHeight: ladoTactilOperador(context)),
            child: Center(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: activo ? paleta.acentoContenedor : paleta.superficie2,
                  shape: StadiumBorder(
                    side: activo
                        ? BorderSide(color: paleta.acento, width: 1.5)
                        : BorderSide(color: paleta.borde),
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
