import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/sonido_alerta.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';

/// Algo que el operador debe ver ya, con la app al frente.
sealed class AlertaVivo {
  const AlertaVivo();
}

/// Una o varias solicitudes nuevas: la alarma de pantalla completa.
class AlertaSolicitudes extends AlertaVivo {
  const AlertaSolicitudes(this.solicitudes);

  final List<SolicitudAbierta> solicitudes;
}

/// Un aviso de la negociación que el servidor ya armó (contraoferta, oferta
/// aceptada o rechazada, adjudicación): el texto y el destino son los suyos.
class AlertaAviso extends AlertaVivo {
  const AlertaAviso(this.aviso);

  final Aviso aviso;

  /// La adjudicación pide la pantalla de alarma; el resto, un banner.
  bool get pantallaCompleta => aviso.tipo == 'solicitud_adjudicada';
}

class AlertasEstado {
  const AlertasEstado({this.cola = const [], this.porCalificar});

  final List<AlertaVivo> cola;

  /// El trabajo que acaba de terminar o rescindirse y se puede calificar: va
  /// aparte de la cola de alarmas y no suena ni vibra.
  final PorCalificar? porCalificar;

  /// Una alerta a la vez: la primera de la cola.
  AlertaVivo? get actual => cola.isEmpty ? null : cola.first;
}

/// Revisa en primer plano, cada vez que el host lo pide, las solicitudes
/// nuevas y los avisos de la cuenta, y deja una cola de alertas para mostrar.
/// No hay push: es online-first y sin red no hace nada ni encola. El servidor
/// decide qué solicitudes ve el operador y qué avisos genera; la app solo
/// respeta lo que el operador activó y su disponibilidad.
class AlertasEnVivoCubit extends Cubit<AlertasEstado> {
  AlertasEnVivoCubit({
    required CuentaProveedorRepositorio cuenta,
    required AvisosRepositorio preferencias,
    required MercadoRepositorio mercado,
    required BandejaRepositorio bandeja,
    required SolicitudesVistasStore vistas,
    required BusDeCambios puente,
    ContratosRepositorio? contratos,
    PresentadorAvisos? presentador,
    NotificadorLocal? notificador,
    ControlNotificaciones? control,
    SonidoAlerta sonido = const SonidoAlertaSilencioso(),
    this.topeDeLaAlarma = topeSonidoAlarma,
  }) : _cuenta = cuenta,
       _preferencias = preferencias,
       _mercado = mercado,
       _vistas = vistas,
       _avisos = presentador == null
           ? null
           : RevisorAvisos(
               bandeja: bandeja,
               presentador: presentador,
               bus: puente,
             ),
       _notificador = notificador,
       _control = control,
       _alarma = control is ControlAlarma ? control as ControlAlarma : null,
       _sonido = sonido,
       _contratos = contratos,
       _bus = puente,
       super(const AlertasEstado()) {
    _cambios = _bus.cambios.listen((c) => unawaited(_alCambiar(c)));
    _retirados = _bus.avisosRetirados.listen(_descartarDeSolicitud);
    _omitidas = _alarma?.omisiones.listen(_omitidaDesdeLaNotificacion);
  }

  final CuentaProveedorRepositorio _cuenta;
  final AvisosRepositorio _preferencias;
  final MercadoRepositorio _mercado;
  final SolicitudesVistasStore _vistas;
  final RevisorAvisos? _avisos;
  final NotificadorLocal? _notificador;
  final ControlNotificaciones? _control;
  final ControlAlarma? _alarma;
  final SonidoAlerta _sonido;

  /// Cuánto suena la alarma como máximo; pasado el tope la notificación
  /// queda en la bandeja, muda, y la alarma sale de la cola.
  final Duration topeDeLaAlarma;
  Timer? _tope;
  StreamSubscription<int>? _omitidas;

  /// Sin él (la demo) no hay trabajos que leer ni aviso de calificar.
  final ContratosRepositorio? _contratos;
  final BusDeCambios _bus;
  StreamSubscription<CambioDeSolicitud>? _cambios;
  StreamSubscription<int>? _retirados;

