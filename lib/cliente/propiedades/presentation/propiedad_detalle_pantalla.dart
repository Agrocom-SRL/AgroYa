import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';
import '../../../nucleo/marketplace/ui/mapa_punto_central_campo.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../../solicitar/presentation/nueva_propiedad_pantalla.dart';
import '../domain/propiedad.dart';
import 'propiedad_detalle_cubit.dart';

/// Ver una propiedad (cliente): cabecera de pasto con el nombre y, en tarjetas
/// de la página común, el mapa del punto sin interacción, sus datos en filas
/// con ícono (hectáreas y kilómetros en mono) y la galería de fotos
/// del terreno, que se abren a pantalla completa. Al pie, la acción
/// principal «Publicar solicitud aquí» y «Editar» como secundaria.
///
/// Es online-first: lee la propiedad del servidor. Con [inicial] (la de la
/// lista) se ve de inmediato y se refresca en segundo plano; sin ella carga
/// con esqueleto y, si falla, dice qué pasó y deja reintentar.
///
/// «Editar» abre [NuevaPropiedadPantalla] en sus dos pasos (mapa y datos, con
/// lo actual cargado) y guarda con `PUT /api/terrenos/{id}`; tras guardar avisa por
/// [alActualizada] para que la lista de propiedades se ponga al día.
/// «Publicar solicitud aquí» cierra esta página y entrega la propiedad a
/// [alPublicar], que abre el flujo de publicar con ella ya elegida.
class PropiedadDetallePantalla extends StatelessWidget {
  const PropiedadDetallePantalla({
    required this.propiedadId,
    this.inicial,
    this.alPublicar,
    this.alActualizada,
    super.key,
  });

  final String propiedadId;
  final Propiedad? inicial;

  /// Abre el flujo de publicar con esta propiedad. Sin él, no se ofrece.
  final ValueChanged<Propiedad>? alPublicar;

  /// La propiedad se guardó con cambios.
  final ValueChanged<Propiedad>? alActualizada;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PropiedadDetalleCubit(
        context.read<PropiedadesRepositorio>(),
        propiedadId,
        inicial: inicial,
      )..cargar(),
      child: _Vista(alPublicar: alPublicar, alActualizada: alActualizada),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({required this.alPublicar, required this.alActualizada});

  final ValueChanged<Propiedad>? alPublicar;
  final ValueChanged<Propiedad>? alActualizada;

  Future<void> _editar(BuildContext context, Propiedad propiedad) async {
    final cubit = context.read<PropiedadDetalleCubit>();
    final repositorio = context.read<PropiedadesRepositorio>();
    final mensajes = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    Propiedad? guardada;
    final datos = await Navigator.of(context).push<PropiedadNueva>(
      MaterialPageRoute<PropiedadNueva>(
        builder: (_) => NuevaPropiedadPantalla(
          editar: propiedad,
          alGuardar: (n) async =>
              guardada = await repositorio.actualizar(propiedad.id, n),
        ),
      ),
    );
    final nueva = guardada;
    if (datos == null || nueva == null) return;
    cubit.actualizada(nueva);
    alActualizada?.call(nueva);
    mensajes.showSnackBar(
      SnackBar(content: Text(l10n.propiedadDetalleActualizada(nueva.nombre))),
    );
  }

