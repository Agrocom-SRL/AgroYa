import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import '../../../nucleo/marketplace/ui/mapa_expandible_campo.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/marketplace/ui/mapa_puntos_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../../solicitar/presentation/nueva_propiedad_pantalla.dart';
import '../domain/propiedad.dart';
import 'propiedades_cubit.dart';

/// Pestaña «Propiedades» (diseño 1d): cabecera verde con «Mis propiedades»,
/// cuántas son y cuántas hectáreas suman, y el segmentado Lista | Mapa. En
/// la lista, un mapa de vista previa con un pin por propiedad y una tarjeta
/// por propiedad (foto, hectáreas y cultivo, estado del terreno); en el
/// mapa, el mapa con la lista en una hoja de dos alturas
/// (`MapaConHojaCampo`). Los dos mapas se abren a pantalla completa. La acción
/// principal, anclada al pie, es «Agregar propiedad».
class PropiedadesPantalla extends StatelessWidget {
  const PropiedadesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PropiedadesCubit(context.read<PropiedadesRepositorio>())..cargar(),
      child: const _Vista(),
    );
  }
}

/// Margen lateral: 20 en teléfono, 24 en tableta.
double _lado(double ancho) =>
    ancho >= 600 ? EspaciadoCampo.xl : EspaciadoCampo.margenCliente;

class _Vista extends StatelessWidget {
  const _Vista();

