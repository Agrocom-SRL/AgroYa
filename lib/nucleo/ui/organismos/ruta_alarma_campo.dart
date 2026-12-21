import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// El armazón de la ruta de la alarma a pantalla completa, el mismo en las
/// dos apps (ADR 0060, fase 8): unos pulsos de vibración mientras sigue a la
/// vista y el botón de volver del sistema, que no cierra la ruta sin
/// respuesta sino que responde [respuestaAlVolver] («Ahora no»).
///
/// El contenido lo pone cada app (una oferta nueva o una solicitud nueva).
/// Si es `null` (la alerta ya no está) no muestra nada.
class RutaAlarmaCampo<R> extends StatefulWidget {
  const RutaAlarmaCampo({
    required this.respuestaAlVolver,
    required this.contenido,
    super.key,
  });

  final R respuestaAlVolver;
  final Widget? contenido;

  /// Pulsos de vibración tras el primero, uno cada [intervaloPulsos].
  static const pulsos = 6;
  static const intervaloPulsos = Duration(milliseconds: 1500);

  @override
  State<RutaAlarmaCampo<R>> createState() => _RutaAlarmaCampoState<R>();
}

class _RutaAlarmaCampoState<R> extends State<RutaAlarmaCampo<R>> {
  Timer? _pulsos;
  int _cuenta = 0;

  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.vibrate());
    _pulsos = Timer.periodic(RutaAlarmaCampo.intervaloPulsos, (t) {
      if (++_cuenta > RutaAlarmaCampo.pulsos) {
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
    final contenido = widget.contenido;
    if (contenido == null) return const SizedBox.shrink();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (volvio, _) {
        if (!volvio) Navigator.of(context).pop(widget.respuestaAlVolver);
      },
      child: contenido,
    );
  }
}
