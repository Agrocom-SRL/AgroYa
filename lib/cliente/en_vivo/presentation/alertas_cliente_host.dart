import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/presentation/aviso_calificar_host.dart';
import 'package:agroya/nucleo/notificaciones/presentation/banner_aviso_campo.dart';
import 'package:agroya/nucleo/notificaciones/presentation/revisor_en_primer_plano.dart';

/// Pone en marcha la revisión en primer plano del cliente y muestra lo que
/// encuentra.
///
/// Mientras la app está al frente llama a [AlertasClienteCubit.revisar] al
/// montarse y cada [periodo]; en segundo plano se detiene, y al cerrar la
/// sesión (el shell se desmonta) también. Un operador que acepta abre la
/// alarma de pantalla completa con vibración (el sonido es el de la
/// notificación del canal «Ofertas»); una oferta nueva o una contraoferta sale
/// como un banner arriba con «Ver».
class AlertasClienteHost extends StatefulWidget {
  const AlertasClienteHost({
    required this.cubit,
    required this.alVerAviso,
    required this.alCalificar,
    required this.child,
    this.periodo = const Duration(seconds: 30),
    this.duracionBanner = const Duration(seconds: 10),
    super.key,
  });

  final AlertasClienteCubit cubit;

  /// Abre la oferta, la negociación o el trabajo del aviso.
  final void Function(Aviso aviso) alVerAviso;

  /// Abre la calificación del trabajo del aviso «Calificar».
  final void Function(PorCalificar aviso) alCalificar;

  final Widget child;
  final Duration periodo;
  final Duration duracionBanner;

  @override
  State<AlertasClienteHost> createState() => _AlertasClienteHostState();
}

class _AlertasClienteHostState extends State<AlertasClienteHost> {
  Timer? _cierreBanner;
  bool _rutaAbierta = false;
  AlertaCliente? _bannerProgramado;

  @override
  void dispose() {
    _cierreBanner?.cancel();
    super.dispose();
  }

  void _alCambiar(AlertasClienteEstado estado) {
    final actual = estado.actual;
    if (actual == null) {
      _cierreBanner?.cancel();
      _bannerProgramado = null;
      return;
    }
    if (_rutaAbierta) return;
    if (actual.pantallaCompleta) {
      unawaited(_abrirAlarma());
    } else {
      _programarBanner(actual);
    }
  }

  void _programarBanner(AlertaCliente alerta) {
    if (identical(_bannerProgramado, alerta)) return;
    _bannerProgramado = alerta;
    unawaited(HapticFeedback.vibrate());
    _cierreBanner?.cancel();
    _cierreBanner = Timer(widget.duracionBanner, () {
      if (identical(widget.cubit.state.actual, alerta)) {
        widget.cubit.descartar();
      }
    });
  }

  Future<void> _abrirAlarma() async {
    _rutaAbierta = true;
    final respuesta = await Navigator.of(context).push<RespuestaAlarmaCliente>(
      MaterialPageRoute<RespuestaAlarmaCliente>(
        fullscreenDialog: true,
        builder: (_) =>
            BlocProvider.value(value: widget.cubit, child: const _RutaAlarma()),
      ),
    );
    final alerta = widget.cubit.state.actual;
    widget.cubit.descartar();
    _rutaAbierta = false;
    if (!mounted) return;
    if (respuesta == RespuestaAlarmaCliente.ver && alerta != null) {
      widget.alVerAviso(alerta.aviso);
    }
    _alCambiar(widget.cubit.state);
  }

  void _calificar(PorCalificar aviso) {
    widget.cubit.descartarPorCalificar();
    widget.alCalificar(aviso);
  }

  void _verBanner(AlertaCliente alerta) {
    widget.cubit.descartar();
    widget.alVerAviso(alerta.aviso);
  }

