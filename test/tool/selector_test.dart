// Pruebas del selector de pruebas por impacto (`tool/selector/`). Corren
// siempre (están en el humo mínimo): si el selector se rompe, el CI no puede
// fiarse de él.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/selector/grafo.dart';
import '../../tool/selector/selector.dart';

void main() {
  // Grafo de juguete:
  //   test/features/a/a_test.dart  -> lib/features/a/a_bloc.dart -> lib/nucleo/util.dart
  //   test/features/b/b_test.dart  -> lib/features/b/b_bloc.dart -> lib/nucleo/util.dart
  //   test/nucleo/otro/otro_test.dart -> lib/nucleo/otro.dart
  //   lib/nucleo/mapa.dart  <-> lib/nucleo/mapa_google.dart (part)
  final grafo = <String, Set<String>>{
    'test/features/a/a_test.dart': {'lib/features/a/a_bloc.dart'},
    'lib/features/a/a_bloc.dart': {'lib/nucleo/util.dart'},
    'test/features/b/b_test.dart': {'lib/features/b/b_bloc.dart'},
    'lib/features/b/b_bloc.dart': {'lib/nucleo/util.dart'},
    'test/nucleo/otro/otro_test.dart': {'lib/nucleo/otro.dart'},
    'lib/nucleo/otro.dart': <String>{},
    'lib/nucleo/util.dart': <String>{},
    'lib/nucleo/mapa.dart': {'lib/nucleo/mapa_google.dart'},
    'lib/nucleo/mapa_google.dart': {'lib/nucleo/mapa.dart'},
  };
  final existentes = <String>{...grafo.keys, ...pruebasHumo};

  // Fuentes de juguete: dos pruebas de goldens y una foto referenciada.
  const fuentes = <String, String>{
    'test/ui/pantalla_a/goldens_test.dart':
        "matchesGoldenFile('goldens/\$nombre.png')",
    'test/ui/pantalla_b/ayudas.dart':
        "matchesGoldenFile(\n  'goldens/b_\${x}_\$y.png')",
    'test/ui/pantalla_b/b_uno_test.dart': "import 'ayudas.dart';",
    'test/ui/pantalla_b/b_dos_test.dart': "import 'ayudas.dart';",
    'test/nucleo/ui/componentes/tarjeta_test.dart':
        "matchesGoldenFile('../goldens/tarjeta_claro.png')",
    'test/ui/pantalla_c/literal_test.dart':
        "matchesGoldenFile('otra_carpeta/fijo_claro.png')",
    'test/ui/pantalla_d/nombre_test.dart': "// ver fijo_oscuro.png",
    'lib/nucleo/ui/imagenes.dart': "'assets/imagenes/foto_campo.jpg'",
  };
  final grafoGoldens = <String, Set<String>>{
    ...grafo,
    'test/ui/pantalla_a/goldens_test.dart': <String>{},
    'test/ui/pantalla_b/ayudas.dart': <String>{},
    'test/ui/pantalla_b/b_uno_test.dart': {'test/ui/pantalla_b/ayudas.dart'},
    'test/ui/pantalla_b/b_dos_test.dart': {'test/ui/pantalla_b/ayudas.dart'},
    'test/nucleo/ui/componentes/tarjeta_test.dart': <String>{},
    'test/ui/pantalla_c/literal_test.dart': <String>{},
    'test/ui/pantalla_d/nombre_test.dart': <String>{},
    'lib/nucleo/ui/imagenes.dart': <String>{},
    'lib/features/a/a_bloc.dart': {
      'lib/nucleo/util.dart',
      'lib/nucleo/ui/imagenes.dart',
    },
  };
  final existentesG = <String>{...grafoGoldens.keys, ...pruebasHumo};

  Seleccion sel(List<String> cambiados) => seleccionar(
    cambiados: cambiados,
    grafo: grafoGoldens,
    existentes: existentesG,
    fuentes: fuentes,
  );

  group('selección parcial', () {
    test('un cambio en una feature corre solo sus pruebas más el humo', () {
      final r = sel(['lib/features/a/a_bloc.dart']);
      expect(r.todo, isFalse);
      expect(r.pruebas, containsAll(['test/features/a/a_test.dart']));
      expect(r.pruebas, isNot(contains('test/features/b/b_test.dart')));
      expect(r.pruebas, isNot(contains('test/nucleo/otro/otro_test.dart')));
      expect(r.pruebas, containsAll(pruebasHumo));
    });

    test('un cambio en núcleo corre las pruebas de todos los dependientes', () {
      final r = sel(['lib/nucleo/util.dart']);
      expect(
        r.pruebas,
        containsAll([
          'test/features/a/a_test.dart',
          'test/features/b/b_test.dart',
        ]),
      );
      expect(r.pruebas, isNot(contains('test/nucleo/otro/otro_test.dart')));
    });

    test('un cambio en un archivo de prueba corre esa prueba', () {
      final r = sel(['test/nucleo/otro/otro_test.dart']);
      expect(r.todo, isFalse);
      expect(r.pruebas, contains('test/nucleo/otro/otro_test.dart'));
      expect(r.pruebas, isNot(contains('test/features/a/a_test.dart')));
    });

    test('una prueba borrada no se ejecuta', () {
      final r = sel(['test/features/zeta/borrada_test.dart']);
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        isNot(contains('test/features/zeta/borrada_test.dart')),
      );
    });

    test('un lib borrado sigue arrastrando a sus dependientes', () {
      final r = seleccionar(
        cambiados: ['lib/nucleo/util.dart'],
        grafo: grafo,
        existentes: existentes.difference({'lib/nucleo/util.dart'}),
        fuentes: const {},
      );
      expect(r.pruebas, contains('test/features/a/a_test.dart'));
    });

    test('solo documentación: queda únicamente el humo', () {
      final r = sel(['docs/gestion/ci-por-impacto.md', 'README.md']);
      expect(r.todo, isFalse);
      expect(r.pruebas, unorderedEquals([...pruebasHumo]..sort()));
    });

    test('un cambio en android/ suma las pruebas de test/android', () {
      final r = seleccionar(
        cambiados: ['android/app/src/main/AndroidManifest.xml'],
        grafo: grafo,
        existentes: {
          ...existentes,
          'test/android/manifest_seguridad_test.dart',
        },
        fuentes: const {},
      );
      expect(r.todo, isFalse);
      expect(r.pruebas, contains('test/android/manifest_seguridad_test.dart'));
    });

    test('la lista es estable: ordenada y sin repetidos', () {
      final r = sel(['lib/nucleo/util.dart', 'lib/features/a/a_bloc.dart']);
      expect(r.pruebas, orderedEquals([...r.pruebas]..sort()));
      expect(r.pruebas.toSet().length, r.pruebas.length);
    });

    test(
      'un cambio en el archivo `part` arrastra al host y a sus dependientes',
      () {
        final g = <String, Set<String>>{
          ...grafo,
          'test/nucleo/otro/mapa_uso_test.dart': {'lib/nucleo/mapa.dart'},
        };
        final r = seleccionar(
          cambiados: ['lib/nucleo/mapa_google.dart'],
          grafo: g,
          existentes: {...existentes, 'test/nucleo/otro/mapa_uso_test.dart'},
          fuentes: const {},
        );
        expect(r.todo, isFalse);
        expect(r.pruebas, contains('test/nucleo/otro/mapa_uso_test.dart'));
      },
    );
  });

  group('goldens, imágenes y l10n', () {
    test('un golden con carpeta referenciada corre solo esa prueba', () {
      final r = sel(['test/ui/pantalla_a/goldens/inicio_claro_360.png']);
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        unorderedEquals([
          ...pruebasHumo,
          'test/ui/pantalla_a/goldens_test.dart',
        ]),
      );
    });

    test('un golden referenciado desde un helper corre las pruebas que lo '
        'importan', () {
      final r = sel(['test/ui/pantalla_b/goldens/b_x_y.png']);
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        containsAll([
          'test/ui/pantalla_b/b_uno_test.dart',
          'test/ui/pantalla_b/b_dos_test.dart',
        ]),
      );
      expect(
        r.pruebas,
        isNot(contains('test/ui/pantalla_a/goldens_test.dart')),
      );
    });

    test('la ruta relativa con .. se resuelve contra la prueba', () {
      final r = sel(['test/nucleo/ui/goldens/tarjeta_claro.png']);
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        contains('test/nucleo/ui/componentes/tarjeta_test.dart'),
      );
      expect(r.pruebas, isNot(contains('test/ui/pantalla_b/b_uno_test.dart')));
    });

    test('un golden nombrado literalmente en una prueba la selecciona', () {
      final r = sel(['test/ui/pantalla_d/goldens/fijo_oscuro.png']);
      expect(r.pruebas, contains('test/ui/pantalla_d/nombre_test.dart'));
    });

    test('un golden sin pruebas que lo referencien se ignora con nota', () {
      final r = sel(['test/ui/huerfano/goldens/nada.png']);
      expect(r.todo, isFalse);
      expect(r.pruebas, orderedEquals([...pruebasHumo]..sort()));
      expect(r.notas.single, contains('ninguna prueba'));
    });

    test('un png de test fuera de goldens/ sigue cayendo a todo', () {
      expect(sel(['test/ui/pantalla_a/captura.png']).todo, isTrue);
    });

    test('golden y su prueba juntos corren solo esa prueba', () {
      final r = sel([
        'test/ui/pantalla_a/goldens_test.dart',
        'test/ui/pantalla_a/goldens/inicio_claro_360.png',
      ]);
      expect(r.todo, isFalse);
      expect(r.pruebas.length, pruebasHumo.length + 1);
    });

    test('las capturas e imágenes de docs/ no corren nada', () {
      final r = sel([
        'docs/diseno/capturas/acceso/x.png',
        'docs/diseno/prototipo/p.jpg',
      ]);
      expect(r.todo, isFalse);
      expect(r.pruebas, orderedEquals([...pruebasHumo]..sort()));
    });

    test('una foto de assets corre las pruebas del código que la usa', () {
      final r = sel(['assets/imagenes/foto_campo.jpg']);
      expect(r.todo, isFalse);
      expect(r.pruebas, contains('test/features/a/a_test.dart'));
      expect(r.pruebas, isNot(contains('test/features/b/b_test.dart')));
    });

    test('una foto de assets sin uso en .dart se ignora con nota', () {
      final r = sel(['assets/imagenes/suelta.jpg']);
      expect(r.todo, isFalse);
      expect(r.notas.single, contains('ningún .dart'));
    });

    test('el splash nativo no corre pruebas', () {
      final r = sel(['assets/splash/splash-cliente.png']);
      expect(r.todo, isFalse);
    });

    test('un asset que no es imagen (p. ej. una fuente nueva) corre todo', () {
      expect(sel(['assets/imagenes/datos.json']).todo, isTrue);
    });

    test('un .arb con su código generado no corre todo', () {
      final r = sel([
        'lib/l10n/app_es.arb',
        'lib/l10n/app_localizations.dart',
        'lib/l10n/app_localizations_es.dart',
      ]);
      expect(r.todo, isFalse);
      expect(r.notas.single, contains('app_es.arb'));
    });

    test('un .arb corre las pruebas de textos, que lo leen del disco', () {
      const otra = 'test/nucleo/l10n/sin_textos_en_duro_test.dart';
      final r = seleccionar(
        cambiados: [
          'lib/l10n/app_es.arb',
          'lib/l10n/app_localizations.dart',
          'lib/l10n/app_localizations_es.dart',
        ],
        grafo: grafoGoldens,
        existentes: {...existentesG, otra},
        fuentes: fuentes,
      );
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        containsAll([otra, 'test/nucleo/l10n/redaccion_neutra_test.dart']),
      );
    });

    test('un .arb sin regenerar el código corre todo', () {
      final r = sel(['lib/l10n/app_es.arb']);
      expect(r.todo, isTrue);
      expect(r.motivo, contains('sin regenerar'));
    });
  });

  group('corre todo', () {
    const casos = {
      'pubspec.lock': 'lockfile',
      'pubspec.yaml': 'dependencias',
      'analysis_options.yaml': 'lints',
      'config/algo.json': 'config/',
      '.github/workflows/ci.yml': 'CI',
      'bin/verify': 'scripts',
      'tool/tests_afectados.dart': 'selector',
      'test/fixtures/api_cliente/legal-vigentes.json': 'fixtures',
      'test/helpers/ayuda.dart': 'prueba compartida',
      'assets/fonts/Manrope.ttf': 'assets',
    };
    casos.forEach((ruta, porque) {
      test('$ruta ($porque)', () {
        final r = sel([ruta]);
        expect(r.todo, isTrue);
        expect(r.motivo, contains(ruta));
      });
    });

    test('un archivo no clasificado falla hacia la suite completa', () {
      expect(sel(['algo/raro.xyz']).todo, isTrue);
    });

    test('mezclar un cambio inocuo con uno crítico corre todo', () {
      expect(sel(['docs/vision.md', 'pubspec.lock']).todo, isTrue);
    });

    test('si falta una prueba de humo corre todo', () {
      final r = seleccionar(
        cambiados: ['docs/vision.md'],
        grafo: grafo,
        existentes: {...grafo.keys},
        fuentes: const {},
      );
      expect(r.todo, isTrue);
      expect(r.motivo, contains('humo'));
    });
  });

  group('raíces de app', () {
    // app_cliente monta dos pantallas; una prueba de shell monta la app y
    // otra prueba cubre cada pantalla. El mapa es un widget de la pantalla A.
    final g = <String, Set<String>>{
      'lib/nucleo/ui/mapa.dart': <String>{},
      'lib/nucleo/ui/perfil.dart': <String>{},
      'lib/cliente/a/pantalla_a.dart': {'lib/nucleo/ui/mapa.dart'},
      'lib/cliente/b/pantalla_b.dart': {'lib/nucleo/ui/perfil.dart'},
      'lib/cliente/app/app_cliente.dart': {
        'lib/cliente/a/pantalla_a.dart',
        'lib/cliente/b/pantalla_b.dart',
        'lib/nucleo/ui/perfil.dart',
      },
      'test/cliente/a/pantalla_a_test.dart': {'lib/cliente/a/pantalla_a.dart'},
      'test/cliente/b/pantalla_b_test.dart': {'lib/cliente/b/pantalla_b.dart'},
      'test/cliente/shell_test.dart': {'lib/cliente/app/app_cliente.dart'},
    };
    final ex = <String>{...g.keys, ...pruebasHumo};
    Seleccion de(String ruta) => seleccionar(
      cambiados: [ruta],
      grafo: g,
      existentes: ex,
      fuentes: const {},
    );

    test(
      'un widget a dos saltos de la raíz no arrastra las pruebas de app',
      () {
        final r = de('lib/nucleo/ui/mapa.dart');
        expect(r.pruebas, contains('test/cliente/a/pantalla_a_test.dart'));
        expect(r.pruebas, isNot(contains('test/cliente/shell_test.dart')));
        expect(
          r.pruebas,
          isNot(contains('test/cliente/b/pantalla_b_test.dart')),
        );
      },
    );

    test('lo que la raíz importa directamente sí corre las pruebas de app', () {
      final r = de('lib/cliente/a/pantalla_a.dart');
      expect(r.pruebas, contains('test/cliente/shell_test.dart'));
      expect(r.pruebas, contains('test/cliente/a/pantalla_a_test.dart'));
    });

    test('un salto directo a la raíz gana aunque haya otro camino largo', () {
      final r = de('lib/nucleo/ui/perfil.dart');
      expect(r.pruebas, contains('test/cliente/shell_test.dart'));
      expect(r.pruebas, contains('test/cliente/b/pantalla_b_test.dart'));
    });

    test('un cambio en la propia raíz corre las pruebas de app', () {
      final r = de('lib/cliente/app/app_cliente.dart');
      expect(r.pruebas, contains('test/cliente/shell_test.dart'));
      expect(r.pruebas, isNot(contains('test/cliente/a/pantalla_a_test.dart')));
    });
  });

  group('grafo de imports', () {
    test('resuelve package:, relativos y part en ambos sentidos', () {
      const fuente = '''
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:agroya/nucleo/util.dart';
import '../otro/relativo.dart' show Algo;
export 'sub/exportado.dart';
part 'host.g.dart';
''';
      final a = aristas('lib/features/x/host.dart', fuente);
      expect(a['lib/features/x/host.dart'], {
        'lib/nucleo/util.dart',
        'lib/features/otro/relativo.dart',
        'lib/features/x/sub/exportado.dart',
        'lib/features/x/host.g.dart',
      });
      expect(a['lib/features/x/host.g.dart'], {'lib/features/x/host.dart'});
    });

    test('toma todos los URIs de un import condicional', () {
      const fuente = '''
import 'stub.dart'
    if (dart.library.io) 'io.dart'
    if (dart.library.html) 'web.dart';
''';
      final a = aristas('lib/nucleo/x.dart', fuente);
      expect(a['lib/nucleo/x.dart'], {
        'lib/nucleo/stub.dart',
        'lib/nucleo/io.dart',
        'lib/nucleo/web.dart',
      });
    });

    test('part of apunta al host', () {
      final a = aristas('lib/a/parte.dart', "part of 'host.dart';");
      expect(a['lib/a/parte.dart'], {'lib/a/host.dart'});
    });
  });

  group('repo real', () {
    final raiz = Directory.current;
    final real = construirGrafo(raiz);
    final enDisco = real.keys
        .where((r) => File('${raiz.path}/$r').existsSync())
        .toSet();

    final fuentesReales = {
      for (final r in enDisco) r: File('${raiz.path}/$r').readAsStringSync(),
    };

    Seleccion enReal(String ruta) => seleccionar(
      cambiados: [ruta],
      grafo: real,
      existentes: enDisco,
      fuentes: fuentesReales,
    );

    test('el mapa no corre pruebas de app completa ni de cuenta', () {
      final r = enReal('lib/nucleo/marketplace/ui/mapa_con_hoja_campo.dart');
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        containsAll([
          'test/nucleo/ui/mapa_con_hoja_campo_test.dart',
          'test/cliente/propiedades/propiedades_pantalla_test.dart',
        ]),
      );
      expect(
        r.pruebas,
        isNot(contains('test/cliente/shell_cliente_test.dart')),
      );
      expect(
        r.pruebas,
        isNot(contains('test/operador/shell_operador_test.dart')),
      );
      expect(
        r.pruebas,
        isNot(contains('test/cliente/acceso/flujo_acceso_test.dart')),
      );
      expect(r.pruebas.any((p) => p.contains('perfil')), isFalse);
      // El tope descuenta el humo (era 15 con un humo de 2 pruebas): lo que
      // se acota es lo que arrastra el mapa, no las que corren siempre.
      // 14: suma areas_seguras_mapa_test.dart, prueba legítima del mapa de
      // solicitudes del operador (las demás áreas seguras viven aparte).
      // 15: suma mapa_en_espera_test.dart, prueba del mapa en espera del
      // operador; sigue sin entrar ninguna prueba de app completa ni de cuenta.
      expect(r.pruebas.length, lessThan(15 + pruebasHumo.length));
    });

    test('el perfil no corre las pruebas del mapa', () {
      final r = enReal(
        'lib/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart',
      );
      expect(r.todo, isFalse);
      expect(r.pruebas, contains('test/nucleo/ui/perfil_ux_test.dart'));
      expect(r.pruebas.any((p) => p.contains('mapa')), isFalse);
      expect(
        r.pruebas,
        isNot(contains('test/cliente/shell_cliente_test.dart')),
      );
      // El tope descuenta el humo (era 15 con un humo de 2 pruebas): lo que
      // se acota es lo que arrastra el perfil, no las que corren siempre.
      expect(r.pruebas.length, lessThan(13 + pruebasHumo.length));
    });

    test('todas las pruebas de humo existen', () {
      for (final p in pruebasHumo) {
        expect(File('${raiz.path}/$p').existsSync(), isTrue, reason: p);
      }
    });

    test('un cambio en el repositorio de contratos selecciona sus pruebas', () {
      final r = seleccionar(
        cambiados: ['lib/operador/contratos/data/contratos_red.dart'],
        grafo: real,
        existentes: enDisco,
        fuentes: fuentesReales,
      );
      expect(r.todo, isFalse);
      expect(
        r.pruebas,
        contains('test/operador/contratos/contratos_red_test.dart'),
      );
      expect(r.pruebas, containsAll(pruebasHumo));
    });

    test('todas las pruebas de test/arquitectura/ están en el humo', () {
      final deArquitectura = Directory('${raiz.path}/test/arquitectura')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.substring(raiz.path.length + 1))
          .where((p) => p.endsWith('_test.dart'));
      expect(pruebasHumo, containsAll(deArquitectura));
    });

    test('la redacción de los textos está en el humo', () {
      expect(
        pruebasHumo,
        contains('test/nucleo/l10n/redaccion_neutra_test.dart'),
      );
    });
  });
}
