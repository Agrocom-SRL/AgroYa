import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/solicitud_detalle_comun.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/disposicion_lotes.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/cliente/calificar/domain/calificacion_repositorio.dart';
import 'package:agroya/cliente/calificar/presentation/calificar_pantalla.dart';
import 'package:agroya/cliente/comun/presentation/cabecera_pagina_cliente.dart';

import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';

import 'package:agroya/cliente/comun/presentation/fila_dato.dart';
import 'package:agroya/cliente/comun/presentation/hoja_precio.dart';
import 'package:agroya/cliente/comun/presentation/insignia_estado_solicitud.dart';
import 'package:agroya/cliente/comun/presentation/linea_tiempo_solicitud.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_pantalla.dart';
import 'package:agroya/cliente/problema/domain/problema_repositorio.dart';
import 'package:agroya/cliente/problema/presentation/reportar_problema_pantalla.dart';
import 'package:agroya/cliente/chat/presentation/chat_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/destino_cliente.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/nuevo_ticket_pantalla.dart';
import 'package:agroya/nucleo/trabajo/presentation/seccion_avances.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/trabajo/presentation/hoja_rescision.dart';
import 'package:agroya/nucleo/trabajo/presentation/secciones_trabajo.dart';
import 'package:agroya/cliente/solicitudes/presentation/abrir_solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/cliente/solicitudes/presentation/editar_solicitud_pantalla.dart';
import 'package:agroya/cliente/solicitudes/presentation/republicar_solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_cubit.dart';

/// Detalle de una solicitud y, desde que se adjudica, de su trabajo (ADR
/// 0061): en qué está, qué se pidió, el operador con su contacto y sus
/// mensajes, lo acordado, y la acción que corresponde a su estado (ver las
/// ofertas, calificar o volver a abrirla). «Trabajo terminado» lo marca el
/// operador; aquí se puede rescindir o reportar un problema.
class SolicitudDetallePantalla extends StatelessWidget {
  const SolicitudDetallePantalla({
    required this.solicitudId,
    this.ofrecerCalificar = false,
    super.key,
  });

  final String solicitudId;

  /// Se llega desde un aviso: si el trabajo ya terminó y falta calificar,
  /// abre la calificación. Si termina con la pantalla abierta, la abre
  /// siempre.
  final bool ofrecerCalificar;