  /// Trabajos ya avisados en esta sesión: uno por trabajo, llegue el cambio
  /// por socket, push o consulta.
  final _avisados = <int>{};

  /// Pasada la primera revisión la app ya arrancó: lo que ya estaba terminado
  /// lo muestran las tarjetas, no un banner.
  bool _arrancada = false;

  static const idNotificacionSolicitudes = 7001;

  bool _revisando = false;

  /// Si la cuenta estaba aprobada en la revisión anterior.
  bool? _aprobada;

  /// Una revisión: cuenta aprobada, avisos de la negociación y, si el
  /// operador está disponible, solicitudes nuevas. Sin red, no hace nada.
  Future<void> revisar() async {
    if (_revisando || isClosed) return;
    _revisando = true;
    try {
      final cuenta = await _cuenta.estado();
      // La cuenta sin aprobar no lee la bandeja: el cambio se nota aquí.
      final antes = _aprobada;
      _aprobada = cuenta.aprobada;
      if (antes != null && antes != cuenta.aprobada) {
        _bus.publicarCuentaActualizada();
      }
      if (!cuenta.aprobada) return;
      await _revisarAvisos();
      final disponible =
          cuenta.disponibilidad.valor == Disponibilidad.disponible &&
          cuenta.disponibilidadProveedor.valor == Disponibilidad.disponible;
      if (disponible) await _revisarSolicitudes();
    } on FallaMarketplace {
      // Sin red o con un rechazo: no se avisa ni se encola; la próxima
      // revisión lo intenta de nuevo.
    } finally {
      _revisando = false;
      _arrancada = true;
    }
  }

  /// Un cambio de una solicitud: se relee el trabajo y, si terminó o se
  /// rescindió y el servidor deja calificar al cliente, se avisa una sola vez.
  Future<void> _alCambiar(CambioDeSolicitud cambio) async {
    final id = cambio.solicitudId;
    final contratos = _contratos;
    if (contratos == null || !_arrancada || cambio.esMensaje || isClosed) {
      return;
    }
    if (_avisados.contains(id) || _bus.trabajoAbierto(id)) return;
    _avisados.add(id);
    var avisado = false;
    try {
      final c = await contratos.trabajoPorSolicitud(id);
      final puede =
          c != null &&
          (c.estado == EstadoContrato.finalizado ||
              c.estado == EstadoContrato.rescindido) &&
          c.puedeCalificarCliente;
      if (puede && !isClosed && !_bus.trabajoAbierto(id)) {
        emit(
          AlertasEstado(
            cola: state.cola,
            porCalificar: PorCalificar(
              solicitudId: id,
              rescindido: c.estado == EstadoContrato.rescindido,
              nombre: c.contactoNombre,
            ),
          ),
        );
        avisado = true;
      }
    } on Object {
      // Sin red o con un rechazo: no se avisa; un cambio posterior reintenta.
    }
    if (!avisado) _avisados.remove(id);
  }

  /// Cierra el aviso de calificar.
  void descartarPorCalificar() {
    if (state.porCalificar == null) return;
    emit(AlertasEstado(cola: state.cola));
  }

  @override
  Future<void> close() {
    _tope?.cancel();
    unawaited(_omitidas?.cancel());
    unawaited(_cambios?.cancel());
    unawaited(_retirados?.cancel());
    return super.close();
  }

  /// Quita de la cola lo que ya no está disponible: [solicitudId] sale de la
  /// alarma de solicitudes (y la alarma, si se queda vacía) y del banner de
  /// «Nueva solicitud». Las demás alertas no se tocan.
  void _descartarDeSolicitud(int solicitudId) =>
      _podarCola((id) => id == solicitudId);

