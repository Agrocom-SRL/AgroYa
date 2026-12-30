import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';

import 'package:agroya/nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';

import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import '../../../nucleo/notificaciones/presentation/refresco_por_cuenta.dart';
import '../../../nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../chat/presentation/chat_pantalla.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';

import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';
import 'package:agroya/nucleo/marketplace/ui/foto_remota.dart';

import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import '../../solicitudes/presentation/solicitud_detalle_pantalla.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';
import '../domain/comparador_ofertas.dart';
import '../domain/oferta_recibida.dart';
import '../domain/ofertas_repositorio.dart';
import 'alias_operadores.dart';
import 'hoja_contraoferta.dart';
import 'hoja_filtros_ofertas.dart';
import 'ofertas_cubit.dart';
import 'textos_orden.dart';

/// Comparar ofertas (handoff «AgroYa Cliente», 1i): las ofertas que los
/// operadores hicieron a una solicitud, una tarjeta por operador. El cliente
/// acepta y adjudica, contraoferta o rechaza; todo es en línea y lo confirma
/// el servidor, que decide qué procede (ADR 0016). La pantalla no replica
/// reglas de rondas, vigencias, cupo ni cola: ofrece lo que el estado de
/// cada oferta permite.
///
/// Antes de adjudicar no muestra nombre, teléfono ni foto del operador: cada
/// uno es «Operador A», «Operador B»… ([AliasOperadores]).
class OfertasPantalla extends StatelessWidget {
  const OfertasPantalla({required this.solicitudId, this.reloj, super.key});

  final String solicitudId;

  /// Reloj para el tiempo que le queda a cada oferta; en pruebas, uno fijo.
  final DateTime Function()? reloj;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OfertasCubit(
        ofertas: context.read<OfertasRepositorio>(),
        solicitudes: context.read<SolicitudesRepositorio>(),
        solicitudId: solicitudId,
      )..cargar(),
      // Con la pantalla abierta, un aviso de esta solicitud (oferta nueva o
      // contraoferta) la vuelve a leer en vez de sonar de nuevo.
      child: Builder(
        builder: (context) => MarcaPantallaAbierta(
          solicitudId: int.tryParse(solicitudId) ?? 0,
          pantalla: PantallaDeSolicitud.negociacion,
          child: SuscripcionASolicitud(
            solicitudId: int.tryParse(solicitudId) ?? 0,
            alRecargar: (_) => context.read<OfertasCubit>().actualizar(),
            child: _Vista(reloj: reloj ?? DateTime.now),
          ),
        ),
      ),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista({required this.reloj});

  final DateTime Function() reloj;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _alias = AliasOperadores();

  /// Estado de aprobación de la cuenta: solo para bloquear «Aceptar y
  /// adjudicar» con un aviso. Sin dato se toma como aprobada; si no lo está,
  /// el servidor responde `403 cuenta_no_aprobada` y la pantalla lo muestra.
  EstadoCuentaCliente _cuenta = EstadoCuentaCliente.aprobado;

  @override
  void initState() {
    super.initState();
    _leerCuenta();
  }

