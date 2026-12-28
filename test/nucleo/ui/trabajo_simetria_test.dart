import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// El trabajo adjudicado es la misma página en las dos apps: cada una monta
/// las secciones compartidas en el mismo orden (con quién, cuánto y cuándo,
/// rescindir; el estado del cliente es la insignia de su solicitud) y no vuelve a dibujar el monto ni el botón de rescindir.
void main() {
  const rutas = [
    'lib/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart',
    'lib/operador/contratos/presentation/contrato_pantalla.dart',
  ];
  const secciones = 'lib/nucleo/trabajo/presentation/secciones_trabajo.dart';

  test('las dos apps montan las mismas secciones en el mismo orden', () {
    for (final ruta in rutas) {
      final fuente = File(ruta).readAsStringSync();
      for (final pieza in [
        'TarjetaOtraParteTrabajo(',
        'TarjetaAcordadoTrabajo(',
        'SeccionAvances(',
        'AccionRescindirTrabajo(',
      ]) {
        expect(fuente, contains(pieza), reason: '$ruta sin $pieza');
      }
      // Las fotos del avance van debajo de lo acordado y rescindir, al final.
      final fotos = fuente.indexOf('SeccionAvances(');
      expect(
        fuente.indexOf('TarjetaAcordadoTrabajo('),
        lessThan(fotos),
        reason: ruta,
      );
      expect(
        fotos,
        lessThan(fuente.indexOf('AccionRescindirTrabajo(')),
        reason: ruta,
      );
      for (final suelto in ["'monto-acordado'", 'gavel_rounded']) {
        expect(fuente, isNot(contains(suelto)), reason: '$ruta dibuja $suelto');
      }
    }
  });

  test('las secciones compartidas traen las mismas claves', () {
    final fuente = File(secciones).readAsStringSync();
    for (final clave in [
      'trabajo-estado',
      'aviso-rescision',
      'trabajo-chat',
      'trabajo-dron',
      'trabajo-contacto',
      'monto-acordado',
      'rescindir-contrato',
    ]) {
      expect(fuente, contains("'$clave'"), reason: 'sin $clave');
    }
  });
}