  /// Terminado y con la calificación del cliente pendiente. Lo dice el
  /// servidor (`calificacion`); la app no calcula el plazo.
  static bool _faltaCalificar(Solicitud? s) =>
      s != null &&
      s.estado == EstadoSolicitud.finalizada &&
      s.calificacion.puedeCalificar &&
      s.puntajeDelCliente == null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => SolicitudDetalleCubit(
        solicitudes: context.read<SolicitudesRepositorio>(),
        problemas: context.read<ProblemaRepositorio>(),
        calificaciones: context.read<CalificacionRepositorio>(),
        solicitudId: solicitudId,
      ),
      child: Builder(
        builder: (context) => _conMarca(
          SuscripcionASolicitud(
            solicitudId: int.tryParse(solicitudId) ?? 0,
            alRecargar: (_) => context.read<SolicitudDetalleCubit>().recargar(),
            child: BlocConsumer<SolicitudDetalleCubit, SolicitudDetalleEstado>(
              listenWhen: (a, b) =>
                  (a.fallo != b.fallo && b.fallo == FalloAccion.bloqueada) ||
                  (_faltaCalificar(b.solicitud) &&
                      !_faltaCalificar(a.solicitud) &&
                      (a.solicitud != null || ofrecerCalificar)),
              listener: (context, estado) {
                if (estado.fallo == FalloAccion.bloqueada) {
                  unawaited(
                    mostrarCuentaBloqueada(context, estado.mensajeFallo!),
                  );
                  return;
                }
                if (ModalRoute.of(context)?.isCurrent != true) return;
                // Reemplaza al trabajo: no quedan dos pantallas apiladas.
                unawaited(
                  abrirCalificar(context, estado.solicitud!, reemplazar: true),
                );
              },
              builder: (context, estado) => Scaffold(
                // Listo: el mapa va a sangre y el botón de volver flota encima;
                // mientras carga, si falla o no existe, la banda de pasto con el
                // título y la flecha de volver.
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (estado.fase != FaseDetalle.listo)
                      CabeceraPaginaCliente(titulo: l10n.solicitudesSolicitud),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: MovimientoCampo.duracion(
                          context,
                          MovimientoCampo.media,
                        ),
                        switchInCurve: MovimientoCampo.entrada,
                        child: switch (estado.fase) {
                          FaseDetalle.cargando => const _Cargando(
                            key: ValueKey('carga'),
                          ),
                          FaseDetalle.error => EstadoFalla(
                            key: const ValueKey('error'),
                            sinConexion: estado.sinConexion,
                            queNoCargo: l10n.solicitudesSolicitud2,
                            alReintentar: context
                                .read<SolicitudDetalleCubit>()
                                .reintentar,
                          ),
                          FaseDetalle.noEncontrado => EstadoVacioMarketplace(
                            key: ValueKey('no-encontrado'),
                            icono: Icons.search_off_rounded,
                            ilustracion: IlustracionCampo.noEncontrado,
                            titulo: l10n.solicitudesEncontramosEstaSolicitud,
                            detalle:
                                l10n.solicitudesVuelveSolicitudesAbrelaNuevo,
                          ),
                          FaseDetalle.listo => _Contenido(
                            key: const ValueKey('contenido'),
                            estado: estado,
                          ),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Con el trabajo a la vista, sus avisos no interrumpen.
  Widget _conMarca(Widget hijo) => MarcaPantallaAbierta(
    solicitudId: int.tryParse(solicitudId) ?? 0,
    pantalla: PantallaDeSolicitud.trabajo,
    child: hijo,
  );
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.estado, super.key});

  final SolicitudDetalleEstado estado;

  void _verOfertas(BuildContext context, Solicitud s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OfertasPantalla(solicitudId: s.id),
      ),
    );
  }

  void _mensajes(BuildContext context, Solicitud s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatConOperadorPantalla(solicitudId: s.id),
      ),
    );
  }

