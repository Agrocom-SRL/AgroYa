import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';

/// Algo que el cliente debe ver ya, con la app al frente: un aviso de la
/// negociación que el servidor ya armó (el texto y el destino son suyos).
class AlertaCliente {
  const AlertaCliente(
    this.aviso, {
    required this.pantallaCompleta,
    this.oferta,
  });

  final Aviso aviso;

  /// La oferta que originó el aviso, leída del servidor (la misma consulta
  /// que decide la alarma): de ella salen el proveedor y el precio con
  /// formato. Sin ella se muestra el texto del aviso tal cual.
  final OfertaRecibida? oferta;

  /// Un operador aceptó la solicitud (o la adjudicación quedó hecha): la
  /// pantalla de alarma. El resto (oferta nueva, contraoferta) es un banner.
  final bool pantallaCompleta;
}

class AlertasClienteEstado {
  const AlertasClienteEstado({this.cola = const []});

  final List<AlertaCliente> cola;

  /// Una alerta a la vez: la primera de la cola.
  AlertaCliente? get actual => cola.isEmpty ? null : cola.first;
}

/// Revisa en primer plano, cada vez que el host lo pide, los avisos de la
/// cuenta del cliente y deja una cola de alertas para mostrar. No hay push:
/// es online-first y sin red no hace nada ni encola. La bandeja de aceptaciones
/// (hasta 3 conversaciones, la cola que el cliente no ve) la decide el
/// servidor: aquí solo se muestra lo que llega.
///
/// Para distinguir que un operador **aceptó** la solicitud de una contraoferta
/// (los dos llegan como `oferta_recibida`) lee la oferta: el servidor marca
/// `acepta_propuesta` en la que acepta el precio del cliente.
class AlertasClienteCubit extends Cubit<AlertasClienteEstado> {
  AlertasClienteCubit({
    required RevisorAvisos revisor,
    required OfertasRepositorio ofertas,
    this.margenDeAceptacion = const Duration(minutes: 5),
  }) : _revisor = revisor,
       _ofertas = ofertas,
       super(const AlertasClienteEstado());

  final RevisorAvisos _revisor;
  final OfertasRepositorio _ofertas;

  /// Cuánto pueden separarse la oferta y su aviso (los dos los fecha el
  /// servidor) para considerarlos el mismo hecho.
  final Duration margenDeAceptacion;

  bool _revisando = false;

  /// Una revisión de los avisos. Sin red, no hace nada y la próxima lo
  /// intenta de nuevo.
  Future<void> revisar() async {
    if (_revisando || isClosed) return;
    _revisando = true;
    try {
      final nuevos = await _revisor.revisar();
      final alertas = <AlertaCliente>[];
      for (final a in nuevos) {
        if (_yEnCola(a.id)) continue;
        alertas.add(await _armar(a));
      }
      if (alertas.isNotEmpty && !isClosed) {
        emit(AlertasClienteEstado(cola: [...state.cola, ...alertas]));
      }
    } on FallaMarketplace {
      // Sin red o con un rechazo: no se avisa ni se encola.
    } finally {
      _revisando = false;
    }
  }

  bool _yEnCola(int avisoId) => state.cola.any((c) => c.aviso.id == avisoId);

  Future<AlertaCliente> _armar(Aviso aviso) async {
    if (aviso.tipo == 'solicitud_adjudicada') {
      return AlertaCliente(aviso, pantallaCompleta: true);
    }
    if (aviso.tipo != 'oferta_recibida' || aviso.recursoTipo != 'solicitud') {
      return AlertaCliente(aviso, pantallaCompleta: false);
    }
    try {
      final ofertas = await _ofertas.deLaSolicitud('${aviso.recursoId}');
      final delAviso = ofertas.where((o) => _esDelAviso(o, aviso)).toList();
      final oferta =
          delAviso.where((o) => o.aceptaPropuesta).firstOrNull ??
          delAviso.firstOrNull;
      return AlertaCliente(
        aviso,
        pantallaCompleta: oferta?.aceptaPropuesta ?? false,
        oferta: oferta,
      );
    } on Object {
      // Si no se pudo leer, el aviso sale como banner: no se pierde.
      return AlertaCliente(aviso, pantallaCompleta: false);
    }
  }

  bool _esDelAviso(OfertaRecibida o, Aviso aviso) {
    final creada = o.creadaEn;
    return o.autor == AutorOferta.proveedor &&
        o.estado == EstadoOferta.vigente &&
        creada != null &&
        creada.difference(aviso.creadaEn).abs() <= margenDeAceptacion;
  }

  /// Cierra la alerta actual («Ahora no», «Ver» o volver atrás).
  void descartar() {
    if (state.actual == null) return;
    emit(AlertasClienteEstado(cola: state.cola.skip(1).toList()));
  }
}
