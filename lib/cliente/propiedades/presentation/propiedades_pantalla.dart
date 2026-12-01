import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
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
import 'propiedad_detalle_pantalla.dart';
import 'propiedades_cubit.dart';

/// Pestaña «Propiedades»: el mapa a sangre, por detrás de la barra de
/// estado y sin cabecera encima, con un pin por propiedad (una propiedad es
/// un punto). Las propiedades van en la hoja translúcida de tres alturas
/// (`MapaConHojaCampo` en compacto, como Apple Maps: mínima, media y
/// página completa): «Mis
/// propiedades», cuántas son y cuántas hectáreas suman, y una tarjeta por
/// propiedad (foto, hectáreas y cultivo, estado del terreno). Los controles
/// flotantes, chicos y translúcidos, respetan el área segura; uno abre el
/// mapa a pantalla completa. Sin botones de zoom: se pellizca (con lector de
/// pantalla aparecen en la misma cápsula).
/// La acción principal, anclada al pie, es «Agregar propiedad». La carga,
/// el vacío y el fallo viven en la hoja, con el mapa siempre detrás.
///
/// Tocar una tarjeta abre la vista de la propiedad ([PropiedadDetallePantalla])
/// y deja su pin resaltado; un pin solo la resalta. «Publicar solicitud
/// aquí» de esa vista llega a [alPublicar].
class PropiedadesPantalla extends StatelessWidget {
  const PropiedadesPantalla({this.alPublicar, super.key});

  /// Abre el flujo de publicar con la propiedad elegida en su vista.
  final ValueChanged<Propiedad>? alPublicar;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PropiedadesCubit(context.read<PropiedadesRepositorio>())..cargar(),
      child: _Vista(alPublicar: alPublicar),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({this.alPublicar});

  final ValueChanged<Propiedad>? alPublicar;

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
    final paleta = context.paleta;
    // El mapa llega a sangre bajo la barra de estado: sus íconos van oscuros
    // sobre el mapa claro y claros sobre el oscuro.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: paleta.brillo == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: BlocBuilder<PropiedadesCubit, PropiedadesEstado>(
        builder: (context, estado) => _MapaConLista(
          key: const ValueKey('propiedades-mapa-pestana'),
          estado: estado,
          alPublicar: alPublicar,
          pie: BotonPrimarioCampo(
            key: const Key('propiedades-agregar'),
            texto: l10n.propiedadesAgregar,
            icono: Icons.add_location_alt_outlined,
            anchoCompleto: true,
            onPressed: () => _agregar(context),
          ),
        ),
      ),
    );
  }
}

List<PuntoMapaCampo> _puntos(List<Propiedad> propiedades) => [
  for (final p in propiedades)
    PuntoMapaCampo(id: p.id, punto: p.ubicacion, etiqueta: p.nombre),
];

/// El mapa de propiedades con un pin por propiedad y, en la hoja de tres
/// alturas, el resumen y las tarjetas (o la carga, el vacío o el fallo).
/// Tocar un pin resalta la propiedad y desplaza la hoja hasta su tarjeta;
/// tocar una tarjeta la resalta y centra su pin, bajando la hoja a media
/// altura si cubría el mapa. Una propiedad recién agregada queda resaltada
/// y a la vista igual.
class _MapaConLista extends StatefulWidget {
  const _MapaConLista({
    required this.estado,
    this.pie,
    this.alPublicar,
    super.key,
  });

  final PropiedadesEstado estado;
  final Widget? pie;
  final ValueChanged<Propiedad>? alPublicar;

  @override
  State<_MapaConLista> createState() => _MapaConListaState();
}

class _MapaConListaState extends State<_MapaConLista> {
  final _hoja = ControladorMapaConHojaCampo();
  final _claves = <String, GlobalKey>{};

  GlobalKey _clave(String id) => _claves.putIfAbsent(id, GlobalKey.new);