  /// Deja en la cola solo lo que [sobra] no marca. Si cambia la alerta actual
  /// y hay una alarma en pantalla, esta se cierra sola (ver el host).
  void _podarCola(bool Function(int solicitudId) sobra) {
    if (isClosed) return;
    var cambio = false;
    final cola = <AlertaVivo>[];
    for (final a in state.cola) {
      switch (a) {
        case AlertaSolicitudes(solicitudes: final lista):
          final quedan = [
            for (final s in lista)
              if (!sobra(s.id)) s,
          ];
          if (quedan.length != lista.length) cambio = true;
          if (quedan.isNotEmpty) cola.add(AlertaSolicitudes(quedan));
        case AlertaAviso(aviso: final av)
            when av.tipo == 'nueva_solicitud_abierta' &&
                av.recursoTipo == 'solicitud' &&
                sobra(av.recursoId):
          cambio = true;
        case AlertaAviso():
          cola.add(a);
      }
    }
    if (!cambio) return;
    emit(AlertasEstado(cola: cola, porCalificar: state.porCalificar));
    if (!cola.any((c) => c is AlertaSolicitudes)) {
      _tope?.cancel();
      unawaited(_control?.cancelar(idNotificacionSolicitudes));
    }
  }

  Future<void> _revisarAvisos() async {
    final revisor = _avisos;
    if (revisor == null) return;
    final nuevos = await revisor.revisar();
    final alertas = [
      for (final a in nuevos)
        if (!_yEnCola(a.id)) AlertaAviso(a),
    ];
    if (alertas.isNotEmpty && !isClosed) {
      emit(
        AlertasEstado(
          cola: [...state.cola, ...alertas],
          porCalificar: state.porCalificar,
        ),
      );
    }
  }

  bool _yEnCola(int avisoId) =>
      state.cola.any((c) => c is AlertaAviso && c.aviso.id == avisoId);

  Future<void> _revisarSolicitudes() async {
    final preferencias = await _preferencias.leer();
    final pagina = await _mercado.solicitudes(const FiltrosMapa());
    final actuales = {for (final s in pagina.solicitudes) s.id};
    // Lo que el servidor ya no devuelve no puede seguir en una alarma.
    _podarCola((id) => !actuales.contains(id));
    final anteriores = await _vistas.leer();
    await _vistas.guardar(actuales);
    if (anteriores == null || !preferencias.nuevasSolicitudes) return;
    final nuevas = [
      for (final s in pagina.solicitudes)
        if (!anteriores.contains(s.id) &&
            preferencias.aplicaA(s) &&
            !preferencias.tiposAplicacionExcluidos.contains(s.tipoAplicacion))
          s,
    ];
    if (nuevas.isEmpty || isClosed) return;
    await _encolarSolicitudes(nuevas);
  }

  Future<void> _encolarSolicitudes(List<SolicitudAbierta> nuevas) async {
    final cola = [...state.cola];
    final i = cola.indexWhere((c) => c is AlertaSolicitudes);
    if (i >= 0) {
      // Ya hay una alarma: se suman a ella, sin volver a sonar.
      final actuales = (cola[i] as AlertaSolicitudes).solicitudes;
      final ids = {for (final s in actuales) s.id};
      cola[i] = AlertaSolicitudes([
        ...actuales,
        for (final s in nuevas)
          if (!ids.contains(s.id)) s,
      ]);
      emit(AlertasEstado(cola: cola, porCalificar: state.porCalificar));
      return;
    }
    emit(
      AlertasEstado(
        cola: [...cola, AlertaSolicitudes(nuevas)],
        porCalificar: state.porCalificar,
      ),
    );
    // Una vez por alerta: solo llega acá con avisos activos y disponible. Con
    // notificador el sonido es el de la alarma (canal con atributos de
    // alarma, repetido hasta el tope); el tono corto queda para la demo.
    if (_notificador == null) await _sonido.sonar();
    await _notificarSolicitudes(nuevas);
    _armarTope(nuevas.length == 1 ? nuevas.first.id : null);
  }