  @override
  Widget build(BuildContext context) {
    return RevisorEnPrimerPlano(
      periodo: widget.periodo,
      alRevisar: widget.cubit.revisar,
      child: BlocListener<AlertasClienteCubit, AlertasClienteEstado>(
        bloc: widget.cubit,
        listener: (_, estado) => _alCambiar(estado),
        child:
            BlocSelector<
              AlertasClienteCubit,
              AlertasClienteEstado,
              PorCalificar?
            >(
              bloc: widget.cubit,
              selector: (estado) => estado.porCalificar,
              builder: (context, porCalificar) => AvisoCalificarHost(
                aviso: porCalificar,
                duracion: widget.duracionBanner,
                alCalificar: _calificar,
                alCerrar: widget.cubit.descartarPorCalificar,
                child: _alertas(),
              ),
            ),
      ),
    );
  }

  Widget _alertas() {
    return Stack(
      children: [
        widget.child,
        BlocBuilder<AlertasClienteCubit, AlertasClienteEstado>(
          bloc: widget.cubit,
          builder: (context, estado) {
            final actual = estado.actual;
            if (actual == null || actual.pantallaCompleta) {
              return const SizedBox.shrink();
            }
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: BannerOfertaCliente(
                  alerta: actual,
                  alVer: () => _verBanner(actual),
                  alCerrar: widget.cubit.descartar,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// La pantalla de la alarma con unos pulsos de vibración mientras sigue a la
/// vista.
class _RutaAlarma extends StatefulWidget {
  const _RutaAlarma();

  @override
  State<_RutaAlarma> createState() => _RutaAlarmaState();
}

class _RutaAlarmaState extends State<_RutaAlarma> {
  Timer? _pulsos;
  int _cuenta = 0;

  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.vibrate());
    _pulsos = Timer.periodic(const Duration(milliseconds: 1500), (t) {
      if (++_cuenta > 6) {
        t.cancel();
        return;
      }
      unawaited(HapticFeedback.vibrate());
    });
  }

  @override
  void dispose() {
    _pulsos?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AlertasClienteCubit, AlertasClienteEstado>(
      builder: (context, estado) {
        final alerta = estado.actual;
        if (alerta == null) return const SizedBox.shrink();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (volvio, _) {
            if (!volvio) {
              Navigator.of(context).pop(RespuestaAlarmaCliente.ahoraNo);
            }
          },
          child: AlarmaOfertaPantalla(
            alerta: alerta,
            alResponder: (r) => Navigator.of(context).pop(r),
          ),
        );
      },
    );
  }
}

/// Aviso destacado de la negociación: título corto y, si se pudo leer la
/// oferta, el proveedor y su precio con formato; si no, el texto del servidor.
class BannerOfertaCliente extends StatelessWidget {
  const BannerOfertaCliente({
    required this.alerta,
    required this.alVer,
    required this.alCerrar,
    super.key,
  });

  final AlertaCliente alerta;
  final VoidCallback alVer;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final oferta = alerta.oferta;
    final titulo = oferta == null
        ? alerta.aviso.titulo
        : oferta.numero > 1
        ? l10n.clienteAvisoContraoferta
        : l10n.clienteAvisoNuevaOferta;
    final datos = alerta.aviso.datos;
    final String? detalle;
    if (oferta != null) {
      detalle = l10n.clienteAvisoDetalle(
        oferta.proveedor.nombre,
        FormatoMarketplace.bs(oferta.precioHa),
      );
    } else if (datos?.proveedor != null && datos?.precioPorHectarea != null) {
      // Sin la oferta leída, los datos del aviso dan el mismo detalle.
      detalle = l10n.clienteAvisoDetalle(
        datos!.proveedor!,
        FormatoMarketplace.bs(datos.precioPorHectarea!),
      );
    } else {
      detalle = null;
    }
    return BannerAvisoCampo(
      icono: Icons.handshake_rounded,
      titulo: titulo,
      detalle: detalle,
      lineasTitulo: oferta == null ? 3 : 1,
      textoAccion: l10n.alertaVer,
      claveAccion: const ValueKey('banner-ver'),
      alAccion: alVer,
      alCerrar: alCerrar,
    );
  }
}
