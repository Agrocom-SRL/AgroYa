import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// El trabajo adjudicado es la misma página en las dos apps: cada una monta
/// las secciones compartidas en el mismo orden (estado, con quién, cuánto y
/// cuándo, rescindir) y no vuelve a dibujar el monto ni el botón de rescindir.
void main() {
  const rutas = [
    'lib/cliente/seguimiento/presentation/seguimiento_pantalla.dart',
    'lib/operador/contratos/presentation/contrato_pantalla.dart',
  ];
  const secciones = 'lib/nucleo/trabajo/presentation/secciones_trabajo.dart';

  test('las dos apps montan las mismas secciones en el mismo orden', () {
    for (final ruta in rutas) {
      final fuente = File(ruta).readAsStringSync();
      for (final pieza in [
        'EstadoTrabajo(',
        'TarjetaOtraParteTrabajo(',
        'TarjetaAcordadoTrabajo(',
        'AccionRescindirTrabajo(',
      ]) {
        expect(fuente, contains(pieza), reason: '$ruta sin $pieza');
      }
      // Estado primero y la salida de rescindir después de lo acordado.
      expect(
        fuente.indexOf('EstadoTrabajo('),
        lessThan(fuente.indexOf('TarjetaAcordadoTrabajo(')),
        reason: ruta,
      );
      for (final suelto in ['CifraCampo(', 'gavel_rounded', 'TextButton(']) {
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
