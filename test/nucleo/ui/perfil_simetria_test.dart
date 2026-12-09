import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// El perfil es la misma página en las dos apps: monta las mismas piezas
/// comunes en el mismo orden y las claves viven una sola vez en `nucleo/`.
void main() {
  const rutas = [
    'lib/cliente/cuenta/presentation/cuenta_pantalla.dart',
    'lib/operador/perfil/presentation/perfil_pantalla.dart',
  ];
  const secciones =
      'lib/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';

  test('las dos apps montan las secciones comunes en el mismo orden', () {
    const orden = [
      'FilaMisDatosPerfil(',
      'FilaVerificacionPerfil(',
      'SeccionesCuentaPerfil.filasMiCuenta(',
      'FilaCalificacionesPerfil(',
      'GrupoAyudaPerfil()',
      'GrupoPrivacidadPerfil(',
      'BotonCerrarSesionPerfil(',
    ];
    for (final ruta in rutas) {
      final f = File(ruta).readAsStringSync();
      var desde = 0;
      for (final pieza in orden) {
        final i = f.indexOf(pieza, desde);
        expect(i, greaterThanOrEqualTo(0), reason: '$ruta sin $pieza');
        desde = i;
      }
      expect(f, contains('InsigniaEstadoPerfil('), reason: ruta);
      expect(f, contains('context.insetInferior'), reason: ruta);
      for (final propio in [
        "Key('perfil-calificaciones')",
        "Key('perfil-mis-datos')",
        "Key('perfil-verificacion')",
        "Key('perfil-insignia",
        'Icons.star_outline_rounded',
      ]) {
        expect(f, isNot(contains(propio)), reason: '$ruta redibuja $propio');
      }
    }
  });

  test('las piezas comunes traen las mismas claves', () {
    final f = File(secciones).readAsStringSync();
    for (final clave in [
      'perfil-mis-datos',
      'perfil-verificacion',
      'perfil-datos-personales',
      'perfil-telefono',
      'perfil-contrasena',
      'perfil-calificaciones',
      'perfil-ayuda-soporte',
      'perfil-eliminar-cuenta',
      'perfil-cerrar-sesion',
      'perfil-insignia-estado',
    ]) {
      expect(f, contains("'$clave'"), reason: 'sin $clave');
    }
  });
}