  Future<void> _agregar(BuildContext context) async {
    final cubit = context.read<PropiedadesCubit>();
    final repositorio = context.read<PropiedadesRepositorio>();
    final mensajes = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    Propiedad? guardada;
    final nueva = await Navigator.of(context).push<PropiedadNueva>(
      MaterialPageRoute<PropiedadNueva>(
        builder: (_) => NuevaPropiedadPantalla(
          alGuardar: (n) async => guardada = await repositorio.guardar(n),
        ),
      ),
    );
    final propiedad = guardada;
    if (nueva == null || propiedad == null) return;
    cubit.agregada(propiedad);
    mensajes.showSnackBar(
      SnackBar(content: Text(l10n.propiedadesGuardada(propiedad.nombre))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PropiedadesCubit>();
    return BlocBuilder<PropiedadesCubit, PropiedadesEstado>(
      builder: (context, estado) {
        final listas = estado is PropiedadesListas ? estado : null;
        final cuerpo = switch (estado) {
          PropiedadesCargando() => const _Cargando(key: ValueKey('carga')),
          PropiedadesFallidas(:final sinConexion) => _Fallo(
            key: const ValueKey('fallo'),
            sinConexion: sinConexion,
            alReintentar: cubit.cargar,
          ),
          PropiedadesListas(:final propiedades) when propiedades.isEmpty =>
            EstadoVacioMarketplace(
              key: const ValueKey('vacio'),
              icono: Icons.add_location_alt_outlined,
              titulo: l10n.propiedadesVacioTitulo,
              detalle: l10n.propiedadesVacioDetalle,
            ),
          PropiedadesListas(vista: VistaPropiedades.mapa) => _Mapa(
            key: const ValueKey('mapa'),
            estado: estado,
          ),
          PropiedadesListas() => _Lista(
            key: const ValueKey('lista'),
            estado: estado,
          ),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabeceraVerdeCampo(
              titulo: l10n.propiedadesTitulo,
              dato: listas == null || listas.propiedades.isEmpty
                  ? null
                  : l10n.propiedadesResumen(
                      listas.propiedades.length,
                      FormatoMarketplace.hectareas(listas.hectareasTotales),
                    ),
              datoSemantico: listas == null
                  ? null
                  : l10n.propiedadesResumenAccesible(
                      listas.propiedades.length,
                      FormatoMarketplace.hectareas(listas.hectareasTotales),
                    ),
              pie: listas == null || listas.propiedades.isEmpty
                  ? null
                  : SegmentadoSobreCabeceraCampo<VistaPropiedades>(
                      key: const Key('propiedades-vista'),
                      opciones: [
                        OpcionCampo(
                          VistaPropiedades.lista,
                          l10n.propiedadesVistaLista,
                          icono: Icons.view_agenda_outlined,
                        ),
                        OpcionCampo(
                          VistaPropiedades.mapa,
                          l10n.propiedadesVistaMapa,
                          icono: Icons.map_outlined,
                        ),
                      ],
                      seleccionado: listas.vista,
                      onSeleccionar: cubit.cambiarVista,
                    ),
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
            LayoutBuilder(
              builder: (context, c) => Padding(
                padding: EdgeInsets.fromLTRB(
                  _lado(c.maxWidth),
                  EspaciadoCampo.s,
                  _lado(c.maxWidth),
                  EspaciadoCampo.m,
                ),
                child: BotonPrimarioCampo(
                  key: const Key('propiedades-agregar'),
                  texto: l10n.propiedadesAgregar,
                  icono: Icons.add_location_alt_outlined,
                  anchoCompleto: true,
                  onPressed: () => _agregar(context),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

List<PuntoMapaCampo> _puntos(List<Propiedad> propiedades) => [
  for (final p in propiedades)
    PuntoMapaCampo(id: p.id, punto: p.ubicacion, etiqueta: p.nombre),
];

/// Vista de lista: el mapa de vista previa (lleva al mapa completo) y una
/// tarjeta por propiedad. Deslizar hacia abajo vuelve a leer.
class _Lista extends StatelessWidget {
  const _Lista({required this.estado, super.key});

  final PropiedadesListas estado;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PropiedadesCubit>();
    final paleta = context.paleta;
    return LayoutBuilder(
      builder: (context, c) {
        final lado = _lado(c.maxWidth);
        return RefreshIndicator(
          color: paleta.acentoTexto,
          backgroundColor: paleta.superficieElevada,
          onRefresh: cubit.actualizar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              lado,
              EspaciadoCampo.l,
              lado,
              EspaciadoCampo.l,
            ),
            children: [
              _VistaPrevia(
                propiedades: estado.propiedades,
                alAbrir: () => cubit.cambiarVista(VistaPropiedades.mapa),
                alPantallaCompleta: () => _abrirPantallaCompleta(context),
              ),
              for (final p in estado.propiedades) ...[
                const SizedBox(height: EspaciadoCampo.m),
                _Tarjeta(propiedad: p, alTocar: () => cubit.verEnMapa(p.id)),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Mapa de 150 con un pin por propiedad; un toque pasa a la vista de mapa y
/// el botón de arriba a la derecha lo abre a pantalla completa.
class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({
    required this.propiedades,
    required this.alAbrir,
    required this.alPantallaCompleta,
  });

  final List<Propiedad> propiedades;
  final VoidCallback alAbrir;
  final VoidCallback alPantallaCompleta;

  static const double alto = 150;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
      child: SizedBox(
        height: alto,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ExcludeSemantics(
                child: MapaPuntosCampo(
                  key: const ValueKey('propiedades-vista-previa'),
                  puntos: _puntos(propiedades),
                  etiqueta: l10n.propiedadesMapaAccesible(propiedades.length),
                  interactivo: false,
                ),
              ),
            ),
            Positioned(
              left: EspaciadoCampo.m,
              bottom: EspaciadoCampo.rejilla,
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EspaciadoCampo.s,
                    vertical: EspaciadoCampo.xs / 2,
                  ),
                  decoration: BoxDecoration(
                    color: paleta.superficie.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(RadioCampo.xs),
                  ),
                  child: Text(
                    l10n.propiedadesUbicaciones(propiedades.length),
                    style: TipografiaCampo.datoMono.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: l10n.propiedadesVerMapaCompleto,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const Key('propiedades-abrir-mapa'),
                    onTap: alAbrir,
                  ),
                ),
              ),
            ),
            Positioned(
              top: EspaciadoCampo.s,
              right: EspaciadoCampo.s,
              child: ControlMapaCampo(
                key: const ValueKey('propiedades-vista-previa-completa'),
                icono: Icons.open_in_full_rounded,
                tooltip: l10n.mapaExpandibleAbrir,
                onPressed: alPantallaCompleta,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Abre el mapa de propiedades con su hoja a pantalla completa, sobre el
/// mismo cubit: lo elegido allí sigue elegido al cerrar.
void _abrirPantallaCompleta(BuildContext context) {
  final cubit = context.read<PropiedadesCubit>();
  MapaConHojaCampo.abrir<void>(
    context,
    (context) => BlocProvider.value(
      value: cubit,
      child: BlocBuilder<PropiedadesCubit, PropiedadesEstado>(
        builder: (context, estado) => estado is PropiedadesListas
            ? _MapaConLista(
                key: const ValueKey('propiedades-mapa-completo'),
                estado: estado,
                alCerrar: () => Navigator.of(context).maybePop(),
              )
            : const SizedBox.shrink(),
      ),
    ),
  );
}

/// Vista de mapa: el mapa ocupa el cuerpo de la pestaña con un pin por
/// propiedad y la lista va en la hoja de dos alturas (media y completa).
/// Tocar un pin resalta la propiedad, lleva la hoja a media altura y
/// desplaza la lista hasta su tarjeta; tocar una tarjeta la resalta en el
/// mapa. El botón de arriba a la derecha abre lo mismo a pantalla completa.
class _Mapa extends StatelessWidget {
  const _Mapa({required this.estado, super.key});

  final PropiedadesListas estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // La cabecera ya ocupa la barra de estado y el pie, el borde inferior.
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: _MapaConLista(
        estado: estado,
        acciones: [
          ControlMapaCampo(
            key: const ValueKey('propiedades-pantalla-completa'),
            icono: Icons.open_in_full_rounded,
            tooltip: l10n.mapaExpandibleAbrir,
            onPressed: () => _abrirPantallaCompleta(context),
          ),
        ],
      ),
    );
  }
}

/// El mapa de propiedades con la lista en la hoja (en la pestaña o a
/// pantalla completa).
class _MapaConLista extends StatefulWidget {
  const _MapaConLista({
    required this.estado,
    this.alCerrar,
    this.acciones = const [],
    super.key,
  });

  final PropiedadesListas estado;
  final VoidCallback? alCerrar;
  final List<Widget> acciones;

  @override
  State<_MapaConLista> createState() => _MapaConListaState();
}

class _MapaConListaState extends State<_MapaConLista> {
  final _hoja = ControladorMapaConHojaCampo();
  final _claves = <String, GlobalKey>{};

  GlobalKey _clave(String id) => _claves.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // Si se llega con una propiedad elegida (su tarjeta en la lista), la
    // hoja abre mostrándola.
    final elegida = widget.estado.seleccionada;
    if (elegida != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _hoja.mostrar(_clave(elegida));
      });
    }
  }

  @override
  void dispose() {
    _hoja.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<PropiedadesCubit>();
    final estado = widget.estado;
    final propiedades = estado.propiedades;
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: l10n.propiedadesHojaTitulo(propiedades.length),
      alCerrar: widget.alCerrar,
      acciones: widget.acciones,
      mapa: MapaPuntosCampo(
        key: const ValueKey('propiedades-mapa'),
        puntos: _puntos(propiedades),
        etiqueta: l10n.propiedadesMapaAccesible(propiedades.length),
        seleccionado: estado.seleccionada,
        alTocar: (p) {
          cubit.seleccionar(p.id);
          _hoja.mostrar(_clave(p.id));
        },
      ),
      hoja: [
        if (estado.elegida == null) ...[
          Text(
            l10n.propiedadesMapaTocaPin,
            key: const ValueKey('sin-elegir'),
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        for (final (i, p) in propiedades.indexed) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.m),
          KeyedSubtree(
            key: _clave(p.id),
            child: _Tarjeta(
              propiedad: p,
              seleccionada: p.id == estado.seleccionada,
              alTocar: () {
                cubit.seleccionar(p.id);
                _hoja.irA(PosicionHojaCampo.media);
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Tarjeta de una propiedad: foto por cultivo, «ha · cultivo» y el estado
/// del terreno con ícono y texto. Con [alTocar] la muestra en el mapa; con
/// [seleccionada], es la del pin elegido.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.propiedad,
    this.alTocar,
    this.seleccionada = false,
  });

  final Propiedad propiedad;
  final VoidCallback? alTocar;
  final bool seleccionada;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hectareas = FormatoMarketplace.hectareas(propiedad.hectareas);
    final terreno = propiedad.terreno;
    return TarjetaFotoFilaCampo(
      key: ValueKey('propiedad-${propiedad.id}'),
      foto: ImagenesCampo.deCultivo(propiedad.cultivo),
      titulo: propiedad.nombre,
      dato: propiedad.cultivo.isEmpty
          ? hectareas
          : l10n.propiedadesDetalle(hectareas, propiedad.cultivo),
      nota: switch (terreno) {
        TipoTerreno.limpio => l10n.propiedadesTerrenoLimpio,
        TipoTerreno.algunosObstaculos => l10n.propiedadesTerrenoAlgunos,
        TipoTerreno.muchosObstaculos => l10n.propiedadesTerrenoMuchos,
        null => null,
      },
      notaIcono: switch (terreno) {
        TipoTerreno.limpio => Icons.check_circle_rounded,
        TipoTerreno.algunosObstaculos => Icons.warning_amber_rounded,
        TipoTerreno.muchosObstaculos => Icons.warning_rounded,
        null => null,
      },
      notaTono: terreno == null || terreno == TipoTerreno.limpio
          ? TonoNotaCampo.marca
          : TonoNotaCampo.aviso,
      onTap: alTocar,
      seleccionada: seleccionada,
    );
  }
}

/// Esqueleto con la forma de la lista: el mapa de vista previa y tres
/// tarjetas, con «Cargando tus propiedades…». Sin brillo con «reducir
/// movimiento» (`EsqueletoCampo`).
class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    Widget tarjeta() => const Padding(
      padding: EdgeInsets.only(top: EspaciadoCampo.m),
      child: Row(
        children: [
          EsqueletoCampo(
            ancho: TarjetaFotoFilaCampo.ladoFoto,
            alto: TarjetaFotoFilaCampo.ladoFoto,
            radio: RadioCampo.media,
          ),
          SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoCampo(ancho: 140, alto: 16),
                SizedBox(height: EspaciadoCampo.s),
                EsqueletoCampo(ancho: 100, alto: 12),
                SizedBox(height: EspaciadoCampo.s),
                EsqueletoCampo(ancho: 110, alto: 12),
              ],
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          _lado(c.maxWidth),
          EspaciadoCampo.l,
          _lado(c.maxWidth),
          EspaciadoCampo.l,
        ),
        child: Semantics(
          label: l10n.propiedadesCargando,
          liveRegion: true,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EsqueletoCampo(
                alto: _VistaPrevia.alto,
                radio: RadioCampo.tarjeta,
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.propiedadesCargando,
                style: TipografiaCampo.ayuda.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              tarjeta(),
              tarjeta(),
              tarjeta(),
            ],
          ),
        ),
      ),
    );
  }
}

/// No se pudo cargar: qué pasó, qué hacer y «Reintentar ahora» en
/// secundario (la acción principal sigue siendo «Agregar propiedad»).
class _Fallo extends StatelessWidget {
  const _Fallo({
    required this.sinConexion,
    required this.alReintentar,
    super.key,
  });

  final bool sinConexion;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final que = l10n.propiedadesQueNoCargo;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: _lado(c.maxWidth),
          vertical: EspaciadoCampo.l,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (c.maxHeight - EspaciadoCampo.l * 2).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EstadoVacioMarketplace(
                icono: sinConexion
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded,
                titulo: sinConexion
                    ? l10n.estadoSinConexionTitulo
                    : l10n.estadoErrorTitulo,
                detalle: sinConexion
                    ? l10n.estadoSinConexionDetalle(que)
                    : l10n.estadoErrorDetalle(que),
              ),
              BotonSecundarioCampo(
                key: const Key('propiedades-reintentar'),
                texto: l10n.estadoReintentarAhora,
                icono: Icons.refresh_rounded,
                onPressed: alReintentar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
