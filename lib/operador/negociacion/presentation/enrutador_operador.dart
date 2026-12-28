import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/abrir_datos_personales.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_por_estado.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';

/// A qué pantalla lleva un destino. Es la decisión pura del enrutador.
enum PantallaDestino {
  detalleSolicitud,
  negociacion,
  chat,
  pestanaOfertas,
  pestanaMapa,

  /// El trabajo adjudicado del proveedor (en marcha, terminado para
  /// calificar, rescindido o cancelado).
  trabajo,
  ticket,

  /// El reclamo del trabajo (`reclamo_respondido`).
  reclamo,

  /// «Mis datos»: el panel resolvió una solicitud de cambio de datos.
  datosPersonales,

  /// «Mis drones»: el servidor cambió el dron principal (ADR 0064).
  misDrones,
  ninguna,
}

/// Decide qué pantalla abre cada notificación, aviso de la bandeja o alarma
/// del operador. Los destinos salen de lo que trae el servidor
/// (`recurso_tipo` y `recurso_id`); la app no interpreta estados.
///
/// [contexto] es el de la navegación del operador (el del shell); [irAPestana]
/// cambia de pestaña (0 mapa, 1 ofertas, 2 servicios, 3 perfil).
class EnrutadorOperador {
  EnrutadorOperador({
    required this.contexto,
    required this.irAPestana,
    this.abrirDrones,
  });

  final BuildContext Function() contexto;
  final void Function(int pestana) irAPestana;

  /// Abre «Mis drones» como la abre el Perfil (en solo lectura para el
  /// operador de una empresa). Sin él, la página de siempre.
  final VoidCallback? abrirDrones;

  /// Qué abre la carga de una notificación del sistema. `solicitud` se
  /// resuelve al leer la solicitud ([paraSolicitud]).
  static PantallaDestino paraCarga(DestinoAviso destino) =>
      switch (destino.tipoDeAviso) {
        // `id` es el de la solicitud: el reclamo se abre por ella.
        'reclamo_respondido' => PantallaDestino.reclamo,
        // Solo se muestra en la campana, sin navegar.
        'reporte_revisado' => PantallaDestino.ninguna,
        'dron_principal_cambiado' => PantallaDestino.misDrones,
        _ => _paraRecurso(destino),
      };

  static PantallaDestino _paraRecurso(DestinoAviso destino) =>
      switch (destino.tipo) {
        'solicitud' => PantallaDestino.detalleSolicitud,
        'ticket' => PantallaDestino.ticket,
        'oferta' => PantallaDestino.pestanaOfertas,
        'solicitudes' => PantallaDestino.pestanaMapa,
        recursoSolicitudCambioDatos => PantallaDestino.datosPersonales,
        _ => PantallaDestino.ninguna,
      };

  /// Qué abre un aviso de la bandeja o de una alerta.
  static PantallaDestino paraAviso(Aviso aviso) {
    final esSolicitud = aviso.recursoTipo == 'solicitud';
    if (aviso.tipo == 'reclamo_respondido') return PantallaDestino.reclamo;
    if (aviso.tipo == 'reporte_revisado') return PantallaDestino.ninguna;
    if (esSolicitud && aviso.canal == CanalAviso.mensajes) {
      return PantallaDestino.chat;
    }
    if (esSolicitud && aviso.canal == CanalAviso.ofertas) {
      return PantallaDestino.negociacion;
    }
    return paraCarga(
      DestinoAviso(
        aviso.recursoTipo,
        aviso.recursoId,
        tipoDeAviso: aviso.tipo,
        estado: aviso.estado,
      ),
    );
  }

  /// Qué abre un aviso de una solicitud según el estado que entrega el
  /// servidor (`estado`): mapea, no decide. Un mensaje abre el chat; la
  /// negociación, mientras la solicitud sigue en el mercado; el trabajo
  /// (también para calificar, rescindido o cancelado) una vez adjudicada.
  /// Sin estado conocido se intenta la solicitud abierta ([PantallaDestino.detalleSolicitud]).
  static PantallaDestino paraEstado(String? estado, {bool esMensaje = false}) {
    if (esMensaje) return PantallaDestino.chat;
    if (estado == null) return PantallaDestino.detalleSolicitud;
    return switch (destinoPorEstado(estado)) {
      DestinoDeSolicitud.negociacion => PantallaDestino.negociacion,
      DestinoDeSolicitud.trabajo ||
      DestinoDeSolicitud.trabajoParaCalificar ||
      DestinoDeSolicitud.detalle => PantallaDestino.trabajo,
    };
  }

  /// Una solicitud nueva va al detalle; si el operador ya negocia (lo dice
  /// el servidor en `mi_negociacion`), a su negociación.
  static PantallaDestino paraSolicitud(SolicitudAbierta solicitud) =>
      solicitud.miNegociacion == MiNegociacion.ninguna
      ? PantallaDestino.detalleSolicitud
      : PantallaDestino.negociacion;

