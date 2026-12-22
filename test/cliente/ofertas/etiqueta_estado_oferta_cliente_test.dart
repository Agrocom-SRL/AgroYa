// El texto que el cliente lee para cada estado de una oferta. Lo fija porque
// el enum es compartido con el operador y cada app pone su texto: el cliente
// ve «Contraofertada» donde el operador ve «Respondida».

import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada estado de oferta tiene el texto del cliente', () {
    final etiquetas = {for (final e in EstadoOferta.values) e: e.etiqueta};

    expect(etiquetas, {
      EstadoOferta.vigente: 'Vigente',
      EstadoOferta.aceptada: 'Aceptada',
      EstadoOferta.reemplazada: 'Contraofertada',
      EstadoOferta.rechazada: 'Rechazada',
      EstadoOferta.retirada: 'Retirada',
      EstadoOferta.vencida: 'Vencida',
      EstadoOferta.cerrada: 'Cerrada',
    });
  });
}
