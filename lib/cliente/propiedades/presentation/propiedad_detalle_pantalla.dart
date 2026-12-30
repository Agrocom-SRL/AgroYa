import 'dart:async';

import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';

import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';

import '../../../nucleo/marketplace/foto_preparador.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../../solicitar/presentation/nueva_propiedad_pantalla.dart';
import '../domain/fotos_terreno_repositorio.dart';
import '../domain/propiedad.dart';
import 'fotos_terreno_cubit.dart';
import 'galeria_fotos_terreno.dart';
import 'propiedad_detalle_cubit.dart';

/// Ver una propiedad (cliente): cabecera de pasto con el nombre y, en tarjetas
/// de la página común, el mapa del punto sin interacción, sus datos en filas
/// con ícono (hectáreas y kilómetros en mono) y sus fotos, que se agregan, se
/// ven en grande y se quitan aquí mismo ([GaleriaFotosTerreno]). Al pie, la acción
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
///
/// Recién registrada ([recienRegistrada]) las fotos van primero, para que
/// agregarlas quede a la vista sin ser un paso obligatorio.
class PropiedadDetallePantalla extends StatelessWidget {
  const PropiedadDetallePantalla({
    required this.propiedadId,
    this.inicial,
    this.alPublicar,
    this.alActualizada,
    this.recienRegistrada = false,
    super.key,
  });

  final String propiedadId;
  final Propiedad? inicial;

  /// Abre el flujo de publicar con esta propiedad. Sin él, no se ofrece.
  final ValueChanged<Propiedad>? alPublicar;

  /// La propiedad se guardó con cambios, o se agregó o quitó una de sus fotos.
  final ValueChanged<Propiedad>? alActualizada;

  /// Se llega aquí al terminar de registrarla.
  final bool recienRegistrada;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => PropiedadDetalleCubit(
            context.read<PropiedadesRepositorio>(),
            propiedadId,
            inicial: inicial,
          )..cargar(),
        ),
        BlocProvider(
          create: (context) {
            final cubit = FotosTerrenoCubit(
              context.read<FotosTerrenoRepositorio>(),
              context.read<PreparadorFoto>(),
              l10n,
            );
            final lote = inicial?.lote;
            if (lote != null) cubit.usarTerreno(lote.terrenoId, lote.fotos);
            return cubit;
          },
        ),
      ],
      child: _Vista(
        alPublicar: alPublicar,
        alActualizada: alActualizada,
        fotosPrimero: recienRegistrada,
      ),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({
    required this.alPublicar,
    required this.alActualizada,
    required this.fotosPrimero,
  });

  final ValueChanged<Propiedad>? alPublicar;
  final ValueChanged<Propiedad>? alActualizada;
  final bool fotosPrimero;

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
    final fotos = context.read<FotosTerrenoCubit>().state.guardadas;
    Navigator.of(context).pop();
    alPublicar?.call(propiedad.conFotos(fotos));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocListener(
      listeners: [
        // Lo que lee el servidor pone al día la galería…
        BlocListener<PropiedadDetalleCubit, PropiedadDetalleEstado>(
          listener: (context, estado) {
            if (estado is! PropiedadDetalleLista) return;
            final lote = estado.propiedad.lote;
            context.read<FotosTerrenoCubit>().sincronizar(
              lote.terrenoId,
              lote.fotos,
            );
          },
        ),
        BlocListener<FotosTerrenoCubit, FotosTerrenoEstado>(
          listenWhen: (antes, ahora) =>
              antes.bloqueo == null && ahora.bloqueo != null,
          listener: (context, fotos) =>
              unawaited(mostrarCuentaBloqueada(context, fotos.bloqueo!)),
        ),
        // …y una foto agregada o quitada, a quien muestra la propiedad.
        BlocListener<FotosTerrenoCubit, FotosTerrenoEstado>(
          listenWhen: (antes, ahora) => antes.cambios != ahora.cambios,
          listener: (context, fotos) {
            final estado = context.read<PropiedadDetalleCubit>().state;
            if (estado is! PropiedadDetalleLista) return;
            alActualizada?.call(estado.propiedad.conFotos(fotos.guardadas));
          },
        ),
      ],
      child: BlocBuilder<PropiedadDetalleCubit, PropiedadDetalleEstado>(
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
              cuerpo: _Cuerpo(propiedad: propiedad, fotosPrimero: fotosPrimero),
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
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.propiedad, required this.fotosPrimero});

  final Propiedad propiedad;
  final bool fotosPrimero;

  /// Alto del mapa del punto.
  static const double altoMapa = 160;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = propiedad;
    final filas = <_DatoPropiedad>[
      _DatoPropiedad(
        clave: 'hectareas',
        icono: Icons.crop_square_rounded,
        etiqueta: l10n.nuevaPropiedadHectareas,
        valor: FormatoMarketplace.hectareas(p.hectareas),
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
        valor: p.lote.ubicacion,
      ),
    ];
    final fotos = TarjetaPaginaCampo(
      key: const ValueKey('propiedad-fotos'),
      child: GaleriaFotosTerreno(
        estiloTitulo: EscalaPaginaCampo.tituloSeccion(context),
      ),
    );
    return ListView(
      key: const ValueKey('propiedad-detalle-desplazable'),
      padding: PaginaPerfilCampo.relleno,
      children: [
        if (fotosPrimero) ...[
          fotos,
          const SizedBox(height: PaginaPerfilCampo.separacion),
        ],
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
                          marcado: p.ubicacion,
                          zoomInicial: 15,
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
        if (!fotosPrimero) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          fotos,
        ],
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
                        ? TipografiaCampo.metadatoFuerte.copyWith(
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
          EsqueletoCampo(alto: _Cuerpo.altoMapa + 72, radio: RadioCampo.cuadro),
          SizedBox(height: PaginaPerfilCampo.separacion),
          EsqueletoCampo(alto: 220, radio: RadioCampo.cuadro),
          SizedBox(height: PaginaPerfilCampo.separacion),
          EsqueletoCampo(alto: 140, radio: RadioCampo.cuadro),
        ],
      ),
    );
  }
}