  /// Abre el destino de la carga de una notificación del sistema.
  Future<void> abrir(DestinoAviso destino) async {
    switch (paraCarga(destino)) {
      case PantallaDestino.detalleSolicitud:
        if (destino.esMensaje) {
          await _empujar(ChatConClientePantalla(solicitudId: destino.id));
        } else if (destino.tipoDeAviso == 'nueva_solicitud_abierta') {
          // La alarma de nueva solicitud abre directo el detalle de esa
          // solicitud, aunque el push traiga su estado (`abierta`).
          await abrirSolicitudPorId(destino.id);
        } else if (destino.estado != null) {
          switch (paraEstado(destino.estado)) {
            case PantallaDestino.negociacion:
              await _empujar(NegociacionPantalla(solicitudId: destino.id));
            case PantallaDestino.trabajo:
              await abrirTrabajo(destino.id);
            case _:
              await abrirSolicitudPorId(destino.id);
          }
        } else {
          await abrirSolicitudPorId(destino.id);
        }
      case PantallaDestino.ticket:
        await _abrirTicket(destino.id);
      case PantallaDestino.reclamo:
        await _empujar(
          ReclamoPantalla(solicitudId: destino.id, lado: LadoReclamo.proveedor),
        );
      case PantallaDestino.pestanaOfertas:
        irAPestana(1);
      case PantallaDestino.pestanaMapa:
        irAPestana(0);
      case PantallaDestino.datosPersonales:
        await abrirDatosPersonales(contexto());
      case PantallaDestino.misDrones:
        final abrir = abrirDrones;
        if (abrir != null) return abrir();
        await _empujar(const DronesPantalla());
      case _:
        break;
    }
  }

  /// Abre el destino de un aviso de la bandeja o de una alerta: la
  /// conversación para los mensajes, la negociación para las ofertas.
  Future<void> abrirAviso(Aviso aviso) async {
    final porEstado =
        aviso.recursoTipo == 'solicitud' &&
            aviso.tipo != 'reclamo_respondido' &&
            aviso.tipo != 'reporte_revisado' &&
            aviso.canal != CanalAviso.mensajes &&
            aviso.estado != null
        ? paraEstado(aviso.estado)
        : null;
    switch (porEstado ?? paraAviso(aviso)) {
      case PantallaDestino.trabajo:
        await abrirTrabajo(aviso.recursoId);
      case PantallaDestino.chat:
        await _empujar(ChatConClientePantalla(solicitudId: aviso.recursoId));
      case PantallaDestino.negociacion:
        await _empujar(NegociacionPantalla(solicitudId: aviso.recursoId));
      case _:
        await abrir(
          DestinoAviso(
            aviso.recursoTipo,
            aviso.recursoId,
            tipoDeAviso: aviso.tipo,
            estado: aviso.estado,
          ),
        );
    }
  }

  /// El detalle de una solicitud nueva; si el operador ya negocia, su
  /// negociación (`mi_negociacion` lo dice el servidor).
  Future<void> abrirSolicitudPorId(int id) async {
    final context = contexto();
    if (!context.mounted) return;
    final mercado = context.read<MercadoRepositorio>();
    final mensajes = ScaffoldMessenger.maybeOf(context);
    final texto = AppLocalizations.of(context).alarmaNoSePudoAbrir;
    final SolicitudAbierta solicitud;
    try {
      solicitud = await mercado.detalle(id);
    } on OperacionRechazada catch (e) {
      // 404: ya no está abierta (se adjudicó, rescindió o canceló).
      if (e.codigo == 404) {
        await abrirTrabajo(id);
        return;
      }
      mensajes?.showSnackBar(SnackBar(content: Text(texto)));
      return;
    } on FallaMarketplace {
      mensajes?.showSnackBar(SnackBar(content: Text(texto)));
      return;
    }
    await abrirSolicitud(solicitud);
  }

  /// El trabajo del proveedor para esa solicitud; si no es suyo, avisa que ya
  /// no está disponible.
  Future<void> abrirTrabajo(int solicitudId) async {
    final context = contexto();
    if (!context.mounted) return;
    final contratos = context.read<ContratosRepositorio?>();
    final mensajes = ScaffoldMessenger.maybeOf(context);
    final noDisponible = AppLocalizations.of(
      context,
    ).proveedorNegociacionYaNoDisponible;
    Contrato? trabajo;
    try {
      trabajo = await contratos?.trabajoPorSolicitud(solicitudId);
    } on FallaMarketplace {
      trabajo = null;
    }
    if (trabajo == null) {
      mensajes?.showSnackBar(SnackBar(content: Text(noDisponible)));
      return;
    }
    await _empujar(ContratoPantalla(contrato: trabajo));
  }

  Future<void> abrirSolicitud(SolicitudAbierta solicitud) => _empujar(
    paraSolicitud(solicitud) == PantallaDestino.detalleSolicitud
        ? SolicitudAbiertaPantalla(solicitud: solicitud)
        : NegociacionPantalla(solicitudId: solicitud.id, solicitud: solicitud),
  );

  Future<void> _abrirTicket(int id) {
    final context = contexto();
    if (!context.mounted || context.read<SoporteRepositorio?>() == null) {
      return Future.value();
    }
    return _empujar(TicketDetallePantalla(ticketId: id));
  }

  Future<void> _empujar(Widget pantalla) {
    final context = contexto();
    if (!context.mounted) return Future.value();
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
  }
}