  void _publicar(BuildContext context, Propiedad propiedad) {
    Navigator.of(context).pop();
    alPublicar?.call(propiedad);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<PropiedadDetalleCubit, PropiedadDetalleEstado>(
      builder: (context, estado) {
        final cubit = context.read<PropiedadDetalleCubit>();
        return switch (estado) {
          PropiedadDetalleCargando() => PaginaPerfilCampo(
            titulo: l10n.propiedadesTitulo,
            cuerpo: const _Cargando(key: ValueKey('propiedad-detalle-carga')),
          ),
          PropiedadDetalleFallida(:final sinConexion) => PaginaPerfilCampo(
            titulo: l10n.propiedadesTitulo,
            cuerpo: ListView(
              children: [
                EstadoErrorMarketplace(
                  key: const ValueKey('propiedad-detalle-fallo'),
                  sinConexion: sinConexion,
                  titulo: sinConexion
                      ? l10n.estadoSinConexionTitulo
                      : l10n.estadoErrorTitulo,
                  detalle: sinConexion
                      ? l10n.estadoSinConexionDetalle(
                          l10n.propiedadDetalleQueNoCargo,
                        )
                      : l10n.estadoErrorDetalle(
                          l10n.propiedadDetalleQueNoCargo,
                        ),
                  onReintentar: cubit.cargar,
                ),
              ],
            ),
          ),
          PropiedadDetalleLista(:final propiedad) => PaginaPerfilCampo(
            titulo: propiedad.nombre,
            cuerpo: _Cuerpo(propiedad: propiedad),
            pie: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (alPublicar != null) ...[
                  BotonPrimarioCampo(
                    key: const ValueKey('propiedad-publicar'),
                    texto: l10n.propiedadDetallePublicar,
                    icono: Icons.campaign_outlined,
                    anchoCompleto: true,
                    onPressed: () => _publicar(context, propiedad),
                  ),
                  const SizedBox(height: EspaciadoCampo.s),
                ],
                BotonSecundarioCampo(
                  key: const ValueKey('propiedad-editar'),
                  texto: l10n.propiedadDetalleEditar,
                  icono: Icons.edit_outlined,
                  anchoCompleto: true,
                  onPressed: () => _editar(context, propiedad),
                ),
              ],
            ),
          ),
        };
      },
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.propiedad});

  final Propiedad propiedad;

  /// Alto del mapa del punto.
  static const double altoMapa = 160;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = propiedad;
    final terreno = p.terreno;
    final filas = <_DatoPropiedad>[
      _DatoPropiedad(
        clave: 'hectareas',
        icono: Icons.crop_square_rounded,
        etiqueta: l10n.nuevaPropiedadHectareas,
        valor: FormatoMarketplace.hectareas(p.hectareas),
        cifra: true,
      ),
      if (p.cultivo.isNotEmpty)
        _DatoPropiedad(
          clave: 'cultivo',
          icono: Icons.grass_rounded,
          etiqueta: l10n.nuevaPropiedadCultivo,
          valor: p.cultivo,
        ),
      if (terreno != null)
        _DatoPropiedad(
          clave: 'terreno',
          icono: switch (terreno) {
            TipoTerreno.limpio => Icons.check_circle_outline_rounded,
            TipoTerreno.algunosObstaculos => Icons.warning_amber_rounded,
            TipoTerreno.muchosObstaculos => Icons.warning_rounded,
          },
          etiqueta: l10n.nuevaPropiedadTipoTerreno,
          valor: switch (terreno) {
            TipoTerreno.limpio => l10n.propiedadesTerrenoLimpio,
            TipoTerreno.algunosObstaculos => l10n.propiedadesTerrenoAlgunos,
            TipoTerreno.muchosObstaculos => l10n.propiedadesTerrenoMuchos,
          },
        ),
      if (p.distanciaKm != null)
        _DatoPropiedad(
          clave: 'distancia',
          icono: Icons.route_outlined,
          etiqueta: l10n.nuevaPropiedadDistancia,
          valor: FormatoMarketplace.kilometros(p.distanciaKm!),
          cifra: true,
        ),
      if (p.accesos != null)
        _DatoPropiedad(
          clave: 'accesos',
          icono: Icons.signpost_outlined,
          etiqueta: l10n.nuevaPropiedadComoLlegar,
          valor: p.accesos!,
        ),
      _DatoPropiedad(
        clave: 'ubicacion',
        icono: Icons.place_outlined,
        etiqueta: l10n.propiedadDetalleUbicacion,
        valor: p.lote.zona,
      ),
    ];
    final fotos = p.lote.fotos;
    return ListView(
      key: const ValueKey('propiedad-detalle-desplazable'),
      padding: PaginaPerfilCampo.relleno,
      children: [
        TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TituloSeccionPaginaCampo(titulo: l10n.propiedadDetalleUbicacion),
              const SizedBox(height: EspaciadoCampo.m),
              Semantics(
                container: true,
                label: l10n.propiedadDetalleMapa,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                  child: SizedBox(
                    height: altoMapa,
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: MapaPuntoCentralCampo(
                          key: const ValueKey('propiedad-detalle-mapa'),
                          inicial: p.ubicacion,
                          zoomInicial: 15,
                          alMover: (_) {},
                          etiqueta: l10n.propiedadDetalleMapa,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TituloSeccionPaginaCampo(titulo: l10n.propiedadDetalleDatos),
              const SizedBox(height: EspaciadoCampo.m),
              for (final (i, f) in filas.indexed) ...[
                if (i > 0) const SizedBox(height: EspaciadoCampo.m),
                _FilaDato(dato: f),
              ],
            ],
          ),
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TituloSeccionPaginaCampo(titulo: l10n.terrenosFotosDelTerreno),
              const SizedBox(height: EspaciadoCampo.m),
              if (fotos.isEmpty)
                Text(
                  l10n.propiedadDetalleSinFotos,
                  key: const ValueKey('propiedad-sin-fotos'),
                  style: EscalaPaginaCampo.cuerpo(context),
                )
              else
                GaleriaTerreno(
                  key: const ValueKey('propiedad-fotos'),
                  fotos: fotos,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DatoPropiedad {
  const _DatoPropiedad({
    required this.clave,
    required this.icono,
    required this.etiqueta,
    required this.valor,
    this.cifra = false,
  });

  final String clave;
  final IconData icono;
  final String etiqueta;
  final String valor;

  /// El valor es una cifra (hectáreas, kilómetros): va en mono.
  final bool cifra;
}

/// Una fila de datos: el ícono en su círculo, la etiqueta discreta y el valor
/// debajo. Se lee como una sola frase («Hectáreas: 120 ha»).
class _FilaDato extends StatelessWidget {
  const _FilaDato({required this.dato});

  final _DatoPropiedad dato;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return MergeSemantics(
      child: Semantics(
        label: '${dato.etiqueta}: ${dato.valor}',
        excludeSemantics: true,
        child: Row(
          key: ValueKey('propiedad-dato-${dato.clave}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: paleta.acentoContenedor,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: ObjetivoTactilCampo.minimo - EspaciadoCampo.s,
                child: Icon(
                  dato.icono,
                  size: 20,
                  color: paleta.sobreAcentoContenedor,
                ),
              ),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dato.etiqueta,
                    style: TipografiaCampo.ayuda.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                  Text(
                    dato.valor,
                    style: dato.cifra
                        ? TipografiaCampo.cifraDato.copyWith(
                            color: paleta.texto,
                          )
                        : TipografiaCampo.cuerpo.copyWith(
                            color: paleta.texto,
                            fontWeight: FontWeight.w700,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Esqueleto con la forma de la página: el mapa, la tarjeta de datos y una
/// fila de fotos. Sin brillo con «reducir movimiento» (`EsqueletoCampo`).
class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.propiedadesCargando,
      liveRegion: true,
      excludeSemantics: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: PaginaPerfilCampo.relleno,
        children: const [
          EsqueletoCampo(
            alto: _Cuerpo.altoMapa + 72,
            radio: RadioCampo.tarjetaCompacta,
          ),
          SizedBox(height: PaginaPerfilCampo.separacion),
          EsqueletoCampo(alto: 220, radio: RadioCampo.tarjetaCompacta),
          SizedBox(height: PaginaPerfilCampo.separacion),
          EsqueletoCampo(alto: 140, radio: RadioCampo.tarjetaCompacta),
        ],
      ),
    );
  }
}
