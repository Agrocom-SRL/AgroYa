import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/notificaciones/presentation/revisor_en_primer_plano.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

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
    required this.child,
    this.periodo = const Duration(seconds: 30),
    this.duracionBanner = const Duration(seconds: 10),
    super.key,
  });

  final AlertasClienteCubit cubit;

  /// Abre la oferta, la negociación o el trabajo del aviso.
  final void Function(Aviso aviso) alVerAviso;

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
        child: Stack(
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
        ),
      ),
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
    final paleta = context.paleta;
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
    // Con el texto muy grande los botones bajan a su propia fila: así el
    // proveedor y el precio no se cortan.
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final icono = Icon(Icons.handshake_rounded, color: paleta.acentoTexto);
    final textos = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          maxLines: oferta == null || grande ? 3 : 1,
          overflow: TextOverflow.ellipsis,
          style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
        ),
        if (detalle != null)
          Text(
            detalle,
            maxLines: grande ? 4 : 2,
            overflow: TextOverflow.ellipsis,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
      ],
    );
    final verBoton = BotonSecundarioCampo(
      key: const ValueKey('banner-ver'),
      texto: l10n.alertaVer,
      onPressed: alVer,
    );
    final cerrarBoton = IconButton(
      tooltip: l10n.alertaCerrar,
      constraints: const BoxConstraints.tightFor(
        width: ObjetivoTactilCampo.minimo,
        height: ObjetivoTactilCampo.minimo,
      ),
      onPressed: alCerrar,
      icon: Icon(Icons.close_rounded, color: paleta.texto),
    );
    return Padding(
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: Semantics(
        liveRegion: true,
        label: l10n.alertaSemantica,
        child: Material(
          color: paleta.superficieElevada,
          elevation: 6,
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            child: grande
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          icono,
                          const SizedBox(width: EspaciadoCampo.m),
                          Expanded(child: textos),
                        ],
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [verBoton, cerrarBoton],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      icono,
                      const SizedBox(width: EspaciadoCampo.m),
                      Expanded(child: textos),
                      const SizedBox(width: EspaciadoCampo.s),
                      verBoton,
                      cerrarBoton,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
