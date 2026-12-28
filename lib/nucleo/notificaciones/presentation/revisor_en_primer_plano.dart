import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Corre [alRevisar] al montarse y cada [periodo] solo mientras la app está
/// al frente (`AppLifecycleState.resumed`): al pasar a segundo plano detiene
/// el temporizador, al volver revisa enseguida y retoma el ritmo, y al
/// desmontarse (cerrar sesión) se detiene. No hay push ni servicio en segundo
/// plano: es online-first y lo que no se puede revisar sin red se reintenta
/// en la próxima vuelta (quien revisa no lanza ni encola nada). Al volver a
/// primer plano además lo publica en el [BusDeCambios] (si hay uno en el
/// árbol) para que las pantallas abiertas recarguen.
///
/// Con un [PuenteSocket] en el árbol: al volver a primer plano reconecta el
/// socket si estaba caído, y mientras está conectado espacia la consulta a
/// [periodoConSocket] (nunca la apaga); al caerse vuelve a [periodo] de
/// inmediato. Cuando el puente pide releer (conectó tarde o tras una caída)
/// revisa enseguida.
///
/// Cada vuelta se publica en el bus (`consultaPeriodica`): la usa el estado de
/// la cuenta mientras no está aprobada.
///
/// Un cambio que llega por el socket o el push (no los que publica la propia
/// consulta, que se repetirían en bucle) pide una revisión enseguida, sin
/// esperar al temporizador, y otra [repasoTrasCambio] después: el servidor
/// avisa del cambio antes de dejar escrito el aviso de la bandeja. Tras cada
/// una la campana relee su insignia. Varios cambios seguidos se juntan en una
/// sola revisión ([antirrebote]).
class RevisorEnPrimerPlano extends StatefulWidget {
  const RevisorEnPrimerPlano({
    required this.alRevisar,
    required this.child,
    this.periodo = const Duration(seconds: 30),
    this.periodoConSocket = const Duration(seconds: 120),
    this.antirrebote = const Duration(milliseconds: 300),
    this.repasoTrasCambio = const Duration(seconds: 3),
    super.key,
  });

  final Future<void> Function() alRevisar;
  final Duration periodo;

  /// Ritmo de la consulta mientras el socket está conectado.
  final Duration periodoConSocket;

  /// Cuánto se espera a juntar cambios seguidos antes de revisar.
  final Duration antirrebote;

  /// Segunda revisión tras un cambio en vivo, para el aviso que tarda.
  final Duration repasoTrasCambio;
  final Widget child;

  @override
  State<RevisorEnPrimerPlano> createState() => _RevisorEnPrimerPlanoState();
}

class _RevisorEnPrimerPlanoState extends State<RevisorEnPrimerPlano>
    with WidgetsBindingObserver {
  Timer? _temporizador;
  Timer? _espera;
  Timer? _repaso;
  StreamSubscription<CambioDeSolicitud>? _cambios;
  StreamSubscription<void>? _relecturas;

  /// El «volvió a primer plano» que publicó este mismo widget: ya revisa.
  var _propio = false;
  BusDeCambios? _bus;
  PuenteSocket? _socket;
  var _activo = false;

  Duration get _periodoActual => (_socket?.conectado.value ?? false)
      ? widget.periodoConSocket
      : widget.periodo;

  @override
  void initState() {
    super.initState();
    _bus = context.read<BusDeCambios?>();
    _socket = context.read<PuenteSocket?>();
    _socket?.conectado.addListener(_alCambiarSocket);
    _cambios = _bus?.cambios.listen(_alCambio);
    _relecturas = _bus?.alVolverAPrimerPlano.listen((_) => _alRelectura());
    WidgetsBinding.instance.addObserver(this);
    final estado = WidgetsBinding.instance.lifecycleState;
    if (estado == null || estado == AppLifecycleState.resumed) _iniciar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _propio = _bus != null;
      _bus?.publicarPrimerPlano();
      unawaited(_socket?.alVolverAPrimerPlano());
      _iniciar();
    } else {
      _detener();
    }
  }

  void _iniciar() {
    _activo = true;
    unawaited(_revisar());
    _armar();
  }

  void _armar() {
    _temporizador?.cancel();
    _temporizador = Timer.periodic(
      _periodoActual,
      (_) => unawaited(_revisar()),
    );
  }

  void _alCambio(CambioDeSolicitud c) {
    final enVivo =
        c.fuente == FuenteDeCambio.socket || c.fuente == FuenteDeCambio.push;
    if (!enVivo || !_activo) return;
    _espera?.cancel();
    _espera = Timer(widget.antirrebote, () {
      _espera = null;
      unawaited(_revisarYAvisar());
    });
    _repaso?.cancel();
    _repaso = Timer(widget.repasoTrasCambio, () {
      _repaso = null;
      unawaited(_revisarYAvisar());
    });
  }

  /// El socket conectó tarde o tras una caída y pide releer todo: también la
  /// bandeja, sin esperar al ritmo espaciado que empieza ahora.
  void _alRelectura() {
    if (_propio) {
      _propio = false;
      return;
    }
    if (!_activo) return;
    _espera?.cancel();
    _espera = Timer(widget.antirrebote, () {
      _espera = null;
      unawaited(_revisarYAvisar());
    });
  }

  Future<void> _revisarYAvisar() async {
    if (!_activo) return;
    await _revisar();
    if (_activo && mounted) _bus?.avisarBandeja();
  }

  void _alCambiarSocket() {
    if (_activo) _armar();
  }

  Future<void> _revisar() async {
    _bus?.publicarConsultaPeriodica();
    try {
      await widget.alRevisar();
    } on Object {
      // Una revisión que falla no debe tumbar la app: la próxima reintenta.
    }
  }

  void _detener() {
    _activo = false;
    _espera?.cancel();
    _repaso?.cancel();
    _temporizador?.cancel();
    _temporizador = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _socket?.conectado.removeListener(_alCambiarSocket);
    unawaited(_cambios?.cancel());
    unawaited(_relecturas?.cancel());
    _detener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