  String? _seleccionada(PropiedadesEstado e) =>
      e is PropiedadesListas ? e.seleccionada : null;

  @override
  void initState() {
    super.initState();
    // Si se llega con una propiedad elegida (pantalla completa), la hoja
    // abre mostrándola.
    final elegida = _seleccionada(widget.estado);
    if (elegida != null) _revelar(elegida);
  }

  @override
  void didUpdateWidget(_MapaConLista anterior) {
    super.didUpdateWidget(anterior);
    final elegida = _seleccionada(widget.estado);
    if (elegida != null && elegida != _seleccionada(anterior.estado)) {
      _revelar(elegida);
    }
  }

  /// Tras el cuadro: si la hoja tapa el mapa, baja a media altura (el pin se
  /// ve) y desplaza la lista hasta la tarjeta de [id].
  void _revelar(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (_hoja.posicion == PosicionHojaCampo.completa) {
        await _hoja.irA(PosicionHojaCampo.media);
      }
      if (mounted) await _hoja.mostrar(_clave(id));
    });
  }

  /// La vista de la propiedad sobre la navegación; si se corrige allí, la
  /// lista y el mapa se ponen al día.
  void _abrir(Propiedad propiedad) {
    final cubit = context.read<PropiedadesCubit>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PropiedadDetallePantalla(
          propiedadId: propiedad.id,
          inicial: propiedad,
          alPublicar: widget.alPublicar,
          alActualizada: cubit.agregada,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _hoja.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PropiedadesCubit>();
    final estado = widget.estado;
    final propiedades = estado is PropiedadesListas
        ? estado.propiedades
        : const <Propiedad>[];
    final seleccionada = _seleccionada(estado);
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: l10n.propiedadesTitulo,
      // Tres alturas, como Apple Maps: la mínima (asa y título, el mapa casi
      // entero), media pantalla y página completa.
      compacto: true,
      ampliable: true,
      pie: widget.pie,
      mapa: MapaPuntosCampo(
        key: const ValueKey('propiedades-mapa'),
        puntos: _puntos(propiedades),
        etiqueta: l10n.propiedadesMapaAccesible(propiedades.length),
        seleccionado: seleccionada,
        // Los pines se encuadran bajo la barra de estado y los controles
        // flotantes, con algo de holgura.
        relleno: EdgeInsets.fromLTRB(
          EspaciadoCampo.xxxl,
          MediaQuery.paddingOf(context).top +
              ControlFlotanteCampo.visible +
              EspaciadoCampo.l * 2,
          EspaciadoCampo.xxxl + ControlFlotanteCampo.visible,
          EspaciadoCampo.xxxl,
        ),
        alTocar: (p) {
          if (p.id == seleccionada) {
            _hoja.mostrar(_clave(p.id));
          } else {
            cubit.seleccionar(p.id);
          }
        },
      ),
      hoja: [
        switch (estado) {
          PropiedadesCargando() => const _Cargando(
            key: ValueKey('propiedades-carga'),
          ),
          PropiedadesFallidas(:final sinConexion) => _Fallo(
            key: const ValueKey('propiedades-fallo'),
            sinConexion: sinConexion,
            alReintentar: cubit.cargar,
          ),
          PropiedadesListas(:final propiedades) when propiedades.isEmpty =>
            EstadoVacioMarketplace(
              key: const ValueKey('propiedades-vacio'),
              icono: Icons.add_location_alt_outlined,
              titulo: l10n.propiedadesVacioTitulo,
              detalle: l10n.propiedadesVacioDetalle,
            ),
          PropiedadesListas() => _Lista(
            estado: estado,
            clave: _clave,
            alCargarMas: cubit.cargarMas,
            alTocar: (p) {
              cubit.seleccionar(p.id);
              _abrir(p);
            },
          ),
        },
      ],
    );
  }
}