  Future<void> _rescindir(BuildContext context, Solicitud s) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    if (!await mostrarRescision(context, solicitudId: int.parse(s.id))) return;
    await cubit.recargar();
    if (context.mounted) await _calificar(context, s);
  }

  /// Con el trabajo en marcha el servidor todavía no admite un reclamo: el
  /// problema llega al equipo como un ticket de este trabajo.
  void _pedirCierre(BuildContext context, Solicitud s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NuevoTicketPantalla(solicitudId: int.tryParse(s.id)),
      ),
    );
  }

  /// El reclamo ya abierto: su estado y sus mensajes.
  Future<void> _verReclamo(BuildContext context, Solicitud s) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReclamoPantalla(
          solicitudId: int.parse(s.id),
          lado: LadoReclamo.cliente,
        ),
      ),
    );
    await cubit.recargar();
    await cubit.recargarAnexos();
  }

  Future<void> _calificar(BuildContext context, Solicitud s) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    if (await abrirCalificar(context, s)) {
      await cubit.recargarAnexos();
    }
  }

  Future<void> _reportar(BuildContext context, Solicitud s) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    final reportado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportarProblemaPantalla(servicio: s)),
    );
    if (reportado ?? false) await cubit.recargarAnexos();
  }

  Future<void> _cambiarPrecio(BuildContext context, Solicitud s) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitudDetalleCubit>();
    final escrito = await mostrarHojaPrecio(
      context,
      titulo: l10n.solicitudesCambiarPrecio,
      textoAccion: l10n.solicitudesGuardarPrecio,
      hectareas: s.hectareas,
      inicial: s.precioHaPropuesto,
      apoyo: l10n.solicitudesLasOfertasQueRecibiste,
      conJustificacion: true,
    );
    if (escrito != null) {
      await cubit.cambiarPrecio(
        escrito.precio,
        justificacion: escrito.justificacion,
      );
    }
  }

  Future<void> _cancelar(BuildContext context) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogoCancelar(),
    );
    if (motivo != null) await cubit.cancelar(motivo);
  }

  /// Confirma y vuelve a publicar la cancelada: el servidor crea una
  /// solicitud nueva y la app abre esa.
  Future<void> _republicar(BuildContext context) async {
    final cubit = context.read<SolicitudDetalleCubit>();
    final navegador = Navigator.of(context);
    if (!await confirmarRepublicar(context)) return;
    final nueva = await cubit.republicar();
    if (nueva == null || !navegador.mounted) return;
    await navegador.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            pantallaDeSolicitudPorDestino(pantallaDeSolicitud(nueva), nueva.id),
      ),
    );
  }

  /// Calificar es la acción principal de una solicitud terminada o
  /// rescindida mientras el servidor lo permita.
  bool _ofreceCalificar(Solicitud s) =>
      s.calificacion.puedeCalificar &&
      s.puntajeDelCliente == null &&
      estado.problema == null;

  /// El mapa del lote a pantalla completa, con zoom y recentrado.
  void _verMapa(BuildContext context, Solicitud s) =>
      MapaExpandibleCampo.abrir(context, lotes: [s.lote], seleccionado: s.lote);

  /// La acción principal que corresponde al estado, o nada.
  Widget? _accion(BuildContext context, Solicitud s) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitudDetalleCubit>();
    switch (s.estado) {
      case EstadoSolicitud.conOfertas:
        final n = s.ofertasVigentes ?? 0;
        return BotonPrimarioCampo(
          anchoCompleto: true,
          key: const ValueKey('ver-ofertas'),
          texto: n > 0
              ? l10n.solicitudesVerOfertas(n)
              : l10n.solicitudesVerLasOfertas,
          onPressed: () => _verOfertas(context, s),
        );
      case EstadoSolicitud.abierta:
        return BotonPrimarioCampo(
          anchoCompleto: true,
          key: const ValueKey('ver-ofertas'),
          texto: l10n.solicitudesVerLasOfertas,
          onPressed: () => _verOfertas(context, s),
        );
      case EstadoSolicitud.finalizada || EstadoSolicitud.cancelada:
        if (_ofreceCalificar(s)) {
          return BotonPrimarioCampo(
            anchoCompleto: true,
            key: const ValueKey('calificar'),
            texto: l10n.solicitudesCalificarOperador,
            icono: Icons.star_rounded,
            onPressed: () => _calificar(context, s),
          );
        }
        // Una cancelada que el servidor deja volver a publicar.
        if (s.acciones.puedeRepublicar) {
          return BotonPrimarioCampo(
            anchoCompleto: true,
            key: const ValueKey('republicar'),
            texto: l10n.republicarBoton,
            icono: Icons.refresh_rounded,
            enviando: estado.enCurso,
            textoEnviando: l10n.republicarPublicando,
            onPressed: () => _republicar(context),
          );
        }
        return null;
      case EstadoSolicitud.expirada:
        return BotonPrimarioCampo(
          anchoCompleto: true,
          key: const ValueKey('renovar'),
          texto: l10n.solicitudesVolverAbrirSolicitud,
          icono: Icons.refresh_rounded,
          enviando: estado.enCurso,
          textoEnviando: l10n.envioReabriendo,
          onPressed: cubit.renovar,
        );
      default:
        return null;
    }
  }

  /// La barra de acciones anclada abajo: con la solicitud en negociación,
  /// «Editar precio» a un lado y la acción principal al otro; en cualquier
  /// otro estado, solo la acción principal.
  Widget? _barra(BuildContext context, Solicitud s, double margen) {
    final l10n = AppLocalizations.of(context);
    final accion = _accion(context, s);
    if (accion == null) return null;
    final editar = s.estado.negociando
        ? BotonSecundarioCampo(
            key: const ValueKey('cambiar-precio'),
            anchoCompleto: true,
            texto: l10n.solicitudesEditarPrecio,
            onPressed: estado.enCurso ? null : () => _cambiarPrecio(context, s),
          )
        : null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          margen,
          EspaciadoCampo.s,
          margen,
          EspaciadoCampo.l,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: editar == null
                ? accion
                : MediaQuery.textScalerOf(context).scale(1) > 1.3
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      accion,
                      const SizedBox(height: EspaciadoCampo.s),
                      editar,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 2, child: editar),
                      const SizedBox(width: EspaciadoCampo.m),
                      Expanded(flex: 3, child: accion),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = estado.solicitud!;
    final problema = estado.problema;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final puedeReportar =
        problema == null &&
        (s.estado == EstadoSolicitud.finalizada ||
            s.estado == EstadoSolicitud.calificada);
    final secundario = TipografiaCampo.cuerpoSecundario.copyWith(
      color: paleta.textoSecundario,
    );
    final venceEn = s.venceEn;
    // Desde que hay operador elegido, el detalle es también el del trabajo.
    final conTrabajo = s.estado.conOperador || s.rescindida;
    final cuerpo = <Widget>[
      Row(
        children: [
          Flexible(
            child: InsigniaEstadoSolicitud(
              s.estado,
              ofertas: s.ofertasVigentes,
            ),
          ),
          if (s.estado.negociando && venceEn != null) ...[
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Text(
                l10n.solicitudesVence(FormatoMarketplace.fechaCorta(venceEn)),
                textAlign: TextAlign.end,
                style: secundario,
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: EspaciadoCampo.m),
      TituloPropiedadSolicitud(
        nombre: s.lote.nombre,
        estilo: TipografiaCampo.tituloPantalla.copyWith(color: paleta.texto),
      ),
      Text(
        s.publicadaEn == null
            ? s.lote.ubicacion
            : l10n.solicitudesPublicada(
                s.lote.ubicacion,
                FormatoMarketplace.fechaCorta(s.publicadaEn!),
              ),
        style: secundario,
      ),
      if (s.republicadaDeId != null)
        Padding(
          padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
          child: Text(
            l10n.republicadaDesde(s.republicadaDeId!),
            key: const ValueKey('republicada-desde'),
            style: secundario,
          ),
        ),
      const SizedBox(height: EspaciadoCampo.m),
      PuntoEnMapsSolicitud(
        punto: s.lote.centro,
        alMensajes: s.estado.conOperador ? () => _mensajes(context, s) : null,
      ),
      const SizedBox(height: EspaciadoCampo.l),
      if (conTrabajo) ...[
        TarjetaOtraParteTrabajo(
          rotulo: l10n.seguimientoOperador,
          nombre: s.nombreProveedor,
          dron: s.dronProveedor,
          telefono: s.telefonoProveedor,
          otrosNumeros: s.contactosDelOperador,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        TarjetaAcordadoTrabajo(
          hectareas: s.hectareas,
          precioHa: s.precioHaAcordado,
          monto: s.montoAcordado,
          periodoDesde: s.ventanaDesde,
          periodoHasta: s.ventanaHasta,
        ),
        SeccionAvances(
          key: const ValueKey('avances'),
          solicitudId: int.tryParse(s.id) ?? 0,
          parte: ParteTrabajo.cliente,
          enMarcha: s.estado.enMarcha,
        ),
      ] else ...[
        GrupoStatsCampo(
          children: [
            _Celda(
              etiqueta: l10n.solicitudesSuperficie,
              valor: FormatoMarketplace.hectareasNumero(s.hectareas),
              unidad: 'ha',
            ),
            _Celda(
              etiqueta: s.precioHaAcordado != null
                  ? l10n.solicitudesPrecioAcordado
                  : l10n.solicitudesPrecio,
              valor: FormatoMarketplace.bsNumero(s.precioHaVigente),
              prefijo: 'Bs',
              unidad: '/ha',
              claveValor: const ValueKey('precio-propuesto'),
            ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.s),
        GrupoStatsCampo(
          children: [
            _Celda(etiqueta: l10n.solicitudesCultivo, texto: s.cultivo),
            _Celda(
              etiqueta: l10n.solicitudesDesde,
              texto: FormatoMarketplace.fechaCorta(s.ventanaDesde),
            ),
          ],
        ),
      ],
      const SizedBox(height: EspaciadoCampo.m),
      if (s.estado == EstadoSolicitud.conOfertas)
        AvisoMarketplace(
          tono: TonoAviso.alerta,
          icono: Icons.local_offer_rounded,
          mensaje: (s.ofertasVigentes ?? 0) > 0
              ? l10n.solicitudesOperadoresOfertaron(s.ofertasVigentes!)
              : s.estado.apoyo,
        )
      else
        // `cuerpo` trae el texto claro del modo campo: sobre el fondo claro
        // del cliente el color sale de la paleta (AA).
        Text(
          s.estado.apoyo,
          style: TipografiaCampo.cuerpo.copyWith(color: paleta.textoSecundario),
        ),
      if (s.acciones.puedeEditar) ...[
        const SizedBox(height: EspaciadoCampo.l),
        BotonSecundarioCampo(
          key: const ValueKey('editar-solicitud'),
          anchoCompleto: true,
          texto: l10n.editarBoton,
          icono: Icons.edit_outlined,
          onPressed: estado.enCurso
              ? null
              : () async {
                  final cubit = context.read<SolicitudDetalleCubit>();
                  final editada = await abrirEditarSolicitud(context, s);
                  if (editada != null) cubit.recargar();
                },
        ),
      ],
      if (estado.fallo != null) ...[
        const SizedBox(height: EspaciadoCampo.l),
        Semantics(
          liveRegion: true,
          child: AvisoMarketplace(
            key: const ValueKey('aviso-accion'),
            tono: TonoAviso.error,
            icono: estado.fallo == FalloAccion.sinConexion
                ? Icons.wifi_off_rounded
                : null,
            mensaje: textoDeFalloAccion(
              l10n,
              estado.fallo!,
              estado.mensajeFallo,
            ),
          ),
        ),
      ],
      if (estado.sinConexion && !estado.anexosIncompletos) ...[
        const SizedBox(height: EspaciadoCampo.l),
        AvisoMarketplace(
          tono: TonoAviso.alerta,
          icono: Icons.wifi_off_rounded,
          mensaje: l10n.seguimientoSinConexionVesUltimo,
        ),
      ],
      if (s.estado.enMarcha) ...[
        const SizedBox(height: EspaciadoCampo.l),
        AvisoMarketplace(
          key: const ValueKey('cierre-del-operador'),
          mensaje: l10n.trabajoLoMarcaElOperador,
        ),
        const SizedBox(height: EspaciadoCampo.s),
        BotonSecundarioCampo(
          key: const ValueKey('reportar-problema'),
          anchoCompleto: true,
          texto: l10n.solicitudesReportarProblema,
          icono: Icons.flag_outlined,
          onPressed: () => _pedirCierre(context, s),
        ),
      ],
      if (estado.anexosIncompletos) ...[
        const SizedBox(height: EspaciadoCampo.l),
        AvisoMarketplace(
          tono: TonoAviso.alerta,
          icono: estado.sinConexion ? Icons.wifi_off_rounded : null,
          mensaje: estado.sinConexion
              ? l10n.solicitudesSinConexionFaltanCargar
              : l10n.solicitudesPudimosCargarCalificacionReclamo,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: BotonSecundarioCampo(
            texto: l10n.solicitudesReintentar,
            icono: Icons.refresh_rounded,
            onPressed: context.read<SolicitudDetalleCubit>().reintentar,
          ),
        ),
      ],
      if (s.estado == EstadoSolicitud.cancelada) ...[
        const SizedBox(height: EspaciadoCampo.l),
        AvisoMarketplace(
          key: const ValueKey('aviso-cancelada'),
          tono: TonoAviso.alerta,
          icono: Icons.cancel_outlined,
          mensaje: s.rescindida
              ? (s.rescindidaPor == RescindidaPor.cliente
                    ? l10n.seguimientoRescindidoPorTi(s.motivoRescision ?? '')
                    : l10n.seguimientoRescindidoPorOperador)
              : s.motivoCancelacion == null || s.motivoCancelacion!.isEmpty
              ? l10n.solicitudesCancelasteEstaSolicitudPuedes
              : l10n.solicitudesCancelasteEstaSolicitudPuedes2(
                  s.motivoCancelacion!,
                ),
        ),
      ],
      if (s.estado == EstadoSolicitud.cancelada &&
          s.republicadaEnId != null) ...[
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          l10n.republicadaEn(s.republicadaEnId!),
          key: const ValueKey('republicada-en'),
          style: secundario,
        ),
      ],
      // Si calificar es la acción principal, volver a publicar va aparte.
      if (s.acciones.puedeRepublicar && _ofreceCalificar(s)) ...[
        const SizedBox(height: EspaciadoCampo.m),
        Align(
          alignment: Alignment.centerLeft,
          child: BotonSecundarioCampo(
            key: const ValueKey('republicar-secundario'),
            texto: l10n.republicarBoton,
            icono: Icons.refresh_rounded,
            onPressed: estado.enCurso ? null : () => _republicar(context),
          ),
        ),
      ],
      if (problema != null) ...[
        const SizedBox(height: EspaciadoCampo.l),
        _ProblemaReportado(problema),
      ],
      TituloSeccion(l10n.solicitudesEstado),
      LineaTiempoSolicitud(hitos: estado.hitos),
      TituloSeccion(l10n.solicitudesQuePediste),
      SuperficieMarketplace(
        child: ListaDatos([
          if (conTrabajo) FilaDato(l10n.solicitudesCultivo, s.cultivo),
          FilaDato(l10n.solicitudesProducto, s.producto),
          FilaDato(
            l10n.solicitudesFechaDeseada,
            FormatoMarketplace.fechaConDia(s.ventanaDesde),
          ),
          if (etiquetaDisposicionLotes(l10n, s.disposicionLotes)
              case final lotes?)
            FilaDato(l10n.detalleSolicitudLotes, lotes),
          if (etiquetaObstaculos(l10n, s.limpieza) case final obstaculos?)
            FilaDato(l10n.detalleSolicitudObstaculos, obstaculos),
          if (s.accesos != null) FilaDato(l10n.solicitudesAccesos, s.accesos!),
          if (s.detalleHectareas != null)
            FilaDato(
              l10n.detalleHectareasRotulo,
              s.detalleHectareas!,
              apilado: true,
            ),
          if (s.observaciones != null)
            FilaDato(l10n.solicitudesObservaciones, s.observaciones!),
        ]),
      ),
      if (s.puntajeDelCliente != null) ...[
        TituloSeccion(l10n.solicitudesCalificacion),
        SuperficieMarketplace(
          child: _Calificacion(
            puntaje: s.puntajeDelCliente!,
            emitida: estado.calificacion,
          ),
        ),
      ],
      if (s.estado.negociando) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        Center(
          child: BotonSecundarioCampo(
            key: const ValueKey('cancelar-solicitud'),
            texto: l10n.solicitudesCancelarSolicitud,
            icono: Icons.close_rounded,
            onPressed: estado.enCurso ? null : () => _cancelar(context),
          ),
        ),
      ],
      if (s.estado.terminada &&
          (problema != null || s.estado == EstadoSolicitud.enReclamo)) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        Center(
          child: BotonSecundarioCampo(
            key: const ValueKey('reclamo-entrada'),
            texto: l10n.reclamoEntradaVer,
            icono: Icons.flag_outlined,
            onPressed: () => _verReclamo(context, s),
          ),
        ),
      ],
      // La salida destructiva, siempre al final.
      if (s.estado.enMarcha) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        AccionRescindirTrabajo(
          alto: ObjetivoTactilCampo.minimo,
          onPressed: estado.enCurso ? null : () => _rescindir(context, s),
        ),
      ],
      if (puedeReportar) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        Center(
          child: BotonSecundarioCampo(
            texto: l10n.solicitudesReportarProblema,
            icono: Icons.flag_outlined,
            onPressed: () => _reportar(context, s),
          ),
        ),
      ],
    ];

    final barra = _barra(context, s, margen);
    return ScrimBarraEstadoCampo(
      umbral:
          _altoMapa - RadioCampo.hoja - MediaQuery.viewPaddingOf(context).top,
      child: DetalleSolicitudConMapa(
        altoHeroe: _altoMapa,
        heroe: MapaLote(
          lotes: [s.lote],
          seleccionado: s.lote,
          interactivo: false,
        ),
        // Todo el mapa visible lo abre a pantalla completa; para el lector de
        // pantalla basta el botón de arriba.
        alTocarHeroe: () => _verMapa(context, s),
        margen: margen,
        margenControles: EspaciadoCampo.l,
        anchoMaximo: 720,
        // Sin botón fijo abajo, el último bloque sube por encima de la barra
        // de navegación del sistema.
        rellenoInferior:
            EspaciadoCampo.xxl + (barra == null ? context.insetInferior : 0),
        volver: IconButton.filled(
          tooltip: l10n.solicitudesVolver,
          style: IconButton.styleFrom(
            backgroundColor: paleta.superficie,
            foregroundColor: paleta.texto,
            minimumSize: const Size.square(
              ObjetivoTactilCampo.guantes - EspaciadoCampo.s,
            ),
          ),
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        ampliar: ControlMapaCampo(
          key: const ValueKey('detalle-mapa-completo'),
          icono: Icons.open_in_full_rounded,
          tooltip: l10n.mapaExpandibleAbrir,
          onPressed: () => _verMapa(context, s),
        ),
        barra: barra,
        cuerpo: cuerpo,
      ),
    );
  }
}

