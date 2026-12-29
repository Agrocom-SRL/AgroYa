import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/aparicion_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_error_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_vacio_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/textos_canal.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:agroya/nucleo/ui/componentes/carga_al_final_campo.dart';
import 'package:agroya/nucleo/ui/componentes/chip_compacto_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/icono_burbuja_campo.dart';
import 'package:agroya/nucleo/ui/componentes/ilustracion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_perfil_campo.dart';
import 'package:agroya/nucleo/ui/componentes/presionable_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// «Mis notificaciones»: la misma pantalla en las dos apps. Los avisos de la
/// cuenta agrupados por «Hoy / Ayer / Antes», con filtro por canal y la
/// acción «Marcar todas como leídas» (solo si hay sin leer). Solo cambia el
/// tema (claro en el cliente, campo en el operador) y [alAbrir], el destino
/// que cada app da al aviso. Lee un `BandejaCubit` del contexto; tocar un
/// aviso lo marca como leído.
class BandejaAvisosPantalla extends StatelessWidget {
  const BandejaAvisosPantalla({this.alAbrir, this.reloj, super.key});

  /// Qué hacer al tocar un aviso; sin él, solo se marca como leído.
  final void Function(Aviso aviso)? alAbrir;

  /// Reloj para «hace 5 min» y los grupos; en pruebas, uno fijo.
  final DateTime Function()? reloj;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PaginaPerfilCampo(
      titulo: l10n.avisosTitulo,
      cuerpo: _Cuerpo(alAbrir: alAbrir, reloj: reloj ?? DateTime.now),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.alAbrir, required this.reloj});

  final void Function(Aviso aviso)? alAbrir;
  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BandejaCubit>();
    return BlocConsumer<BandejaCubit, BandejaEstado>(
      listenWhen: (a, b) =>
          (a.marcando && !b.marcando) ||
          (b.falloMarcar != null && a.falloMarcar != b.falloMarcar),
      listener: (context, estado) {
        // Con o sin fallo, la campana se entera de lo que quedó leído.
        context.read<BusDeCambios?>()?.avisarBandeja();
        final fallo = estado.falloMarcar;
        if (fallo == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallo.texto(l10n, l10n.avisosMarcarFallo))),
        );
      },
      builder: (context, estado) {
        switch (estado.fase) {
          case FaseBandeja.cargando:
            return const SingleChildScrollView(
              physics: NeverScrollableScrollPhysics(),
              child: EsqueletoBandejaAvisos(),
            );
          case FaseBandeja.error:
            return ListView(
              children: [
                EstadoErrorMarketplace(
                  titulo: l10n.avisosErrorTitulo,
                  detalle: l10n.avisosErrorDetalle,
                  sinConexion: estado.sinRed,
                  onReintentar: cubit.cargar,
                ),
              ],
            );
          case FaseBandeja.lista:
            return _Lista(estado: estado, alAbrir: alAbrir, ahora: reloj());
        }
      },
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.estado,
    required this.alAbrir,
    required this.ahora,
  });

  final BandejaEstado estado;
  final void Function(Aviso aviso)? alAbrir;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BandejaCubit>();
    final visibles = estado.visibles;
    final conPie = estado.hayMas || estado.errorPagina != null;
    final grupos = _grupos(visibles, ahora, l10n);
    final paleta = context.paleta;
    var orden = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: EspaciadoCampo.s),
        _Canales(estado: estado),
        if (estado.noLeidas > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const ValueKey('bandeja-marcar-todas'),
                onPressed: estado.marcando ? null : cubit.marcarTodasLeidas,
                style: TextButton.styleFrom(
                  foregroundColor: paleta.acentoTexto,
                  minimumSize: Size(
                    ObjetivoTactilCampo.minimo,
                    ChipCompactoCampo.ladoTactil(context),
                  ),
                  textStyle: TipografiaCampo.etiquetaCampo,
                ),
                icon: const Icon(Icons.done_all_rounded, size: 20),
                label: Text(l10n.bandejaMarcarTodas),
              ),
            ),
          ),
        if (estado.refrescando || estado.marcando)
          const LinearProgressIndicator(key: ValueKey('bandeja-refrescando')),
        Expanded(
          child: RefreshIndicator(
            onRefresh: cubit.cargar,
            child: CargaAlFinalCampo(
              hayMas: estado.hayMas,
              ocupado: estado.cargandoMas || estado.refrescando,
              conError: estado.errorPagina != null,
              alCargarMas: cubit.cargarMas,
              child: visibles.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        EstadoVacioMarketplace(
                          icono: Icons.notifications_none_rounded,
                          ilustracion: IlustracionCampo.vacioAvisos,
                          titulo: estado.canal == null
                              ? l10n.avisosVacioTitulo
                              : l10n.avisosVacioCanal,
                          detalle: estado.canal == null
                              ? l10n.avisosVacioDetalle
                              : null,
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        EspaciadoCampo.l,
                        EspaciadoCampo.s,
                        EspaciadoCampo.l,
                        EspaciadoCampo.xl +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        for (final grupo in grupos) ...[
                          _TituloGrupo(grupo.titulo),
                          for (final aviso in grupo.avisos)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: EspaciadoCampo.xs,
                              ),
                              child: AparicionMarketplace(
                                orden: orden++,
                                child: _FilaAviso(
                                  aviso: aviso,
                                  ahora: ahora,
                                  alTocar: () {
                                    cubit.marcarLeida(aviso);
                                    alAbrir?.call(aviso);
                                  },
                                ),
                              ),
                            ),
                        ],
                        if (conPie)
                          PieDePaginaCampo(
                            cargando: estado.cargandoMas,
                            error: estado.errorPagina?.texto(
                              l10n,
                              l10n.paginaFalloAvisos,
                            ),
                            onReintentar: cubit.cargarMas,
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  static List<({String titulo, List<Aviso> avisos})> _grupos(
    List<Aviso> avisos,
    DateTime ahora,
    AppLocalizations l10n,
  ) {
    DateTime dia(DateTime f) => DateTime(f.year, f.month, f.day);
    final hoy = dia(ahora);
    final ayer = hoy.subtract(const Duration(days: 1));
    final deHoy = <Aviso>[];
    final deAyer = <Aviso>[];
    final antes = <Aviso>[];
    for (final a in avisos) {
      final d = dia(a.creadaEn);
      if (!d.isBefore(hoy)) {
        deHoy.add(a);
      } else if (d == ayer) {
        deAyer.add(a);
      } else {
        antes.add(a);
      }
    }
    return [
      if (deHoy.isNotEmpty) (titulo: l10n.bandejaGrupoHoy, avisos: deHoy),
      if (deAyer.isNotEmpty) (titulo: l10n.bandejaGrupoAyer, avisos: deAyer),
      if (antes.isNotEmpty) (titulo: l10n.bandejaGrupoAntes, avisos: antes),
    ];
  }
}

/// Los canales en chips compactos, con la cifra de lo sin leer de cada uno.
class _Canales extends StatelessWidget {
  const _Canales({required this.estado});

  final BandejaEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BandejaCubit>();
    final bandeja = estado.bandeja;
    final total = CanalAviso.values.fold<int>(
      0,
      (suma, c) => suma + bandeja.noLeidasDelCanal(c),
    );
    return SizedBox(
      height:
          ChipCompactoCampo.ladoTactil(context) *
          MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4).scale(1),
      child: ListView(
        key: const ValueKey('bandeja-grupos'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
        children: [
          ChipCompactoCampo(
            key: const ValueKey('grupo-todos'),
            etiqueta: l10n.avisosTodos,
            seleccionado: estado.canal == null,
            contador: total,
            etiquetaContador: l10n.avisosSinLeerCantidad(total),
            alTocar: () => cubit.elegirCanal(null),
          ),
          for (final c in CanalAviso.values) ...[
            const SizedBox(width: EspaciadoCampo.s),
            ChipCompactoCampo(
              key: ValueKey('grupo-${c.codigo}'),
              etiqueta: c.nombre(l10n),
              icono: c.icono,
              seleccionado: estado.canal == c,
              contador: bandeja.noLeidasDelCanal(c),
              etiquetaContador: l10n.avisosSinLeerCantidad(
                bandeja.noLeidasDelCanal(c),
              ),
              alTocar: () => cubit.elegirCanal(c),
            ),
          ],
        ],
      ),
    );
  }
}

class _TituloGrupo extends StatelessWidget {
  const _TituloGrupo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: EspaciadoCampo.m,
        bottom: EspaciadoCampo.s,
      ),
      child: Semantics(
        header: true,
        child: Text(
          texto,
          style: TipografiaCampo.etiqueta.copyWith(
            color: context.paleta.textoSecundario,
          ),
        ),
      ),
    );
  }
}