  /// La notificación del sistema, en su canal de alta prioridad: da el sonido
  /// y la vibración del canal con la app al frente.
  Future<void> _notificarSolicitudes(List<SolicitudAbierta> nuevas) async {
    final textos = AppLocalizationsEs();
    final una = nuevas.length == 1;
    final s = nuevas.first;
    try {
      await _notificador?.mostrar(
        id: idNotificacionSolicitudes,
        titulo: una
            ? textos.alarmaNotificacionUna(
                s.lugar ?? textos.alarmaLugarPorDefecto,
              )
            : textos.alarmaTituloVarias(nuevas.length),
        cuerpo: una
            ? textos.alarmaNotificacionCuerpoUna(
                FormatoMarketplace.hectareas(s.hectareas),
                FormatoMarketplace.bs(s.precioHaPropuesto),
              )
            : textos.alarmaNotificacionCuerpoVarias,
        canal: CanalAviso.nuevasSolicitudes,
        categoria: CategoriaAviso.nuevasSolicitudes,
        carga: _carga(una ? s.id : null),
      );
    } on Object {
      // Sin permiso del sistema la alarma de la app sigue.
    }
  }

  /// Lo que abre la notificación de la alarma al tocarla: el detalle de la
  /// solicitud, o la lista si llegaron varias.
  static String _carga(int? solicitudId) => solicitudId == null
      ? 'solicitudes:0'
      : DestinoAviso('solicitud', solicitudId).carga;

  String? _cargaDeLaAlarma = 'solicitudes:0';

  /// A los [topeDeLaAlarma] la notificación deja de sonar y queda en la
  /// bandeja del sistema (el sistema también corta su propio bucle).
  void _armarTope(int? solicitudId) {
    _cargaDeLaAlarma = _carga(solicitudId);
    _tope?.cancel();
    _tope = Timer(topeDeLaAlarma, () {
      if (isClosed || !state.cola.any((c) => c is AlertaSolicitudes)) return;
      unawaited(_silenciarNotificacion());
      // Una alarma no atendida sale de la cola: la siguiente solicitud nueva
      // arma una alarma propia y vuelve a sonar.
      emit(
        AlertasEstado(
          cola: [
            for (final c in state.cola)
              if (c is! AlertaSolicitudes) c,
          ],
          porCalificar: state.porCalificar,
        ),
      );
    });
  }

  Future<void> _silenciarNotificacion() async {
    try {
      await _alarma?.omitir(idNotificacionSolicitudes, carga: _cargaDeLaAlarma);
    } on Object {
      // Sin permiso o sin plugin: la alarma de la app sigue.
    }
  }

  /// «Omitir» en la notificación: la pantalla de alarma de esas solicitudes
  /// se cierra (el sonido ya lo cortó el notificador).
  void _omitidaDesdeLaNotificacion(int id) {
    if (id != idNotificacionSolicitudes || isClosed) return;
    _tope?.cancel();
    final cola = [
      for (final c in state.cola)
        if (c is! AlertaSolicitudes) c,
    ];
    if (cola.length == state.cola.length) return;
    emit(AlertasEstado(cola: cola, porCalificar: state.porCalificar));
  }

  /// «Omitir» en la pantalla de alarma: detiene el sonido y deja la
  /// notificación en la bandeja, muda; el aviso sigue en la campana.
  void omitir() {
    final actual = state.actual;
    if (actual == null) return;
    if (actual is AlertaSolicitudes) {
      _tope?.cancel();
      unawaited(_silenciarNotificacion());
      emit(
        AlertasEstado(
          cola: state.cola.skip(1).toList(),
          porCalificar: state.porCalificar,
        ),
      );
      return;
    }
    descartar();
  }

  /// Cierra la alerta actual («Ver» o volver atrás): retira su notificación.
  void descartar() {
    final actual = state.actual;
    if (actual == null) return;
    emit(
      AlertasEstado(
        cola: state.cola.skip(1).toList(),
        porCalificar: state.porCalificar,
      ),
    );
    if (actual is AlertaSolicitudes) {
      _tope?.cancel();
      _control?.cancelar(idNotificacionSolicitudes);
    }
  }
}