/// Alto del mapa a sangre sobre el que sube la hoja.
const double _altoMapa = 280;

/// Una celda de la cuadrícula de datos: etiqueta y, debajo, una cifra en
/// mono con su unidad o un texto.
class _Celda extends StatelessWidget {
  const _Celda({
    required this.etiqueta,
    this.valor,
    this.unidad,
    this.prefijo,
    this.texto,
    this.claveValor,
  });

  final String etiqueta;
  final String? valor;
  final String? unidad;
  final String? prefijo;
  final String? texto;
  final Key? claveValor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return SuperficieMarketplace(
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Escala: rótulo chico 12/700 y la cifra protagonista en mono.
          Text(
            etiqueta,
            style: TipografiaCampo.etiqueta.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          if (valor != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: CifraCampo(
                key: claveValor,
                valor: valor!,
                unidad: unidad,
                prefijo: prefijo,
                estilo: TipografiaCampo.cifraMedia,
              ),
            )
          else
            Text(
              texto ?? '',
              style: TipografiaCampo.tituloSeccion.copyWith(
                color: paleta.texto,
              ),
            ),
        ],
      ),
    );
  }
}

class _Calificacion extends StatelessWidget {
  const _Calificacion({required this.puntaje, this.emitida});

  final int puntaje;
  final CalificacionEmitida? emitida;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = TipografiaCampo.cuerpoSecundario.copyWith(
      color: context.paleta.texto,
    );
    final etiquetas = emitida?.etiquetas ?? const <EtiquetaCalificacion>{};
    final comentario = emitida?.comentario;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CalificacionCampo(valor: puntaje),
        if (etiquetas.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            [for (final e in etiquetas) e.etiqueta].join(' · '),
            style: texto,
          ),
        ],
        if (comentario != null) ...[
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            l10n.solicitudesComentarioEntreComillas(comentario),
            style: texto,
          ),
        ],
      ],
    );
  }
}

