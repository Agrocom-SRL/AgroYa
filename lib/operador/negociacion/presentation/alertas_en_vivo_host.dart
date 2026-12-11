import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/presentation/aviso_calificar_host.dart';
import 'package:agroya/nucleo/notificaciones/presentation/revisor_en_primer_plano.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/alarma_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';

/// Pone en marcha la revisión en primer plano y muestra lo que encuentra.
///
/// Mientras la app está al frente (`resumed`) llama a [AlertasEnVivoCubit.revisar]
/// al montarse y cada [periodo]; al pasar a segundo plano detiene el
/// temporizador, y al cerrar la sesión (el shell se desmonta) también. Las
/// solicitudes nuevas y la adjudicación abren la alarma de pantalla completa
/// con vibración; el resto de los avisos de la negociación salen como un
/// banner arriba con «Ver».
class AlertasEnVivoHost extends StatefulWidget {
  const AlertasEnVivoHost({
    required this.cubit,
    required this.alVerSolicitud,
    required this.alVerLista,
    required this.alVerAviso,
    required this.alCalificar,
    required this.child,
    this.periodo = const Duration(seconds: 30),
    this.duracionBanner = const Duration(seconds: 10),
    super.key,
  });

  final AlertasEnVivoCubit cubit;

  /// Abre el detalle de la solicitud de la alarma.
  final void Function(SolicitudAbierta solicitud) alVerSolicitud;

  /// Lleva a la lista de solicitudes cuando llegaron varias.
  final VoidCallback alVerLista;

  /// Abre la negociación o el trabajo del aviso.
  final void Function(Aviso aviso) alVerAviso;

  /// Abre la calificación del trabajo del aviso «Calificar».
  final void Function(PorCalificar aviso) alCalificar;

  final Widget child;

  final Duration periodo;
  final Duration duracionBanner;

  @override
  State<AlertasEnVivoHost> createState() => _AlertasEnVivoHostState();
}

class _AlertasEnVivoHostState extends State<AlertasEnVivoHost> {
  Timer? _cierreBanner;
  bool _rutaAbierta = false;
  AlertaAviso? _bannerProgramado;

  @override
  void dispose() {
    _cierreBanner?.cancel();
    super.dispose();
  }

  void _alCambiar(AlertasEstado estado) {
    final actual = estado.actual;
    if (actual == null) {
      _cierreBanner?.cancel();
      _bannerProgramado = null;
      return;
    }
    if (_rutaAbierta) return;
    switch (actual) {
      case AlertaSolicitudes():
        unawaited(_abrirAlarma());
      case AlertaAviso(pantallaCompleta: true):
        unawaited(_abrirAlarma());
      case AlertaAviso():
        _programarBanner(actual);
    }
  }

  void _programarBanner(AlertaAviso alerta) {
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
    final respuesta = await Navigator.of(context).push<RespuestaAlarma>(
      MaterialPageRoute<RespuestaAlarma>(
        fullscreenDialog: true,
        builder: (_) =>
            BlocProvider.value(value: widget.cubit, child: const _RutaAlarma()),
      ),
    );
    final alerta = widget.cubit.state.actual;
    // Sin respuesta la alarma se cerró sola (ya no hay qué mostrar): lo que
    // siga en la cola no se descarta. «Omitir» deja la notificación muda en
    // la bandeja; «Ver» la retira.
    if (respuesta == RespuestaAlarma.omitir) {
      widget.cubit.omitir();
    } else if (respuesta != null) {
      widget.cubit.descartar();
    }
    _rutaAbierta = false;
    if (!mounted) return;
    if (respuesta == RespuestaAlarma.ver) _ver(alerta);
    _alCambiar(widget.cubit.state);
  }

  void _ver(AlertaVivo? alerta) {
    switch (alerta) {
      case AlertaSolicitudes(solicitudes: final s):
        if (s.length == 1) {
          widget.alVerSolicitud(s.first);
        } else {
          widget.alVerLista();
        }
      case AlertaAviso(aviso: final a):
        widget.alVerAviso(a);
      case null:
        break;
    }
  }

  void _calificar(PorCalificar aviso) {
    widget.cubit.descartarPorCalificar();
    widget.alCalificar(aviso);
  }

  void _verBanner(AlertaAviso alerta) {
    widget.cubit.descartar();
    widget.alVerAviso(alerta.aviso);
  }

  @override
  Widget build(BuildContext context) {
    return RevisorEnPrimerPlano(
      periodo: widget.periodo,
      alRevisar: widget.cubit.revisar,
      child: BlocListener<AlertasEnVivoCubit, AlertasEstado>(
        bloc: widget.cubit,
        listener: (_, estado) => _alCambiar(estado),
        child: BlocSelector<AlertasEnVivoCubit, AlertasEstado, PorCalificar?>(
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
        BlocBuilder<AlertasEnVivoCubit, AlertasEstado>(
          bloc: widget.cubit,
          builder: (context, estado) {
            final actual = estado.actual;
            if (actual is! AlertaAviso || actual.pantallaCompleta) {
              return const SizedBox.shrink();
            }
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: _BannerAviso(
                  aviso: actual.aviso,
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

/// La pantalla de la alarma con su vibración: unos pulsos mientras sigue a la
/// vista. El sonido es el del canal «Solicitudes nuevas» de la notificación.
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
    return BlocConsumer<AlertasEnVivoCubit, AlertasEstado>(
      listenWhen: (a, b) => b.actual == null,
      listener: (context, estado) {
        final ruta = ModalRoute.of(context);
        if (ruta != null && ruta.isActive) Navigator.of(context).pop();
      },
      builder: (context, estado) {
        final alerta = estado.actual;
        if (alerta == null) {
          // La solicitud dejó de estar disponible con la alarma en pantalla:
          // se cierra sola (ver el BlocListener de arriba).
          return const SizedBox.shrink();
        }
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (volvio, _) {
            if (!volvio) Navigator.of(context).pop(RespuestaAlarma.omitir);
          },
          child: AlarmaPantalla(
            alerta: alerta,
            alResponder: (r) => Navigator.of(context).pop(r),
          ),
        );
      },
    );
  }
}

/// Aviso destacado de la negociación: el texto es el que trae el servidor.
class _BannerAviso extends StatelessWidget {
  const _BannerAviso({
    required this.aviso,
    required this.alVer,
    required this.alCerrar,
  });

  final Aviso aviso;
  final VoidCallback alVer;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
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
            child: Row(
              children: [
                Icon(Icons.handshake_rounded, color: paleta.acentoTexto),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Text(
                    aviso.titulo,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TipografiaCampo.tituloPagina.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                BotonSecundarioCampo(texto: l10n.alertaVer, onPressed: alVer),
                IconButton(
                  tooltip: l10n.alertaCerrar,
                  constraints: const BoxConstraints.tightFor(
                    width: ObjetivoTactilCampo.guantes,
                    height: ObjetivoTactilCampo.guantes,
                  ),
                  onPressed: alCerrar,
                  icon: Icon(Icons.close_rounded, color: paleta.texto),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
