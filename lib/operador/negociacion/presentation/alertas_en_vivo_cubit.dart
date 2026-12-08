import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/domain/puente_en_vivo.dart';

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
  const AlertasEstado({this.cola = const []});

  final List<AlertaVivo> cola;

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
    required PuenteEnVivo puente,
    PresentadorAvisos? presentador,
    NotificadorLocal? notificador,
    ControlNotificaciones? control,
  }) : _cuenta = cuenta,
       _preferencias = preferencias,
       _mercado = mercado,
       _bandeja = bandeja,
       _vistas = vistas,
       _puente = puente,
       _presentador = presentador,
       _notificador = notificador,
       _control = control,
       super(const AlertasEstado());

  final CuentaProveedorRepositorio _cuenta;
  final AvisosRepositorio _preferencias;
  final MercadoRepositorio _mercado;
  final BandejaRepositorio _bandeja;
  final SolicitudesVistasStore _vistas;
  final PuenteEnVivo _puente;
  final PresentadorAvisos? _presentador;
  final NotificadorLocal? _notificador;
  final ControlNotificaciones? _control;

  static const idNotificacionSolicitudes = 7001;

  bool _revisando = false;

  /// Una revisión: cuenta aprobada, avisos de la negociación y, si el
  /// operador está disponible, solicitudes nuevas. Sin red, no hace nada.
  Future<void> revisar() async {
    if (_revisando || isClosed) return;
    _revisando = true;
    try {
      final cuenta = await _cuenta.estado();
      if (!cuenta.puedeVerMapa) return;
      await _revisarAvisos();
      final disponible =
          cuenta.disponibilidad.valor == Disponibilidad.disponible &&
          cuenta.disponibilidadEmpresa.valor == Disponibilidad.disponible;
      if (disponible) await _revisarSolicitudes();
    } on FallaMarketplace {
      // Sin red o con un rechazo: no se avisa ni se encola; la próxima
      // revisión lo intenta de nuevo.
    } finally {
      _revisando = false;
    }
  }

  Future<void> _revisarAvisos() async {
    final presentador = _presentador;
    if (presentador == null) return;
    final bandeja = await _bandeja.leer();
    final refrescar = <int>{};
    final nuevos = await presentador.presentarNuevos(
      bandeja,
      omitir: (a) {
        final solicitud = a.recursoTipo == 'solicitud' ? a.recursoId : null;
        if (solicitud == null) return false;
        if (a.canal == CanalAviso.mensajes &&
            _puente.chatAbierto.value == solicitud) {
          return true;
        }
        if (a.canal == CanalAviso.ofertas &&
            _puente.negociacionAbierta.value == solicitud) {
          refrescar.add(solicitud);
          return true;
        }
        return false;
      },
    );
    refrescar.forEach(_puente.refrescar);
    if (nuevos.isNotEmpty) _puente.avisarBandeja();
    final alertas = [
      for (final a in nuevos)
        if (a.canal == CanalAviso.ofertas && !_yEnCola(a.id)) AlertaAviso(a),
    ];
    if (alertas.isNotEmpty && !isClosed) {
      emit(AlertasEstado(cola: [...state.cola, ...alertas]));
    }
  }

  bool _yEnCola(int avisoId) =>
      state.cola.any((c) => c is AlertaAviso && c.aviso.id == avisoId);

  Future<void> _revisarSolicitudes() async {
    final preferencias = await _preferencias.leer();
    final pagina = await _mercado.solicitudes(const FiltrosMapa());
    final actuales = {for (final s in pagina.solicitudes) s.id};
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
      emit(AlertasEstado(cola: cola));
      return;
    }
    emit(AlertasEstado(cola: [...cola, AlertaSolicitudes(nuevas)]));
    await _notificarSolicitudes(nuevas);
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
        carga: una ? DestinoAviso('solicitud', s.id).carga : 'solicitudes:0',
      );
    } on Object {
      // Sin permiso del sistema la alarma de la app sigue.
    }
  }

  /// Cierra la alerta actual («Ahora no», «Ver» o volver atrás).
  void descartar() {
    final actual = state.actual;
    if (actual == null) return;
    emit(AlertasEstado(cola: state.cola.skip(1).toList()));
    if (actual is AlertaSolicitudes) {
      _control?.cancelar(idNotificacionSolicitudes);
    }
  }
}
