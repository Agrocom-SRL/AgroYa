import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Suscribe una pantalla a los cambios de una solicitud y llama a
/// [alRecargar] cuando llega uno (de cualquier fuente) o cuando la app vuelve
/// a primer plano. Un antirrebote de [antirrebote] junta varias fuentes que
/// avisan de lo mismo en una sola recarga. Se desuscribe al desmontarse. Sin
/// bus en el árbol (demo y pruebas) no hace nada.
///
/// Por defecto atiende los cambios de la solicitud; con [conMensajes] también
/// los mensajes nuevos de chat.
class SuscripcionASolicitud extends StatefulWidget {
  const SuscripcionASolicitud({
    required this.solicitudId,
    required this.alRecargar,
    required this.child,
    this.conMensajes = false,
    this.antirrebote = const Duration(milliseconds: 300),
    super.key,
  });

  final int solicitudId;

  /// Vuelve a leer la pantalla; recibe el cambio que la originó, o `null` si
  /// fue el regreso a primer plano.
  final FutureOr<void> Function(CambioDeSolicitud? cambio) alRecargar;
  final bool conMensajes;
  final Duration antirrebote;
  final Widget child;

  @override
  State<SuscripcionASolicitud> createState() => _SuscripcionASolicitudState();
}

class _SuscripcionASolicitudState extends State<SuscripcionASolicitud> {
  StreamSubscription<CambioDeSolicitud>? _cambios;
  StreamSubscription<void>? _primerPlano;
  Timer? _espera;
  CambioDeSolicitud? _ultimo;

  @override
  void initState() {
    super.initState();
    final bus = context.read<BusDeCambios?>();
    _cambios = bus?.cambiosDe(widget.solicitudId).listen((c) {
      if (c.esMensaje && !widget.conMensajes) return;
      _programar(c);
    });
    _primerPlano = bus?.alVolverAPrimerPlano.listen((_) => _programar(null));
  }

  void _programar(CambioDeSolicitud? cambio) {
    // Si llegan varios, se conserva el más reciente que trae información.
    _ultimo = cambio ?? _ultimo;
    _espera?.cancel();
    _espera = Timer(widget.antirrebote, () {
      _espera = null;
      final c = _ultimo;
      _ultimo = null;
      if (mounted) unawaited(Future.sync(() => widget.alRecargar(c)));
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    unawaited(_cambios?.cancel());
    unawaited(_primerPlano?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
