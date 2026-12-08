import 'dart:async';

import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';

/// Estado en memoria del proveedor en modo demo. Lo comparten los flavors
/// `operador`: la bandeja, el perfil y los drones son del
/// proveedor, no de un rol.
class AlmacenDemoProveedor {
  AlmacenDemoProveedor({DatosDemo? datos}) : datos = datos ?? DatosDemo() {
    _ofertas = this.datos.ofertasIniciales();
  }

  final DatosDemo datos;
  late List<Oferta> _ofertas;
  final _ofertasCambios = StreamController<List<Oferta>>.broadcast();
  final _redCambios = StreamController<bool>.broadcast();
  final _respuestas = <String, ResultadoRespuestaOferta>{};
  bool _enLinea = true;

  Proveedor get operador => datos.operadorDemo;

  List<Oferta> get ofertas => List.unmodifiable(_ofertas);

  /// Hay red en el dispositivo. La demo arranca en línea.
  bool get enLinea => _enLinea;

  set enLinea(bool valor) {
    if (valor == _enLinea) return;
    _enLinea = valor;
    _redCambios.add(valor);
  }

  Stream<bool> observarRed() async* {
    yield _enLinea;
    yield* _redCambios.stream;
  }

  Stream<List<Oferta>> observarOfertas() async* {
    yield ofertas;
    yield* _ofertasCambios.stream;
  }

  Oferta? oferta(String id) {
    for (final o in _ofertas) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Registra la respuesta una sola vez por clave (idempotencia) y quita la
  /// oferta de la bandeja.
  ResultadoRespuestaOferta responder(
    String clave,
    String ofertaId,
    ResultadoRespuestaOferta Function(Oferta) decidir,
  ) {
    final previa = _respuestas[clave];
    if (previa != null) return previa;
    final o = oferta(ofertaId);
    if (o == null) return ResultadoRespuestaOferta.expirada;
    final resultado = decidir(o);
    _respuestas[clave] = resultado;
    _ofertas = _ofertas.where((x) => x.id != ofertaId).toList();
    _ofertasCambios.add(ofertas);
    return resultado;
  }
}
