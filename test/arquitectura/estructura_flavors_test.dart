// Estructura de `lib/cliente/` y `lib/operador/` (ADR 0009): carpetas de
// función (una por feature) más las de infraestructura `app/`, `di/` y
// `demo/`. Una carpeta nueva debe declararse aquí a propósito.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _infraestructura = {'app', 'di', 'demo'};

/// Carpetas de función permitidas por flavor.
const _funciones = <String, Set<String>>{
  'cliente': {
    'acceso',
    'calificar',
    'chat',
    'contactos',
    'cuenta',
    'cultivos',
    'inicio',
    'ofertas',
    'problema',
    'propiedades',
    'seguimiento',
    'solicitar',
    'solicitudes',
  },
  // Las features del operador viven hoy en nucleo/marketplace/proveedor/
  // (ver _pendientesDeMover); al moverlas se declaran aquí.
  'operador': <String>{},
};

/// Excepciones actuales, con su motivo. Se vacían al reorganizar.
const _excepciones = <String, Set<String>>{
  // `comun`: piezas compartidas entre features del cliente; `red`:
  // infraestructura HTTP y mapeos sin capas propias.
  'cliente': {'comun', 'red'},
  'operador': <String>{},
};

/// Archivos sueltos permitidos en la raíz del flavor.
const _archivosRaiz = <String, Set<String>>{
  'cliente': {'app_cliente.dart'},
  'operador': {'app_operador_demo.dart'},
};

String _nombre(FileSystemEntity e) =>
    e.uri.pathSegments.where((s) => s.isNotEmpty).last;

void main() {
  for (final flavor in ['cliente', 'operador']) {
    group('lib/$flavor', () {
      final hijos = Directory('lib/$flavor').listSync();
      final carpetas = hijos.whereType<Directory>().map(_nombre).toList()
        ..sort();
      final archivos = hijos.whereType<File>().map(_nombre).toList()..sort();
      final funciones = _funciones[flavor]!;
      final excepciones = _excepciones[flavor]!;

      test('solo tiene carpetas de función o infraestructura declaradas', () {
        final permitidas = {..._infraestructura, ...funciones, ...excepciones};
        expect(
          carpetas.where((c) => !permitidas.contains(c)).toList(),
          isEmpty,
          reason:
              'Carpeta no declarada en lib/$flavor: decláralo en '
              'estructura_flavors_test.dart si es una feature nueva.',
        );
      });

      test('las funciones y excepciones declaradas existen', () {
        final declaradas = {...funciones, ...excepciones};
        expect(
          declaradas.where((c) => !carpetas.contains(c)).toList(),
          isEmpty,
          reason: 'Quita de la lista lo que ya no existe.',
        );
      });

      test('solo tiene en la raíz los archivos permitidos', () {
        expect(
          archivos.where((a) => !_archivosRaiz[flavor]!.contains(a)).toList(),
          isEmpty,
        );
      });
    });
  }
}
