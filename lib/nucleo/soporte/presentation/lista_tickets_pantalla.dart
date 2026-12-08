import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/ui/estado_vacio_marketplace.dart';
import '../../marketplace/ui/formato_marketplace.dart';
import '../../marketplace/ui/superficie_marketplace.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/esqueleto_campo.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/filtro_chip_campo.dart';
import '../../ui/componentes/ilustracion_campo.dart';
import '../../ui/componentes/lista_paginada_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/soporte.dart';
import 'nuevo_ticket_pantalla.dart';
import 'ticket_detalle_pantalla.dart';
import 'tickets_cubit.dart';
import 'widgets_soporte.dart';

/// «Mis tickets»: los tickets de la persona, del más nuevo al más viejo, con
/// su estado y paginados por el servidor. Filtra por estado. Abrir uno lleva
/// a su conversación; al volver, la lista se actualiza.
class ListaTicketsPantalla extends StatelessWidget {
  const ListaTicketsPantalla({this.reloj = DateTime.now, super.key});

  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        TicketsCubit(context.read<SoporteRepositorio>())..cargar(),
    child: _Vista(reloj: reloj),
  );
}

class _Vista extends StatelessWidget {
  const _Vista({required this.reloj});

  final DateTime Function() reloj;

  Future<void> _abrir(BuildContext context, Widget pantalla) async {
    final cubit = context.read<TicketsCubit>();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
    await cubit.cargar(conservar: true);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<TicketsCubit>();
    final estado = context.watch<TicketsCubit>().state;
    final ahora = reloj();
    final sinRed = estado.falla is SinConexion;
    return PaginaPerfilCampo(
      titulo: t.soporteListaTitulo,
      etiquetaVolver: t.componentesVolver,
      pie: BotonPrimarioCampo(
        key: const Key('soporte-lista-escribir'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.soporteEscribir,
        icono: Icons.edit_outlined,
        onPressed: () => _abrir(context, const NuevoTicketPantalla()),
      ),
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              EspaciadoCampo.l,
              EspaciadoCampo.s,
              EspaciadoCampo.l,
              0,
            ),
            child: Wrap(
              spacing: EspaciadoCampo.s,
              children: [
                FiltroChipCampo(
                  key: const Key('soporte-filtro-todos'),
                  etiqueta: t.soporteFiltroTodos,
                  seleccionado: estado.filtro == null,
                  onTap: () => cubit.filtrar(null),
                ),
                for (final e in EstadoTicket.values)
                  FiltroChipCampo(
                    key: Key('soporte-filtro-${e.valor}'),
                    etiqueta: TextosSoporte.estado(t, e),
                    seleccionado: estado.filtro == e,
                    onTap: () => cubit.filtrar(e),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListaPaginadaCampo<TicketSoporte>(
              estado: EstadoListaPaginadaCampo(
                items: estado.tickets,
                cargandoInicial: estado.cargandoInicial,
                cargandoMas: estado.cargandoMas,
                hayMasPaginas: estado.hayMas,
                sinRed: sinRed,
                errorInicial: estado.falla == null || sinRed
                    ? null
                    : t.soporteListaError,
                errorPagina: estado.fallaPagina == null
                    ? null
                    : (estado.fallaPagina is SinConexion
                          ? t.paginaFalloSinConexion
                          : t.soporteListaErrorPagina),
              ),
              onRefrescar: () => cubit.cargar(conservar: true),
              onCargarMas: cubit.cargarMas,
              mostrarFin: false,
              esqueletoFila: const _EsqueletoTicket(),
              vacio: _Vacio(filtrado: estado.filtro != null),
              constructorItem: (context, ticket, _) => _TarjetaTicket(
                ticket: ticket,
                ahora: ahora,
                alToque: () =>
                    _abrir(context, TicketDetallePantalla(ticketId: ticket.id)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio({required this.filtrado});

  final bool filtrado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return EstadoVacioMarketplace(
      icono: Icons.confirmation_number_outlined,
      ilustracion: IlustracionCampo.vacioChat,
      titulo: filtrado
          ? t.soporteListaVacioFiltroTitulo
          : t.soporteListaVacioTitulo,
      detalle: filtrado
          ? t.soporteListaVacioFiltroDetalle
          : t.soporteListaVacioDetalle,
    );
  }
}

class _TarjetaTicket extends StatelessWidget {
  const _TarjetaTicket({
    required this.ticket,
    required this.ahora,
    required this.alToque,
  });

  final TicketSoporte ticket;
  final DateTime ahora;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cuando = FormatoMarketplace.hace(ticket.actualizadoEn, ahora);
    final categoria = TextosSoporte.categoria(t, ticket.categoria);
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      onTap: alToque,
      label: t.soporteTicketSemantica(
        ticket.asunto,
        categoria,
        TextosSoporte.estado(t, ticket.estado),
        cuando,
      ),
      child: SuperficieMarketplace(
        key: Key('soporte-ticket-${ticket.id}'),
        onTap: alToque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.asunto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TipografiaCampo.tituloTarjeta.copyWith(
                  color: paleta.texto,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                '$categoria · $cuando',
                style: TipografiaCampo.cuerpoSecundario.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ChipEstadoTicket(ticket.estado),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EsqueletoTicket extends StatelessWidget {
  const _EsqueletoTicket();

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 200),
          const SizedBox(height: EspaciadoCampo.s),
          EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario, ancho: 140),
          const SizedBox(height: EspaciadoCampo.s),
          const EsqueletoCampo(ancho: 96, alto: 28, radio: RadioCampo.capsula),
        ],
      ),
    ),
  );
}
