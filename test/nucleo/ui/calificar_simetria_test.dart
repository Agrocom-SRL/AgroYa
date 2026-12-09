import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Calificar a la otra parte es la misma página en las dos apps: cada app la
/// monta con su repositorio y su título, y no vuelve a dibujar estrellas,
/// etiquetas ni comentario.
void main() {
  const cliente = 'lib/cliente/calificar/presentation/calificar_pantalla.dart';
  const operador =
      'lib/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
  const pagina = 'lib/nucleo/calificar/presentation/calificar_pagina.dart';

  test('las dos apps montan la página compartida', () {
    for (final ruta in [cliente, operador]) {
      final fuente = File(ruta).readAsStringSync();
      expect(fuente, contains('CalificarPagina('), reason: ruta);
      for (final suelto in ['CalificacionCampo(', 'EtiquetaElegibleCampo(']) {
        expect(fuente, isNot(contains(suelto)), reason: '$ruta dibuja $suelto');
      }
    }
  });

  test('la página compartida trae las mismas acciones y estados', () {
    final fuente = File(pagina).readAsStringSync();
    for (final clave in [
      'enviar-calificacion',
      'comentario-calificacion',
      'error-calificacion',
      'calificar-plazo',
      'calificar-ya',
      'calificar-no-puede',
    ]) {
      expect(fuente, contains("'$clave'"), reason: 'sin $clave');
    }
    expect(fuente, contains('CampoFormularioMarketplace('));
    expect(fuente, contains('EstadoErrorMarketplace('));
  });

  test('«Calificar» en tarjetas y aviso existe en las dos apps', () {
    // La tarjeta de cada app y el aviso (una sola pieza común montada por
    // cada host de alertas) llevan las mismas claves.
    const tarjetas = [
      'lib/cliente/solicitudes/presentation/tarjeta_solicitud.dart',
      'lib/operador/contratos/presentation/contratos_pantalla.dart',
    ];
    for (final ruta in tarjetas) {
      expect(
        File(ruta).readAsStringSync(),
        contains("'tarjeta-calificar'"),
        reason: ruta,
      );
    }
    expect(
      File(
        'lib/nucleo/notificaciones/presentation/aviso_calificar_host.dart',
      ).readAsStringSync(),
      contains("'aviso-calificar'"),
    );
    const hosts = [
      'lib/cliente/en_vivo/presentation/alertas_cliente_host.dart',
      'lib/operador/negociacion/presentation/alertas_en_vivo_host.dart',
    ];
    for (final ruta in hosts) {
      expect(
        File(ruta).readAsStringSync(),
        contains('AvisoCalificarHost('),
        reason: ruta,
      );
    }
  });
}