  Future<void> _leerCuenta() async {
    try {
      final cuenta = await context.read<CuentaRepositorio>().cuenta();
      if (mounted) setState(() => _cuenta = cuenta.estado);
    } on Object {
      // Sin dato: decide el servidor al responder.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final puedeVolver = ModalRoute.of(context)?.canPop ?? false;
    return RefrescoPorCuenta(
      alRefrescar: _leerCuenta,
      child: BlocConsumer<OfertasCubit, OfertasEstado>(
        listenWhen: (a, b) =>
            (!a.adjudicada && b.adjudicada) ||
            (a.aviso != b.aviso && b.aviso == AvisoOfertas.bloqueada),
        listener: (context, estado) {
          if (!estado.adjudicada) {
            unawaited(mostrarCuentaBloqueada(context, estado.mensajeAviso!));
            return;
          }
          HapticaCampo.confirmacion();
          // El operador quedó elegido: de aquí en adelante se sigue el trabajo.
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) =>
                  SolicitudDetallePantalla(solicitudId: estado.solicitud!.id),
            ),
          );
        },
        builder: (context, estado) {
          final cubit = context.read<OfertasCubit>();
          final s = estado.solicitud;
          if (estado.fase == FaseOfertas.lista) {
            _alias.registrar(estado.ofertas);
          }
          return Scaffold(
            backgroundColor: paleta.fondo,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // La banda de pasto con solo el título; lo que se compara
                // (la solicitud y tu precio) va debajo en pastillas blancas,
                // no apretado en la esquina.
                CabeceraPaginaCliente(
                  titulo: l10n.ofertasTitulo,
                  alVolver: puedeVolver
                      ? () => Navigator.of(context).maybePop()
                      : null,
                  pastillas: [
                    if (s != null) ...[
                      PastillaCabecera(
                        l10n.ofertasResumenSolicitud(
                          s.cultivo,
                          s.lote.nombre,
                          FormatoMarketplace.hectareas(s.hectareas),
                        ),
                        icono: Icons.landscape_outlined,
                      ),
                      PastillaCabecera(
                        '${l10n.ofertasTuPrecio}: ${l10n.ofertasBsHa(FormatoMarketplace.bsNumero(s.precioHaPropuesto))}',
                        icono: Icons.sell_outlined,
                        clave: const ValueKey('ofertas-tu-precio'),
                      ),
                    ],
                  ],
                ),
                Expanded(
                  child: VeloSuperiorDesplazableCampo(
                    child: switch (estado.fase) {
                      FaseOfertas.cargando => const _Cargando(),
                      FaseOfertas.error => EstadoFalla(
                        sinConexion: estado.sinConexion,
                        queNoCargo: l10n.ofertasLasOfertas,
                        alReintentar: cubit.cargar,
                      ),
                      FaseOfertas.noEncontrada => EstadoVacioMarketplace(
                        icono: Icons.search_off_rounded,
                        ilustracion: IlustracionCampo.noEncontrado,
                        titulo: l10n.ofertasEncontramosEstaSolicitud,
                        detalle: l10n.ofertasVuelveSolicitudesAbrelaNuevo,
                      ),
                      FaseOfertas.lista => _Lista(
                        estado: estado,
                        reloj: widget.reloj,
                        alias: _alias,
                        cuenta: _cuenta,
                      ),
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Lista extends StatefulWidget {
  const _Lista({
    required this.estado,
    required this.reloj,
    required this.alias,
    required this.cuenta,
  });

  final OfertasEstado estado;
  final DateTime Function() reloj;
  final AliasOperadores alias;
  final EstadoCuentaCliente cuenta;

  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  /// El operador cuya tarjeta está desplegada: una contraoferta reemplaza la
  /// oferta (cambia su id) y la tarjeta sigue abierta. Nulo = la primera.
  String? _desplegado;

  String _nombre(OfertaRecibida o) => AppLocalizations.of(
    context,
  ).ofertasAlias(widget.alias.letra(o.proveedor.id));

  OfertaRecibida? _abierta(List<OfertaRecibida> vigentes) {
    for (final o in vigentes) {
      if (o.proveedor.id == _desplegado) return o;
    }
    return vigentes.isEmpty ? null : vigentes.first;
  }

  Future<void> _aceptar(OfertaRecibida o, Solicitud s) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<OfertasCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(l10n.ofertasConfirmarTitulo(_nombre(o))),
        content: Text(
          l10n.ofertasConfirmarDetalle(
            FormatoMarketplace.bs(o.precioHa),
            FormatoMarketplace.bs(o.montoEstimado),
            FormatoMarketplace.hectareas(s.hectareas),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: Text(l10n.ofertasVolver),
          ),
          FilledButton(
            key: const ValueKey('confirmar-aceptar'),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: Text(l10n.ofertasConfirmarAdjudicar),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.aceptar(o);
  }

  Future<void> _contraofertar(OfertaRecibida o, Solicitud s) async {
    final cubit = context.read<OfertasCubit>();
    final escrita = await mostrarHojaContraoferta(
      context,
      alias: _nombre(o),
      ronda: o.numero + 1,
      suOferta: o.precioHa,
      tuPrecioInicial: s.precioHaPropuesto,
      hectareas: s.hectareas,
    );
    if (escrita == null) return;
    if (escrita.aceptar) {
      // Aceptar desde la hoja sigue el mismo camino que el botón de la
      // tarjeta: confirmación y la misma llamada.
      if (mounted) await _aceptar(o, s);
    } else {
      await cubit.contraofertar(
        o,
        escrita.precio,
        justificacionPrecio: escrita.mensaje,
      );
    }
  }

  /// Abre el chat de esta solicitud con la oferta citada en el campo (precio
  /// por hectárea y «¿Por qué este precio?», si la hay), listo para editar.
  /// El operador se muestra con su alias: aún no está adjudicado.
  void _preguntar(OfertaRecibida o, Solicitud s) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatConOperadorPantalla(
            solicitudId: s.id,
            titulo: _nombre(o),
            textoInicial: CitaDeOferta.texto(
              l10n,
              precioHa: o.precioHa,
              justificacion: o.justificacionPrecio,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _ordenar(OrdenOfertas actual) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<OfertasCubit>();
    final elegido = await mostrarSelectorOpcionesCampo<OrdenOfertas>(
      context: context,
      titulo: l10n.ofertasOrdenar,
      seleccionado: actual,
      opciones: [
        OpcionHojaCampo(
          valor: OrdenOfertas.recomendado,
          texto: OrdenOfertas.recomendado.etiquetaL10n(l10n),
          subtitulo: l10n.ofertasOrdenRecomendadoDetalle,
          icono: Icons.verified_outlined,
        ),
        OpcionHojaCampo(
          valor: OrdenOfertas.calificacion,
          texto: OrdenOfertas.calificacion.etiquetaL10n(l10n),
          icono: Icons.star_outline_rounded,
        ),
        OpcionHojaCampo(
          valor: OrdenOfertas.precio,
          texto: OrdenOfertas.precio.etiquetaL10n(l10n),
          icono: Icons.payments_outlined,
        ),
      ],
    );
    if (elegido != null) await cubit.ordenar(elegido);
  }

  Future<void> _filtrar(FiltrosOfertas actuales) async {
    final cubit = context.read<OfertasCubit>();
    final nuevos = await mostrarHojaFiltrosOfertas(context, inicial: actuales);
    if (nuevos != null) await cubit.aplicarFiltros(nuevos);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estado = widget.estado;
    final cubit = context.read<OfertasCubit>();
    final s = estado.solicitud!;
    final ahora = widget.reloj();
    final vigentes = estado.vigentes(ahora);
    final cerradas = estado.cerradas(ahora);
    final ancho = MediaQuery.sizeOf(context).width;
    final margen = ancho >= 600
        ? EspaciadoCampo.xl
        : EspaciadoCampo.margenCliente;
    final cerradaLaSolicitud = !s.estado.negociando;
    final abierta = cerradaLaSolicitud ? null : _abierta(vigentes);
    final avisoCuenta = switch (widget.cuenta) {
      EstadoCuentaCliente.aprobado => null,
      EstadoCuentaCliente.pendiente => l10n.ofertasCuentaPendiente,
      EstadoCuentaCliente.rechazado => l10n.ofertasCuentaRechazada,
      EstadoCuentaCliente.suspendido => l10n.ofertasCuentaSuspendida,
    };

    Widget separado(Widget hijo) => Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
      child: hijo,
    );

    final lista = RefreshIndicator(
      color: context.paleta.acentoTexto,
      onRefresh: cubit.actualizar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              margen,
              EspaciadoCampo.l,
              margen,
              EspaciadoCampo.xl + context.insetInferior,
            ),
            children: [
              if (avisoCuenta != null && !cerradaLaSolicitud)
                separado(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AvisoMarketplace(
                        key: const ValueKey('ofertas-aviso-cuenta'),
                        tono: TonoAviso.alerta,
                        icono: Icons.verified_user_outlined,
                        mensaje: avisoCuenta,
                      ),
                      if (widget.cuenta.puedeVerificar)
                        const BotonVerificarIdentidad(),
                    ],
                  ),
                ),
              if (estado.sinConexion)
                separado(
                  Semantics(
                    liveRegion: true,
                    child: AvisoMarketplace(
                      key: const ValueKey('ofertas-sin-red'),
                      tono: TonoAviso.alerta,
                      icono: Icons.wifi_off_rounded,
                      mensaje: l10n.ofertasSinRedAcciones,
                    ),
                  ),
                ),
              if (cerradaLaSolicitud)
                separado(
                  AvisoMarketplace(
                    key: const ValueKey('solicitud-cerrada'),
                    mensaje: switch (s.estado) {
                      EstadoSolicitud.expirada =>
                        l10n.ofertasSolicitudExpiroAbrelaNuevo,
                      EstadoSolicitud.cancelada => l10n.ofertasSolicitudCancelo,
                      _ => l10n.ofertasElegisteOperadorParaEsta,
                    },
                  ),
                ),
              if (!cerradaLaSolicitud &&
                  (vigentes.isNotEmpty || estado.filtros.hayFiltros))
                separado(
                  _BarraComparador(
                    cantidad: vigentes.length,
                    filtros: estado.filtros,
                    filtrando: estado.filtrando,
                    alOrdenar: () => _ordenar(estado.filtros.orden),
                    alFiltrar: () => _filtrar(estado.filtros),
                  ),
                ),
              if (vigentes.isEmpty && !cerradaLaSolicitud)
                _SinOfertas(
                  conFiltros: estado.filtros.hayFiltros,
                  alQuitar: () =>
                      cubit.aplicarFiltros(estado.filtros.sinFiltros()),
                )
              else if (!cerradaLaSolicitud)
                for (final o in vigentes)
                  separado(
                    _Tarjeta(
                      key: ValueKey('oferta-${o.id}'),
                      oferta: o,
                      solicitud: s,
                      ahora: ahora,
                      nombre: _nombre(o),
                      letra: widget.alias.letra(o.proveedor.id),
                      expandida: o.id == abierta?.id,
                      alExpandir: () {
                        HapticaCampo.seleccion();
                        setState(() => _desplegado = o.proveedor.id);
                      },
                      // Solo si el servidor dice «En conversación».
                      alPreguntar: o.puedeConversar
                          ? () => _preguntar(o, s)
                          : null,
                      acciones: _Acciones(
                        oferta: o,
                        nombre: _nombre(o),
                        ahora: ahora,
                        ocupada: estado.respondiendo != null,
                        respondiendoEsta: estado.respondiendo == o.id,
                        accion: estado.respondiendo == o.id
                            ? estado.accion
                            : null,
                        sinRed: estado.sinConexion,
                        cuentaAprobada: widget.cuenta.aprobada,
                        alAceptar: () => _aceptar(o, s),
                        alContraofertar: () => _contraofertar(o, s),
                        alRechazar: () => cubit.rechazar(o),
                      ),
                    ),
                  ),
              if (!cerradaLaSolicitud) const _NotaPrivacidad(),
              // Las fotos de la propiedad van al final: primero, las ofertas.
              if (s.lote.fotos.isNotEmpty) ...[
                const SizedBox(height: EspaciadoCampo.xl),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.galeriaFotosPropiedad,
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: context.paleta.textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                GaleriaTerreno(
                  key: const ValueKey('ofertas-fotos-propiedad'),
                  fotos: s.lote.fotos,
                  aspecto: 1.6,
                ),
              ],
              if (cerradas.isNotEmpty) ...[
                const SizedBox(height: EspaciadoCampo.xl),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.ofertasOfertasCerradas,
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: context.paleta.textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                for (final o in cerradas)
                  _FilaCerrada(oferta: o, nombre: _nombre(o)),
              ],
            ],
          ),
        ),
      ),
    );
    // El resultado de responder queda fijo sobre la lista: desde una tarjeta
    // de más abajo también se ve. La estructura es siempre la misma para que
    // la lista no pierda su posición cuando el aviso aparece o se va.
    return Column(
      children: [
        if (estado.aviso != null)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height / 3,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                margen,
                EspaciadoCampo.m,
                margen,
                EspaciadoCampo.s,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _AvisoRespuesta(estado: estado),
              ),
            ),
          ),
        Expanded(key: const ValueKey('ofertas-lista'), child: lista),
      ],
    );
  }
}