class _ProblemaReportado extends StatelessWidget {
  const _ProblemaReportado(this.problema);

  final ProblemaReportado problema;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AvisoMarketplace(
      tono: TonoAviso.alerta,
      icono: Icons.flag_rounded,
      mensaje: l10n.solicitudesReportasteProblemaCasoSoporte(
        problema.motivo.etiqueta,
        problema.numeroCaso,
        problema.estado.etiqueta.toLowerCase(),
      ),
    );
  }
}

/// Pide el motivo de la cancelación. Es obligatorio: el servidor lo exige.
class _DialogoCancelar extends StatefulWidget {
  const _DialogoCancelar();

  @override
  State<_DialogoCancelar> createState() => _DialogoCancelarState();
}

class _DialogoCancelarState extends State<_DialogoCancelar> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valido = _motivo.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(l10n.solicitudesCancelarSolicitud2),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.solicitudesGratisLosOperadoresCon),
          const SizedBox(height: EspaciadoCampo.m),
          TextField(
            key: const ValueKey('motivo-cancelacion'),
            controller: _motivo,
            autofocus: true,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: l10n.solicitudesMotivo),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.solicitudesVolver),
        ),
        FilledButton(
          key: const ValueKey('confirmar-cancelar'),
          onPressed: valido
              ? () => Navigator.of(context).pop(_motivo.text.trim())
              : null,
          child: Text(l10n.solicitudesCancelarSolicitud3),
        ),
      ],
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    physics: NeverScrollableScrollPhysics(),
    child: EsqueletoDetalleSolicitud(altoMapa: _altoMapa),
  );
}