/// La fila: icono del canal, título (peso medio, 2 líneas como máximo), el
/// canal en meta y la hora relativa a la derecha, que baja de línea si no
/// cabe. Lo sin leer lleva fondo sutil y un punto, además de la semántica.
class _FilaAviso extends StatelessWidget {
  const _FilaAviso({
    required this.aviso,
    required this.ahora,
    required this.alTocar,
  });

  final Aviso aviso;
  final DateTime ahora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final canal = aviso.canal;
    final cuando = FormatoMarketplace.hace(aviso.creadaEn, ahora);
    final noLeida = !aviso.leida;
    // La solicitud republicada tiene un texto propio de la app.
    final texto = aviso.esRepublicada
        ? l10n.avisoSolicitudRepublicadaTexto
        : aviso.esOperadorNoDisponible
        ? l10n.clienteOperadorNoDisponible
        : aviso.titulo;
    return Semantics(
      button: true,
      container: true,
      label:
          '${noLeida ? '${l10n.avisosSinLeer}. ' : ''}$texto. '
          '${canal.nombre(l10n)}. $cuando',
      excludeSemantics: true,
      onTap: alTocar,
      child: PresionableCampo(
        key: ValueKey('aviso-${aviso.id}'),
        onTap: alTocar,
        forma: BorderRadius.circular(RadioCampo.cuadro),
        color: noLeida ? paleta.acentoContenedor.withValues(alpha: 0.4) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.m,
              vertical: EspaciadoCampo.s,
            ),
            child: Row(
              children: [
                IconoBurbujaCampo(aviso.icono),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        texto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TipografiaCampo.tituloTarjeta.copyWith(
                          color: paleta.texto,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.xs),
                      Wrap(
                        spacing: EspaciadoCampo.s,
                        children: [
                          Text(
                            canal.nombre(l10n),
                            style: TipografiaCampo.minimo.copyWith(
                              color: paleta.textoSecundario,
                            ),
                          ),
                          Text(
                            cuando,
                            style: TipografiaCampo.minimo.copyWith(
                              color: paleta.textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (noLeida) ...[
                  const SizedBox(width: EspaciadoCampo.s),
                  Icon(
                    Icons.circle,
                    key: ValueKey('aviso-punto-${aviso.id}'),
                    size: 10,
                    color: paleta.ambar,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
