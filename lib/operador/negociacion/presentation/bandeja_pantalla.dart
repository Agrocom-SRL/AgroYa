import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/aparicion_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_error_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_vacio_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/ilustracion_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/carga_al_final_campo.dart';
import 'package:agroya/nucleo/ui/componentes/chip_compacto_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/icono_burbuja_campo.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_perfil_campo.dart';
import 'package:agroya/nucleo/ui/componentes/presionable_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/textos_canal.dart';
import 'package:agroya/operador/negociacion/presentation/bandeja_cubit.dart';

/// «Mis notificaciones»: los avisos de la cuenta, los no leídos primero, con
/// un grupo por canal. Página del operador con la cabecera de pasto
/// (`PaginaPerfilCampo`), los grupos en chips compactos (`ChipCompactoCampo`,
/// con la cifra ámbar de lo sin leer) y cada aviso en una fila blanca con la
/// casilla green-100 de su canal; lo sin leer va en negrita con el punto
/// ámbar (el 10 %: lo que pide atención). Sin push, esta lista es por donde llegan las
/// oleadas, las ofertas y los mensajes. Maestro-detalle: tocar un aviso lo
/// marca como leído y entrega [alAbrir] para que la app abra el recurso.
/// Los canales (silenciar, horario) se configuran desde el menú ⋮ del
/// perfil, no desde aquí.
class BandejaPantalla extends StatelessWidget {
  const BandejaPantalla({this.alAbrir, this.reloj, super.key});

  /// Qué hacer al tocar un aviso (abrir la solicitud, la oferta...). Sin él,
  /// solo se marca como leído.
  final void Function(Aviso aviso)? alAbrir;

  /// Reloj para «hace 5 min»; en pruebas, uno fijo.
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
    return BlocBuilder<BandejaCubit, BandejaEstado>(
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
            final visibles = estado.visibles;
            final conPie = estado.hayMas || estado.errorPagina != null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: EspaciadoCampo.s),
                _Grupos(estado: estado),
                if (estado.refrescando)
                  const LinearProgressIndicator(
                    key: ValueKey('bandeja-refrescando'),
                  ),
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
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                EspaciadoCampo.l,
                                EspaciadoCampo.m,
                                EspaciadoCampo.l,
                                EspaciadoCampo.xl,
                              ),
                              itemCount: visibles.length + (conPie ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: EspaciadoCampo.s),
                              itemBuilder: (context, i) => i == visibles.length
                                  ? PieDePaginaCampo(
                                      cargando: estado.cargandoMas,
                                      error: estado.errorPagina?.texto(
                                        AppLocalizations.of(context),
                                        AppLocalizations.of(
                                          context,
                                        ).paginaFalloAvisos,
                                      ),
                                      onReintentar: cubit.cargarMas,
                                    )
                                  : AparicionMarketplace(
                                      orden: i,
                                      child: _FilaAviso(
                                        aviso: visibles[i],
                                        ahora: reloj(),
                                        alTocar: () {
                                          cubit.marcarLeida(visibles[i]);
                                          alAbrir?.call(visibles[i]);
                                        },
                                      ),
                                    ),
                            ),
                    ),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

/// Los grupos por canal en chips compactos, con la cifra ámbar de lo sin
/// leer de cada uno. La fila mide el área táctil del operador (56, 72 en el
/// oscuro de campo) aunque la píldora visible sea chica.
class _Grupos extends StatelessWidget {
  const _Grupos({required this.estado});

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
    final etiqueta =
        '${canal.nombre(l10n)}. ${aviso.titulo}. '
        '${FormatoMarketplace.hace(aviso.creadaEn, ahora)}. '
        '${aviso.leida ? l10n.avisosLeida : l10n.avisosSinLeer}';
    return Semantics(
      button: true,
      label: etiqueta,
      excludeSemantics: true,
      onTap: alTocar,
      child: PresionableCampo(
        key: ValueKey('aviso-${aviso.id}'),
        onTap: alTocar,
        forma: BorderRadius.circular(RadioCampo.cuadro),
        borde: context.bordePerfil,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconoBurbujaCampo(canal.icono),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        aviso.titulo,
                        style: aviso.leida
                            ? EscalaPaginaCampo.secundario(
                                context,
                              ).copyWith(color: paleta.texto)
                            : EscalaPaginaCampo.tituloFila(context),
                      ),
                      const SizedBox(height: EspaciadoCampo.xs),
                      Text(
                        '${canal.nombre(l10n)} · '
                        '${FormatoMarketplace.hace(aviso.creadaEn, ahora)}',
                        style: TipografiaCampo.ayuda.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!aviso.leida) ...[
                  const SizedBox(width: EspaciadoCampo.s),
                  // El punto ámbar acompaña a la negrita y al texto
                  // semántico: no se depende solo del color.
                  Padding(
                    padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
                    child: Icon(
                      Icons.circle,
                      size: 10,
                      color: paleta.ambar,
                      semanticLabel: l10n.avisosSinLeer,
                    ),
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