/// Contenido de la hoja con propiedades: cuántas son y cuántas hectáreas
/// suman, la ayuda «Toca un pin…» mientras no hay una elegida y una tarjeta
/// por propiedad.
class _Lista extends StatelessWidget {
  const _Lista({
    required this.estado,
    required this.clave,
    required this.alTocar,
    required this.alCargarMas,
  });

  final VoidCallback alCargarMas;
  final PropiedadesListas estado;
  final GlobalKey Function(String id) clave;
  final ValueChanged<Propiedad> alTocar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final propiedades = estado.propiedades;
    final hectareas = FormatoMarketplace.hectareas(estado.hectareasTotales);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.propiedadesResumenAccesible(
            propiedades.length,
            hectareas,
          ),
          excludeSemantics: true,
          child: Text(
            l10n.propiedadesResumen(propiedades.length, hectareas),
            key: const ValueKey('propiedades-resumen'),
            style: TipografiaCampo.datoMono.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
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
            key: clave(p.id),
            child: _Tarjeta(
              propiedad: p,
              seleccionada: p.id == estado.seleccionada,
              alTocar: () => alTocar(p),
            ),
          ),
        ],
        if (estado.hayMas || estado.errorPagina)
          _PieDePagina(
            key: ValueKey('pie-${propiedades.length}-${estado.errorPagina}'),
            conError: estado.errorPagina,
            alCargarMas: alCargarMas,
          ),
      ],
    );
  }
}

/// Pie de la lista de propiedades: pide la página que sigue en cuanto la
/// hoja lo construye (las propiedades también son pines del mapa) y, si
/// falla, deja «Reintentar» en vez de insistir solo.
class _PieDePagina extends StatefulWidget {
  const _PieDePagina({
    required this.conError,
    required this.alCargarMas,
    super.key,
  });

  final bool conError;
  final VoidCallback alCargarMas;

  @override
  State<_PieDePagina> createState() => _PieDePaginaState();
}

class _PieDePaginaState extends State<_PieDePagina> {
  @override
  void initState() {
    super.initState();
    if (!widget.conError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.alCargarMas();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.m),
      child: widget.conError
          ? BotonSecundarioCampo(
              texto: l10n.solicitudesReintentar,
              onPressed: widget.alCargarMas,
              anchoCompleto: true,
            )
          : const Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
    );
  }
}

/// Tarjeta de una propiedad: foto por cultivo, «ha · cultivo» y el estado
/// del terreno con ícono y texto. Con [seleccionada], es la del pin elegido.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.propiedad,
    required this.alTocar,
    this.seleccionada = false,
  });

  final Propiedad propiedad;
  final VoidCallback alTocar;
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

/// Esqueleto con la forma de la hoja: el resumen y tres tarjetas, con
/// «Cargando tus propiedades…». Sin brillo con «reducir movimiento»
/// (`EsqueletoCampo`).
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
    return Semantics(
      label: l10n.propiedadesCargando,
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
    final paleta = context.paleta;
    // Compacto: qué pasó, qué hacer y el botón caben a media altura, sin
    // tener que subir la hoja.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                sinConexion
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded,
                color: paleta.error,
              ),
            ),
            const SizedBox(width: EspaciadoCampo.s),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  sinConexion
                      ? l10n.estadoSinConexionTitulo
                      : l10n.estadoErrorTitulo,
                  style: TipografiaCampo.tituloSeccion.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          sinConexion
              ? l10n.estadoSinConexionDetalle(que)
              : l10n.estadoErrorDetalle(que),
          style: TipografiaCampo.cuerpo.copyWith(color: paleta.textoSecundario),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        SizedBox(
          width: double.infinity,
          child: BotonSecundarioCampo(
            key: const Key('propiedades-reintentar'),
            texto: l10n.estadoReintentarAhora,
            icono: Icons.refresh_rounded,
            onPressed: alReintentar,
          ),
        ),
      ],
    );
  }
}
