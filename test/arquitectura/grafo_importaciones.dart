// Ayuda de las pruebas de arquitectura: lee `lib/` y arma el grafo de
// importaciones (ADR 0009). Solo lee archivos; no usa widgets.

import 'dart:io';

final RegExp _patron = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Grafo de `lib/`: clave y valores son rutas relativas a `lib/`, con `/`
/// (por ejemplo `nucleo/flavor.dart`). Solo incluye imports internos que
/// existen; ignora `dart:` y paquetes ajenos.
Map<String, Set<String>> cargarGrafo([String carpetaLib = 'lib']) {
  final lib = Directory(carpetaLib).absolute;
  final raiz = lib.path.replaceAll('\\', '/');
  String rel(String ruta) {
    final r = ruta.replaceAll('\\', '/');
    return r.startsWith('$raiz/') ? r.substring(raiz.length + 1) : r;
  }

  final archivos = lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !_esGenerado(f.path))
      .toList();
  final existentes = {for (final f in archivos) rel(f.path)};
  final grafo = <String, Set<String>>{};
  for (final f in archivos) {
    final destinos = <String>{};
    for (final m in _patron.allMatches(f.readAsStringSync())) {
      final uri = m.group(1)!;
      if (uri.startsWith('dart:')) continue;
      String? destino;
      if (uri.startsWith('package:agroya/')) {
        destino = uri.substring('package:agroya/'.length);
      } else if (!uri.startsWith('package:')) {
        destino = rel(f.uri.resolve(uri).toFilePath());
      }
      if (destino != null && existentes.contains(destino)) {
        destinos.add(destino);
      }
    }
    grafo[rel(f.path)] = destinos;
  }
  return grafo;
}

/// Cierre transitivo de imports desde [raiz] (incluye la raíz).
Set<String> alcanzables(Map<String, Set<String>> grafo, String raiz) {
  final vistos = <String>{raiz};
  final pendientes = [raiz];
  while (pendientes.isNotEmpty) {
    for (final d in grafo[pendientes.removeLast()] ?? const <String>{}) {
      if (vistos.add(d)) pendientes.add(d);
    }
  }
  return vistos;
}

/// Los archivos de build_runner solo existen tras generar código (en CI sí,
/// en una copia limpia no) y son `part of` de su fuente: no cuentan.
bool _esGenerado(String ruta) =>
    ruta.endsWith('.g.dart') || ruta.endsWith('.freezed.dart');