/// Una oferta como [TarjetaOfertaCampo]: letra, alias, calificación, dron,
/// pastillas de tipo y de estado, precio y total; desplegada, el detalle y
/// las acciones.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.oferta,
    required this.solicitud,
    required this.ahora,
    required this.nombre,
    required this.letra,
    required this.expandida,
    required this.alExpandir,
    required this.acciones,
    this.alPreguntar,
    super.key,
  });

  final OfertaRecibida oferta;
  final Solicitud solicitud;
  final DateTime ahora;
  final String nombre;
  final String letra;
  final bool expandida;
  final VoidCallback alExpandir;
  final Widget acciones;

  /// «Preguntar por este precio»; nulo si el servidor no permite conversar.
  final VoidCallback? alPreguntar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final o = oferta;
    final p = o.proveedor;
    final nota = p.calificaciones == 0
        ? null
        : p.calificacion.toStringAsFixed(1).replaceAll('.', ',');
    final (estadoTexto, estadoIcono, estadoTono) = _estadoNegociacion(l10n, o);
    return TarjetaOfertaCampo(
      letra: letra,
      titulo: nombre,
      calificacion: nota,
      cantidadCalificaciones: nota == null
          ? null
          : l10n.ofertasCantidadCalificaciones(p.calificaciones),
      textoSinCalificacion: l10n.ofertasSinCalificaciones,
      dron: p.dron,
      precio: FormatoMarketplace.bs(o.precioHa),
      unidadPrecio: l10n.ofertasPorHa,
      etiquetaTotal: l10n.ofertasTotal,
      total: FormatoMarketplace.bs(o.montoEstimado),
      etiquetaSemantica: l10n.ofertasResumenTarjeta(
        nombre,
        nota == null
            ? l10n.ofertasSinCalificaciones
            : l10n.ofertasCalificacionSemantica(nota, p.calificaciones),
        FormatoMarketplace.bs(o.precioHa),
        FormatoMarketplace.bs(o.montoEstimado),
        estadoTexto,
      ),
      pastillas: [
        ChipEstadoMarketplace(
          etiqueta: estadoTexto,
          icono: estadoIcono,
          tono: estadoTono,
        ),
        if (o.esDefinitiva)
          ChipEstadoMarketplace(
            etiqueta: l10n.ofertasEstadoUltimaRonda,
            icono: Icons.flag_outlined,
            tono: TonoEstado.alerta,
          ),
      ],
      expandida: expandida,
      alExpandir: alExpandir,
      textoVerOferta: l10n.ofertasVerOferta,
      claveVerOferta: ValueKey('ver-oferta-${o.id}'),
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Detalle(
            oferta: o,
            solicitud: solicitud,
            ahora: ahora,
            nombre: nombre,
          ),
          const SizedBox(height: EspaciadoCampo.l),
          if (alPreguntar != null) ...[
            BotonPreguntarPrecio(
              key: ValueKey('preguntar-precio-${o.id}'),
              onPressed: alPreguntar,
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
          acciones,
        ],
      ),
    );
  }

  /// La pastilla de estado tal como la dan los campos de la oferta (autor,
  /// tipo y número): quién habló último y en qué ronda.
  static (String, IconData, TonoEstado) _estadoNegociacion(
    AppLocalizations l10n,
    OfertaRecibida o,
  ) {
    if (o.autor == AutorOferta.cliente) {
      return (
        l10n.ofertasContraofertaRonda(o.numero),
        Icons.hourglass_top_rounded,
        TonoEstado.info,
      );
    }
    if (o.aceptaPropuesta) {
      return (
        l10n.ofertasAceptoPrecio,
        Icons.check_circle_outline_rounded,
        TonoEstado.exito,
      );
    }
    return (
      l10n.ofertasEstadoTeContraoferto(o.numero),
      Icons.reply_rounded,
      TonoEstado.neutro,
    );
  }
}

