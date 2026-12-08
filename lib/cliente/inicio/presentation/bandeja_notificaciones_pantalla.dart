import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/bandeja_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/notificacion.dart';
import 'package:agroya/cliente/inicio/presentation/bandeja_cubit.dart';
import 'package:agroya/cliente/solicitudes/presentation/abrir_solicitud.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';

/// Bandeja de notificaciones: los mensajes entre cliente y operador y los
/// avisos del sistema, los más recientes primero y agrupados por día. Lee
/// [BandejaRepositorio] del contexto. Abrir un aviso lo marca como leído.
class BandejaNotificacionesPantalla extends StatelessWidget {
  const BandejaNotificacionesPantalla({this.reloj = DateTime.now, super.key});

  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          BandejaCubit(context.read<BandejaRepositorio>())..cargar(),
      child: _Vista(reloj: reloj),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({required this.reloj});

  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final estado = context.watch<BandejaCubit>().state;
    final hayNoLeidas = estado is BandejaLista && estado.noLeidas > 0;
    final navegador = Navigator.of(context);
    // La banda de pasto de las páginas de información, con solo el título;
    // «Marcar todas como leídas» baja al cuerpo, junto a los filtros.
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraVerdeCampo(
            titulo: t.bandejaTitulo,
            conPasto: true,
            ladoVolver: _ladoTactil(context),
            alVolver: navegador.canPop() ? () => navegador.maybePop() : null,
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.media,
              ),
              child: switch (estado) {
                BandejaCargando() => const _Cargando(key: ValueKey('cargando')),
                BandejaError(:final sinConexion) => EstadoErrorMarketplace(
                  key: const ValueKey('error'),
                  titulo: t.bandejaErrorTitulo,
                  detalle: t.bandejaErrorDetalle,
                  sinConexion: sinConexion,
                  onReintentar: context.read<BandejaCubit>().cargar,
                ),
                BandejaLista() => _Lista(
                  key: const ValueKey('lista'),
                  estado: estado,
                  ahora: reloj(),
                  hayNoLeidas: hayNoLeidas,
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Lado táctil de los controles: 48 en el cliente, 56 en el operador (con
/// guantes).
double _ladoTactil(BuildContext context) =>
    context.temaCampo.flavor == Flavor.operador
    ? ObjetivoTactilCampo.guantes
    : ObjetivoTactilCampo.minimo;

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: EsqueletoBandejaAvisos(),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.estado,
    required this.ahora,
    required this.hayNoLeidas,
    super.key,
  });

  final BandejaLista estado;
  final DateTime ahora;
  final bool hayNoLeidas;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<BandejaCubit>();
    final visibles = [...estado.visibles]
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: EspaciadoCampo.s),
        _Filtros(actual: estado.filtro, alElegir: cubit.filtrar),
        if (hayNoLeidas)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const Key('bandeja-marcar-todas'),
                onPressed: cubit.marcarTodasLeidas,
                style: TextButton.styleFrom(
                  foregroundColor: context.paleta.acentoTexto,
                  minimumSize: Size(
                    ObjetivoTactilCampo.minimo,
                    _ladoTactil(context),
                  ),
                  textStyle: TipografiaCampo.etiquetaCampo,
                ),
                icon: const Icon(Icons.done_all_rounded, size: 20),
                label: Text(t.bandejaMarcarTodas),
              ),
            ),
          ),
        Expanded(
          child: visibles.isEmpty
              ? _Vacia(filtro: estado.filtro)
              : CargaAlFinalCampo(
                  hayMas: estado.hayMas,
                  ocupado: estado.cargandoMas,
                  conError: estado.errorPagina != null,
                  alCargarMas: cubit.cargarMas,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      EspaciadoCampo.l,
                      EspaciadoCampo.s,
                      EspaciadoCampo.l,
                      EspaciadoCampo.xl + context.insetInferior,
                    ),
                    children: EntradaCampo.escalonar([
                      for (final grupo in _grupos(visibles, ahora, t)) ...[
                        _TituloGrupo(grupo.titulo),
                        SuperficieMarketplace(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < grupo.avisos.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    indent: EspaciadoCampo.l,
                                    endIndent: EspaciadoCampo.l,
                                    color: context.paleta.borde,
                                  ),
                                _Fila(
                                  aviso: grupo.avisos[i],
                                  ahora: ahora,
                                  alToque: () {
                                    cubit.abrir(grupo.avisos[i]);
                                    _abrirDestino(context, grupo.avisos[i]);
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.m),
                      ],
                      if (estado.hayMas || estado.errorPagina != null)
                        PieDePaginaCampo(
                          cargando: estado.cargandoMas,
                          error: estado.errorPagina?.texto(
                            AppLocalizations.of(context),
                            AppLocalizations.of(context).paginaFalloAvisos,
                          ),
                          onReintentar: cubit.cargarMas,
                        ),
                    ]),
                  ),
                ),
        ),
      ],
    );
  }

  /// El aviso `ticket_respondido` (`recurso_tipo` `ticket`) abre la
  /// conversación del ticket; `verificacion_rechazada` (`recurso_tipo`
  /// `documento`) abre la verificación de identidad para volver a tomar la
  /// foto; las solicitudes abren por su estado; el resto solo se marca como
  /// leído.
  static void _abrirDestino(BuildContext context, Notificacion aviso) {
    final destino = aviso.destino;
    if (destino != null &&
        destino.tipo == 'documento' &&
        BotonVerificarIdentidad.disponible(context)) {
      abrirVerificacion(context);
      return;
    }
    // Una solicitud (o su oferta) abre lo que dice su estado hoy; un mensaje
    // de una persona abre el chat de esa solicitud.
    if (destino != null &&
        (destino.tipo == 'solicitud' || destino.tipo == 'oferta')) {
      unawaited(
        abrirSolicitudPorEstado(context, destino.id, mensaje: aviso.esMensaje),
      );
      return;
    }
    if (destino == null || destino.tipo != 'ticket') return;
    if (context.read<SoporteRepositorio?>() == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TicketDetallePantalla(ticketId: destino.id),
      ),
    );
  }

  static List<({String titulo, List<Notificacion> avisos})> _grupos(
    List<Notificacion> avisos,
    DateTime ahora,
    AppLocalizations t,
  ) {
    DateTime dia(DateTime f) => DateTime(f.year, f.month, f.day);
    final hoy = dia(ahora);
    final ayer = hoy.subtract(const Duration(days: 1));
    final hoyLista = <Notificacion>[];
    final ayerLista = <Notificacion>[];
    final antes = <Notificacion>[];
    for (final a in avisos) {
      final d = dia(a.fecha);
      if (!d.isBefore(hoy)) {
        hoyLista.add(a);
      } else if (d == ayer) {
        ayerLista.add(a);
      } else {
        antes.add(a);
      }
    }
    return [
      if (hoyLista.isNotEmpty) (titulo: t.bandejaGrupoHoy, avisos: hoyLista),
      if (ayerLista.isNotEmpty) (titulo: t.bandejaGrupoAyer, avisos: ayerLista),
      if (antes.isNotEmpty) (titulo: t.bandejaGrupoAntes, avisos: antes),
    ];
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.actual, required this.alElegir});

  final FiltroBandeja actual;
  final ValueChanged<FiltroBandeja> alElegir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final opciones = [
      (FiltroBandeja.todas, t.bandejaFiltroTodas),
      (FiltroBandeja.mensajes, t.bandejaFiltroMensajes),
      (FiltroBandeja.sistema, t.bandejaFiltroSistema),
    ];
    // Las cápsulas livianas de las listas: elegida en green-100 con borde
    // del acento (nunca un bloque verde oscuro).
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: EspaciadoCampo.s,
          children: [
            for (final (filtro, etiqueta) in opciones)
              FiltroChipCampo(
                key: Key('bandeja-filtro-${filtro.name}'),
                etiqueta: etiqueta,
                seleccionado: filtro == actual,
                alto: _ladoTactil(context),
                onTap: () => alElegir(filtro),
              ),
          ],
        ),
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

