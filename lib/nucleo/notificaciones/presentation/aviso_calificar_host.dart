import 'dart:async';

import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/presentation/banner_aviso_campo.dart';

/// Pone sobre [child], bajo la barra de estado, el aviso «Trabajo terminado» o
/// «Trabajo rescindido» con «Calificar» mientras [aviso] no sea nulo, y lo
/// cierra solo tras [duracion] (por [alCerrar]). Lo comparten las dos apps;
/// cada una decide cuándo hay [aviso] y qué abre [alCalificar].
class AvisoCalificarHost extends StatefulWidget {
  const AvisoCalificarHost({
    required this.aviso,
    required this.alCalificar,
    required this.alCerrar,
    required this.child,
    this.duracion = const Duration(seconds: 10),
    super.key,
  });

  final PorCalificar? aviso;
  final void Function(PorCalificar aviso) alCalificar;
  final VoidCallback alCerrar;
  final Duration duracion;
  final Widget child;

  @override
  State<AvisoCalificarHost> createState() => _AvisoCalificarHostState();
}

class _AvisoCalificarHostState extends State<AvisoCalificarHost> {
  Timer? _cierre;

  @override
  void initState() {
    super.initState();
    _programar();
  }

  @override
  void didUpdateWidget(AvisoCalificarHost anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.aviso, widget.aviso)) _programar();
  }

  void _programar() {
    _cierre?.cancel();
    if (widget.aviso == null) return;
    _cierre = Timer(widget.duracion, widget.alCerrar);
  }

  @override
  void dispose() {
    _cierre?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aviso = widget.aviso;
    return Stack(
      children: [
        widget.child,
        if (aviso != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(child: _contenido(context, aviso)),
          ),
      ],
    );
  }

  Widget _contenido(BuildContext context, PorCalificar aviso) {
    final l10n = AppLocalizations.of(context);
    return BannerAvisoCampo(
      icono: Icons.star_rounded,
      titulo: aviso.rescindido
          ? l10n.avisoCalificarRescindido
          : l10n.avisoCalificarTerminado,
      detalle: aviso.nombre,
      apilar: true,
      textoAccion: l10n.avisoCalificarAccion,
      claveAccion: const ValueKey('aviso-calificar'),
      etiquetaSemantica: l10n.avisoCalificarSemantica,
      alAccion: () => widget.alCalificar(aviso),
      alCerrar: widget.alCerrar,
    );
  }
}