/// Lo que ayuda a decidir: cuánto se aparta de tu precio, el tanque, la
/// distancia, las cancelaciones, cuánto falta para que venza, por qué ese
/// precio, la nota, las fotos del dron y, si hubo rondas, cada precio.
class _Detalle extends StatelessWidget {
  const _Detalle({
    required this.oferta,
    required this.solicitud,
    required this.ahora,
    required this.nombre,
  });

  final OfertaRecibida oferta;
  final Solicitud solicitud;
  final DateTime ahora;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final o = oferta;
    final p = o.proveedor;
    final restante = o.restante(ahora);
    final dif = o.precioHa - solicitud.precioHaPropuesto;
    final comparacion = o.autor == AutorOferta.cliente
        ? null
        : o.aceptaPropuesta
        ? null
        : dif > Decimal.zero
        ? l10n.ofertasPideMasQuePrecio(FormatoMarketplace.bs(dif))
        : dif == Decimal.zero
        ? l10n.ofertasIgualaPrecio
        : l10n.ofertasOfreceMenosQuePrecio(FormatoMarketplace.bs(-dif));
    final lineas = <(IconData, String)>[
      if (comparacion != null) (Icons.compare_arrows_rounded, comparacion),
      if (p.dron.isNotEmpty && p.capacidadLitros != null)
        (
          Icons.flight_rounded,
          l10n.perfilPublicoDron(
            p.dron,
            FormatoMarketplace.numero(p.capacidadLitros!, decimales: 0),
          ),
        ),
      if (p.tasaCancelacion > 0)
        (
          Icons.event_busy_outlined,
          l10n.ofertasCanceloSusServicios((p.tasaCancelacion * 100).round()),
        ),
      if (restante != null)
        (
          Icons.timer_outlined,
          restante == Duration.zero
              ? l10n.ofertasOfertaVencio
              : l10n.ofertasVence(
                  FormatoMarketplace.duracionMinutos(restante.inMinutes),
                ),
        ),
    ];
    final estiloLinea = TipografiaCampo.ayuda.copyWith(color: paleta.texto);
    final estiloEtiqueta = TipografiaCampo.etiquetaCampo.copyWith(
      color: paleta.textoSecundario,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: paleta.borde),
        const SizedBox(height: EspaciadoCampo.m),
        for (final (icono, linea) in lineas)
          Padding(
            padding: const EdgeInsets.only(bottom: EspaciadoCampo.xs + 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, size: 18, color: paleta.textoSecundario),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(child: Text(linea, style: estiloLinea)),
              ],
            ),
          ),
        if (o.justificacionPrecio != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(l10n.ofertasPorQueEsePrecio, style: estiloEtiqueta),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            key: const ValueKey('justificacion-oferta'),
            o.justificacionPrecio!,
            style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
          ),
        ],
        if (o.nota != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            '«${o.nota}»',
            style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
          ),
        ],
        if (p.fotosDron.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Text(l10n.galeriaFotosDron, style: estiloEtiqueta),
          const SizedBox(height: EspaciadoCampo.s),
          TiraFotosCampo(
            key: ValueKey('fotos-dron-${o.id}'),
            claveBase: 'foto-dron-${o.id}',
            fotos: [
              for (final (i, f) in p.fotosDron.indexed)
                FotoGaleriaCampo(
                  imagen: (ajuste) => FotoRemota(
                    ruta: f.ruta,
                    descargar: context.read<ChatRepositorio>().archivo,
                    ajuste: ajuste,
                    conMarco: false,
                  ),
                  miniatura: (ajuste) => FotoRemota(
                    ruta: f.rutaParaLista,
                    descargar: context.read<ChatRepositorio>().archivo,
                    ajuste: ajuste,
                    conMarco: false,
                  ),
                  descripcion:
                      '${l10n.galeriaFotoNumero(i + 1, p.fotosDron.length)}: '
                      '${l10n.ofertasFotoDelDron(p.dron)}',
                ),
            ],
          ),
        ],
        if (o.ronda.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Text(l10n.ofertasRondas, style: estiloEtiqueta),
          const SizedBox(height: EspaciadoCampo.s),
          HistorialRondasCampo(
            key: ValueKey('historial-${o.id}'),
            rondas: [
              // El `historial` del servidor ya trae la oferta actual; el
              // demo no. Se agrega solo si falta, para no repetir la ronda
              // (y su key) en la lista.
              for (final r in [...o.ronda.where((r) => r.id != o.id), o])
                RondaHistorialCampo(
                  numero: r.numero,
                  autor: r.autor == AutorOferta.cliente
                      ? AutorRonda.cliente
                      : AutorRonda.operador,
                  quien: r.autor == AutorOferta.cliente
                      ? l10n.ofertasTu
                      : nombre,
                  precioHa: FormatoMarketplace.bsNumero(r.precioHa),
                  total: FormatoMarketplace.bsNumero(r.montoEstimado),
                  // La del operador que espera tu respuesta.
                  vigente:
                      identical(r, o) &&
                      r.autor != AutorOferta.cliente &&
                      o.esperaAlCliente(ahora),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Las acciones de la tarjeta desplegada: «Aceptar y adjudicar»
/// (principal), «Contraofertar» (secundario) y «Rechazar» (texto). Si la
/// respuesta le toca al operador, solo se dice que se espera. Sin red o
/// mientras viaja una respuesta, las acciones quedan bloqueadas.
class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.oferta,
    required this.nombre,
    required this.ahora,
    required this.ocupada,
    required this.respondiendoEsta,
    required this.accion,
    required this.sinRed,
    required this.cuentaAprobada,
    required this.alAceptar,
    required this.alContraofertar,
    required this.alRechazar,
  });

  final OfertaRecibida oferta;
  final String nombre;
  final DateTime ahora;
  final bool ocupada;
  final bool respondiendoEsta;
  final AccionOferta? accion;
  final bool sinRed;
  final bool cuentaAprobada;
  final VoidCallback alAceptar;
  final VoidCallback alContraofertar;
  final VoidCallback alRechazar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final o = oferta;
    if (!o.esperaAlCliente(ahora)) {
      return Semantics(
        liveRegion: true,
        child: Container(
          key: ValueKey('esperando-${o.id}'),
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.m,
            vertical: EspaciadoCampo.m,
          ),
          decoration: BoxDecoration(
            color: paleta.infoContenedor,
            borderRadius: BorderRadius.circular(RadioCampo.media),
          ),
          child: Row(
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                size: 18,
                color: paleta.sobreInfoContenedor,
              ),
              const SizedBox(width: EspaciadoCampo.s),
              Expanded(
                child: Text(
                  l10n.ofertasEsperandoRespuesta(nombre),
                  style: TipografiaCampo.etiquetaCampo.copyWith(
                    color: paleta.sobreInfoContenedor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final bloqueada = ocupada || sinRed;
    final apilar = MediaQuery.textScalerOf(context).scale(10) / 10 >= 1.3;
    final contraofertar = o.esDefinitiva
        ? null
        : BotonSecundarioCampo(
            key: ValueKey('contraofertar-${o.id}'),
            texto: l10n.ofertasContraofertar,
            anchoCompleto: true,
            enviando: accion == AccionOferta.contraofertar,
            textoEnviando: l10n.envioContraofertando,
            onPressed: bloqueada || !cuentaAprobada ? null : alContraofertar,
          );
    final rechazar = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: ObjetivoTactilCampo.minimo),
      child: TextButton(
        key: ValueKey('rechazar-${o.id}'),
        onPressed: bloqueada ? null : alRechazar,
        style: TextButton.styleFrom(
          foregroundColor: paleta.textoSecundario,
          minimumSize: const Size(64, ObjetivoTactilCampo.minimo),
          textStyle: TipografiaCampo.etiquetaCampo,
        ),
        child: accion == AccionOferta.rechazar
            ? Text(l10n.envioRechazando, textAlign: TextAlign.center)
            : Text(l10n.ofertasRechazar, textAlign: TextAlign.center),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonPrimarioCampo(
          key: ValueKey('aceptar-${o.id}'),
          texto: l10n.ofertasAceptarYAdjudicar,
          anchoCompleto: true,
          enviando: accion == AccionOferta.aceptar,
          textoEnviando: l10n.envioAceptando,
          onPressed: bloqueada || !cuentaAprobada ? null : alAceptar,
        ),
        const SizedBox(height: EspaciadoCampo.s - 2),
        if (contraofertar == null)
          rechazar
        else if (apilar) ...[
          contraofertar,
          const SizedBox(height: EspaciadoCampo.s - 2),
          rechazar,
        ] else
          // «Contraofertar» lleva más texto que «Rechazar»: 3 a 2 para que
          // no se corte en un teléfono chico.
          Row(
            children: [
              Expanded(flex: 3, child: contraofertar),
              const SizedBox(width: EspaciadoCampo.s),
              Expanded(flex: 2, child: rechazar),
            ],
          ),
        if (o.esDefinitiva)
          Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
            child: Text(
              l10n.ofertasUltimaRondaSoloPuedes,
              textAlign: TextAlign.center,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
      ],
    );
  }
}

/// «3 ofertas», el control de orden y el de filtros. El orden vive solo
/// aquí; la hoja de filtros no lo repite.
class _BarraComparador extends StatelessWidget {
  const _BarraComparador({
    required this.cantidad,
    required this.filtros,
    required this.filtrando,
    required this.alOrdenar,
    required this.alFiltrar,
  });

  final int cantidad;
  final FiltrosOfertas filtros;
  final bool filtrando;
  final VoidCallback alOrdenar;
  final VoidCallback alFiltrar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final estiloBoton = TextButton.styleFrom(
      foregroundColor: paleta.acentoTexto,
      minimumSize: const Size(0, ObjetivoTactilCampo.minimo),
      padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
      textStyle: TipografiaCampo.etiquetaCampo,
    );
    final orden = filtros.orden.etiquetaL10n(l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.ofertasCantidad(cantidad),
                key: const ValueKey('ofertas-cantidad'),
                style: TipografiaCampo.etiquetaCampo.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
            Wrap(
              children: [
                Semantics(
                  button: true,
                  label: l10n.ofertasOrdenSemantica(orden),
                  excludeSemantics: true,
                  child: TextButton.icon(
                    key: const ValueKey('abrir-orden'),
                    onPressed: alOrdenar,
                    style: estiloBoton,
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: Text(orden),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('abrir-filtros'),
                  onPressed: alFiltrar,
                  style: estiloBoton,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(
                    filtros.hayFiltros
                        ? l10n.ofertasFiltrosConActivos(filtros.activos)
                        : l10n.ofertasFiltros,
                  ),
                ),
              ],
            ),
          ],
        ),
        if (filtrando)
          Semantics(
            liveRegion: true,
            label: l10n.ofertasActualizandoLista,
            child: const LinearProgressIndicator(
              key: ValueKey('filtrando-ofertas'),
            ),
          ),
      ],
    );
  }
}

/// «Verás el nombre y teléfono del operador cuando adjudiques.»
class _NotaPrivacidad extends StatelessWidget {
  const _NotaPrivacidad();

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Padding(
      key: const ValueKey('ofertas-nota-privacidad'),
      padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: paleta.textoSecundario,
          ),
          const SizedBox(width: EspaciadoCampo.s),
          Expanded(
            child: Text(
              AppLocalizations.of(context).ofertasNotaPrivacidad,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoRespuesta extends StatelessWidget {
  const _AvisoRespuesta({required this.estado});

  final OfertasEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (tono, icono, mensaje) = switch (estado.aviso!) {
      AvisoOfertas.contraofertaEnviada => (
        TonoAviso.info,
        Icons.send_rounded,
        l10n.ofertasEnviamosContraofertaOperadorTiene,
      ),
      AvisoOfertas.rechazada => (
        TonoAviso.info,
        Icons.block_rounded,
        l10n.ofertasRechazasteOfertaLasDemas,
      ),
      AvisoOfertas.cambio => (
        TonoAviso.alerta,
        Icons.update_rounded,
        l10n.ofertasCambioMientrasDecidias(
          estado.mensajeAviso ?? l10n.ofertasOfertaCambio,
        ),
      ),
      AvisoOfertas.noDisponible => (
        TonoAviso.alerta,
        Icons.update_rounded,
        !estado.ofertas.any((o) => o.estado == EstadoOferta.vigente)
            ? l10n.clienteOperadorNoDisponible
            : l10n.clienteOperadorNoDisponibleElige,
      ),
      AvisoOfertas.bloqueada => (
        TonoAviso.error,
        Icons.error_outline_rounded,
        estado.mensajeAviso!,
      ),
      AvisoOfertas.sinConexion => (
        TonoAviso.error,
        Icons.wifi_off_rounded,
        l10n.ofertasSinConexionEnviamosRespuesta,
      ),
      AvisoOfertas.nuevaOferta => (
        TonoAviso.info,
        Icons.notifications_active_outlined,
        l10n.ofertasNuevaOferta,
      ),
      AvisoOfertas.error => (
        TonoAviso.error,
        Icons.error_outline_rounded,
        estado.mensajeAviso ?? l10n.ofertasPudimosEnviarRespuesta,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: AvisoMarketplace(
        key: const ValueKey('aviso-respuesta'),
        tono: tono,
        icono: icono,
        mensaje: mensaje,
      ),
    );
  }
}

class _SinOfertas extends StatelessWidget {
  const _SinOfertas({required this.conFiltros, required this.alQuitar});

  final bool conFiltros;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (conFiltros) {
      return EstadoVacioMarketplace(
        key: const ValueKey('sin-resultados-filtros'),
        icono: Icons.filter_alt_off_outlined,
        ilustracion: IlustracionCampo.sinResultados,
        titulo: l10n.ofertasSinResultadosTitulo,
        detalle: l10n.ofertasSinResultadosDetalle,
        etiquetaAccion: l10n.ofertasFiltrosQuitar,
        alAccion: alQuitar,
      );
    }
    return EstadoVacioMarketplace(
      icono: Icons.hourglass_empty_rounded,
      ilustracion: IlustracionCampo.vacioOfertas,
      titulo: l10n.ofertasTodaviaHayOfertas,
      detalle: l10n.ofertasLosOperadoresYaVen,
    );
  }
}

/// Una oferta que ya no se puede responder (rechazada, vencida, retirada),
/// con el alias del operador.
class _FilaCerrada extends StatelessWidget {
  const _FilaCerrada({required this.oferta, required this.nombre});

  final OfertaRecibida oferta;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    // Ocupa su propia línea: no cabe junto al precio.
    final estado = oferta.noDisponible
        ? null
        : oferta.estado == EstadoOferta.vigente
        ? l10n.ofertasVencida
        : oferta.estado.etiqueta;
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.l,
          vertical: EspaciadoCampo.m,
        ),
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          border: Border.all(color: paleta.bordeTarjeta),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                  Text(
                    l10n.ofertasRonda(
                      FormatoMarketplace.bs(oferta.precioHa),
                      oferta.numero,
                    ),
                    style: TipografiaCampo.metadato.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                  if (oferta.noDisponible)
                    Text(
                      l10n.clienteOperadorNoDisponible,
                      style: TipografiaCampo.etiquetaCampo.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                ],
              ),
            ),
            if (estado != null) ...[
              const SizedBox(width: EspaciadoCampo.s),
              Text(
                estado,
                style: TipografiaCampo.etiquetaCampo.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    physics: NeverScrollableScrollPhysics(),
    padding: EdgeInsets.all(EspaciadoCampo.margenCliente),
    child: EsqueletoColumnaCampo(
      hijos: [
        EsqueletoFiltrosCampo(cantidad: 2),
        EsqueletoTarjetaOfertaCampo(),
        EsqueletoTarjetaOfertaCampo(),
      ],
    ),
  );
}