class _Fila extends StatelessWidget {
  const _Fila({
    required this.aviso,
    required this.ahora,
    required this.alToque,
  });

  final Notificacion aviso;
  final DateTime ahora;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cuando = FormatoMarketplace.hace(aviso.fecha, ahora);
    final noLeida = !aviso.leida;
    final remitente = switch (aviso.origen) {
      OrigenPersona(:final nombre) => nombre,
      OrigenSistema() => t.bandejaOrigenSistema,
    };
    return Semantics(
      button: true,
      container: true,
      label:
          '${noLeida ? '${t.bandejaNoLeida}. ' : ''}$remitente. '
          '${aviso.titulo}. ${aviso.cuerpo}. $cuando',
      excludeSemantics: true,
      onTap: alToque,
      child: InkWell(
        key: Key('bandeja-aviso-${aviso.id}'),
        onTap: alToque,
        borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(origen: aviso.origen),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        aviso.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TipografiaCampo.tituloTarjeta.copyWith(
                          color: paleta.texto,
                          fontWeight: noLeida
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      if (aviso.cuerpo.isNotEmpty) ...[
                        const SizedBox(height: EspaciadoCampo.xs),
                        Text(
                          aviso.cuerpo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      cuando,
                      style: TipografiaCampo.cifraSecundaria.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    if (noLeida)
                      Container(
                        key: Key('bandeja-punto-${aviso.id}'),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: paleta.ambar,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 10),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.origen});

  final OrigenNotificacion origen;

  static String _iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    final primera = partes.first.isEmpty ? '' : partes.first[0];
    final segunda = partes.length > 1 ? partes[1][0] : '';
    return (primera + segunda).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: switch (origen) {
        OrigenSistema() => Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.eco_outlined,
            size: 22,
            color: paleta.sobreAcentoContenedor,
          ),
        ),
        OrigenPersona(:final nombre) => Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            shape: BoxShape.circle,
          ),
          child: Text(
            _iniciales(nombre),
            style: TipografiaCampo.tituloTarjeta.copyWith(
              color: paleta.sobreAcentoContenedor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      },
    );
  }
}

class _Vacia extends StatelessWidget {
  const _Vacia({required this.filtro});

  final FiltroBandeja filtro;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (icono, titulo, detalle, ilustracion) = switch (filtro) {
      FiltroBandeja.todas => (
        Icons.notifications_none_rounded,
        t.bandejaVacioTitulo,
        t.bandejaVacioDetalle,
        IlustracionCampo.vacioAvisos,
      ),
      FiltroBandeja.mensajes => (
        Icons.chat_bubble_outline_rounded,
        t.bandejaVacioMensajesTitulo,
        t.bandejaVacioMensajesDetalle,
        IlustracionCampo.vacioChat,
      ),
      FiltroBandeja.sistema => (
        Icons.eco_outlined,
        t.bandejaVacioSistemaTitulo,
        t.bandejaVacioSistemaDetalle,
        IlustracionCampo.vacioAvisos,
      ),
    };
    return EstadoVacioMarketplace(
      icono: icono,
      ilustracion: ilustracion,
      titulo: titulo,
      detalle: detalle,
    );
  }
}
