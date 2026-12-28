// La vista de una propiedad (cliente): sus datos, el mapa del punto, la
// galería de fotos con su visor, «Editar» (formulario con los datos cargados,
// guarda con `PUT`), «Publicar solicitud aquí» y los estados de carga, error
// y sin red. También que una tarjeta de Propiedades abra esta vista.

import 'dart:async';

import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedad_detalle_pantalla.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedades_pantalla.dart';
import 'package:agroya/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:agroya/nucleo/ubicacion/data/buscador_lugares_asset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _fotos = [
  FotoTerreno(
    id: 1,
    url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
    descripcion: 'Borde norte',
  ),
  FotoTerreno(id: 2, url: 'assets/imagenes/fondo_dron_sobre_agua.jpg'),
  FotoTerreno(id: 3, url: 'assets/imagenes/fondo_dron_pulverizando.jpg'),
];

class _FotosSinSenal extends FotosTerrenoDemo {
  bool sinSenal = true;

  @override
  Future<FotoTerreno> subir(
    int terrenoId,
    List<int> bytes, {
    String? descripcion,
  }) async {
    if (sinSenal) throw const SinConexion();
    return super.subir(terrenoId, bytes, descripcion: descripcion);
  }
}

Propiedad _propiedad({List<FotoTerreno> fotos = _fotos}) => Propiedad(
  lote: Lote(
    id: '7',
    nombre: 'El Palmar',
    ubicacion: 'Cuatro Cañadas',
    cultivo: 'Soya',
    hectareas: Decimal.parse('120'),
    poligono: const [GeoPunto(-17.2, -62.65)],
    fotos: fotos,
  ),
  accesos: 'Tranca azul, segundo camino a la derecha',
);

Future<void> _abrir(
  WidgetTester tester,
  PropiedadesControladas repo, {
  String id = '7',
  Propiedad? inicial,
  ValueChanged<Propiedad>? alPublicar,
  ValueChanged<Propiedad>? alActualizada,
  FotosTerrenoRepositorio? fotos,
}) async {
  prepararPantallaPropiedades(tester);
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: repo,
      conScaffold: false,
      fotos: fotos,
      child: PropiedadDetallePantalla(
        propiedadId: id,
        inicial: inicial,
        alPublicar: alPublicar,
        alActualizada: alActualizada,
      ),
    ),
  );
  await precargarFotos(tester);
  await asentarPropiedades(tester);
}

PropiedadesControladas _repo({Propiedad? propiedad}) =>
    PropiedadesControladas()..fijas = [propiedad ?? _propiedad()];

/// «Siguiente» en el mapa de «Editar propiedad»: pasa a los datos.
Future<void> _siguiente(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
  await tester.pumpAndSettle();
}

/// Baja la página hasta que [finder] esté en pantalla (el cuerpo es perezoso).
Future<void> _hastaVerla(WidgetTester tester, Finder finder) =>
    tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('propiedad-detalle-desplazable')),
        matching: find.byType(Scrollable),
      ),
    );

Finder _campo(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(BuscadorLugaresAsset.compartido.indice);

  group('datos', () {
    testWidgets('la cabecera lleva el nombre y las filas los datos', (
      tester,
    ) async {
      await _abrir(tester, _repo());
      expect(find.text('El Palmar'), findsOneWidget);
      for (final (clave, texto) in [
        ('hectareas', '120 ha'),
        ('accesos', 'Tranca azul, segundo camino a la derecha'),
        ('ubicacion', 'Cuatro Cañadas'),
      ]) {
        final fila = find.byKey(ValueKey('propiedad-dato-$clave'));
        expect(fila, findsOneWidget, reason: clave);
        expect(
          find.descendant(of: fila, matching: find.text(texto)),
          findsOneWidget,
          reason: clave,
        );
        expect(
          find.descendant(of: fila, matching: find.byType(Icon)),
          findsOneWidget,
          reason: 'ícono de $clave',
        );
      }
    });

    testWidgets('ni el cultivo ni los obstáculos salen, aunque una propiedad '
        'antigua los tenga', (tester) async {
      await _abrir(tester, _repo());
      expect(
        find.byKey(const ValueKey('propiedad-dato-cultivo')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('propiedad-dato-terreno')),
        findsNothing,
      );
    });

    testWidgets('el mapa del punto no se puede mover', (tester) async {
      await _abrir(tester, _repo());
      expect(find.byKey(const ValueKey('propiedad-detalle-mapa')), findsOne);
      final ignorando = tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: find.byKey(const ValueKey('propiedad-detalle-mapa')),
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((i) => i.ignoring);
      expect(ignorando, isTrue);
    });

    testWidgets('lo que no tiene no lleva fila', (tester) async {
      final sin = Propiedad(
        lote: Lote(
          id: '7',
          nombre: 'El Palmar',
          ubicacion: 'Cuatro Cañadas',
          cultivo: '',
          hectareas: Decimal.parse('10'),
          poligono: const [GeoPunto(-17.2, -62.65)],
        ),
      );
      await _abrir(tester, _repo(propiedad: sin));
      expect(
        find.byKey(const ValueKey('propiedad-dato-cultivo')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('propiedad-dato-accesos')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('propiedad-dato-terreno')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('propiedad-dato-hectareas')),
        findsOneWidget,
      );
    });

    testWidgets('cada fila se lee como una frase', (tester) async {
      final semantica = tester.ensureSemantics();
      await _abrir(tester, _repo());
      expect(find.bySemanticsLabel('Hectáreas: 120 ha'), findsOneWidget);
      semantica.dispose();
    });
  });

  group('fotos', () {
    final agregar = find.byKey(const Key('fotos-terreno-agregar'));

    Future<void> elegirDeGaleria(WidgetTester tester) async {
      await _hastaVerla(tester, agregar);
      await tester.ensureVisible(agregar);
      await tester.pumpAndSettle();
      await tester.tap(agregar);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fotos-terreno-galeria')));
      await tester.pumpAndSettle();
    }

    testWidgets('muestra las fotos con su contador y un toque abre el visor '
        'en esa foto', (tester) async {
      await _abrir(tester, _repo());
      await _hastaVerla(tester, agregar);
      expect(find.text('3/8'), findsOneWidget);
      final foto = find.bySemanticsLabel(RegExp('^Foto 2 de la propiedad'));
      await tester.ensureVisible(foto);
      await tester.pumpAndSettle();
      await tester.tap(foto);
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.text('2 de 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar las fotos'));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
    });

    testWidgets('sin fotos lo dice y deja agregar la primera, que llega a la '
        'lista', (tester) async {
      final fotos = FotosTerrenoDemo();
      Propiedad? avisada;
      await _abrir(
        tester,
        _repo(propiedad: _propiedad(fotos: const [])),
        fotos: fotos,
        alActualizada: (p) => avisada = p,
      );
      await _hastaVerla(tester, agregar);
      expect(find.byKey(const ValueKey('propiedad-sin-fotos')), findsOneWidget);
      expect(avisada, isNull);
      await elegirDeGaleria(tester);
      expect(fotos.de(7), hasLength(1));
      expect(find.text('1/8'), findsOneWidget);
      expect(find.text('Foto guardada.'), findsOneWidget);
      expect(find.byKey(const ValueKey('propiedad-sin-fotos')), findsNothing);
      expect(avisada?.lote.fotos, hasLength(1));
      expect(avisada?.accesos, isNotNull);
    });

    testWidgets('quitar pide confirmación y avisa a la lista', (tester) async {
      Propiedad? avisada;
      await _abrir(tester, _repo(), alActualizada: (p) => avisada = p);
      await _hastaVerla(tester, agregar);
      final quitar = find.byKey(const Key('fotos-terreno-quitar-1'));
      await tester.ensureVisible(quitar);
      await tester.pumpAndSettle();
      await tester.tap(quitar);
      await tester.pumpAndSettle();
      expect(find.text('¿Quitar esta foto?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('fotos-terreno-quitar-confirmar')));
      await tester.pumpAndSettle();
      expect(find.text('2/8'), findsOneWidget);
      expect(avisada?.lote.fotos.map((f) => f.id), [2, 3]);
    });

    testWidgets('sin señal lo dice, conserva la foto y deja reintentar', (
      tester,
    ) async {
      final fotos = _FotosSinSenal();
      Propiedad? avisada;
      await _abrir(
        tester,
        _repo(propiedad: _propiedad(fotos: const [])),
        fotos: fotos,
        alActualizada: (p) => avisada = p,
      );
      await elegirDeGaleria(tester);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      expect(avisada, isNull);
      fotos.sinSenal = false;
      final reintentar = find.byKey(const Key('fotos-terreno-reintentar-1'));
      await tester.ensureVisible(reintentar);
      await tester.pumpAndSettle();
      await tester.tap(reintentar);
      await tester.pumpAndSettle();
      expect(find.text('Foto guardada.'), findsOneWidget);
      expect(avisada?.lote.fotos, hasLength(1));
    });

    testWidgets('las que se subieron en una solicitud aparecen al refrescar', (
      tester,
    ) async {
      await _abrir(tester, _repo(), inicial: _propiedad(fotos: const []));
      await _hastaVerla(tester, agregar);
      expect(find.text('3/8'), findsOneWidget);
    });

    testWidgets('«Publicar solicitud aquí» entrega las fotos de ahora', (
      tester,
    ) async {
      Propiedad? entregada;
      await _abrir(
        tester,
        _repo(propiedad: _propiedad(fotos: const [])),
        alPublicar: (p) => entregada = p,
      );
      await elegirDeGaleria(tester);
      await tester.tap(find.byKey(const ValueKey('propiedad-publicar')));
      await tester.pumpAndSettle();
      expect(entregada?.lote.fotos, hasLength(1));
    });
  });

  group('estados', () {
    testWidgets('mientras carga muestra el esqueleto', (tester) async {
      final espera = Completer<Propiedad>();
      final repo = _repo()..propiedadPendiente = espera;
      prepararPantallaPropiedades(tester);
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          conScaffold: false,
          child: const PropiedadDetallePantalla(propiedadId: '7'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const ValueKey('propiedad-detalle-carga')),
        findsOneWidget,
      );
      espera.complete(_propiedad());
      await asentarPropiedades(tester);
      expect(
        find.byKey(const ValueKey('propiedad-detalle-carga')),
        findsNothing,
      );
      expect(find.text('El Palmar'), findsOneWidget);
    });

    testWidgets('si falla dice qué pasó y reintenta', (tester) async {
      final repo = _repo()..falloPropiedad = Exception('500');
      await _abrir(tester, repo);
      expect(find.text('Algo salió mal'), findsOneWidget);
      expect(find.textContaining('esta propiedad'), findsWidgets);
      repo.falloPropiedad = null;
      await tester.tap(find.text('Reintentar ahora'));
      await asentarPropiedades(tester);
      expect(find.text('El Palmar'), findsOneWidget);
    });

    testWidgets('sin red lo dice y deja reintentar', (tester) async {
      final repo = _repo()..falloPropiedad = const SinConexion();
      await _abrir(tester, repo);
      expect(find.text('Sin conexión'), findsWidgets);
      expect(find.text('Reintentar ahora'), findsOneWidget);
    });

    testWidgets('con la de la lista se ve ya y un fallo no la quita', (
      tester,
    ) async {
      final repo = _repo()..falloPropiedad = const SinConexion();
      await _abrir(tester, repo, inicial: _propiedad());
      expect(find.text('El Palmar'), findsOneWidget);
      expect(find.text('Sin conexión'), findsNothing);
      expect(
        find.byKey(const ValueKey('propiedad-dato-hectareas')),
        findsOneWidget,
      );
    });
  });

  group('acciones', () {
    testWidgets('«Publicar solicitud aquí» cierra la vista y entrega la '
        'propiedad', (tester) async {
      Propiedad? entregada;
      final repo = _repo();
      prepararPantallaPropiedades(tester);
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          conScaffold: false,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PropiedadDetallePantalla(
                      propiedadId: '7',
                      alPublicar: (p) => entregada = p,
                    ),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await asentarPropiedades(tester);
      await tester.tap(find.byKey(const ValueKey('propiedad-publicar')));
      await tester.pumpAndSettle();
      expect(entregada?.id, '7');
      expect(find.byType(PropiedadDetallePantalla), findsNothing);
    });

    testWidgets('sin quien publique no ofrece «Publicar solicitud aquí»', (
      tester,
    ) async {
      await _abrir(tester, _repo());
      expect(find.byKey(const ValueKey('propiedad-publicar')), findsNothing);
      expect(find.byKey(const ValueKey('propiedad-editar')), findsOneWidget);
    });

    testWidgets('«Editar» abre el formulario con los datos cargados', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final demo = (await repo.demo.propiedades()).items.firstWhere(
        (p) => p.id == 'lote-soya-norte',
      );
      await _abrir(tester, repo, id: demo.id, inicial: demo);
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      expect(find.byType(NuevaPropiedadPantalla), findsOneWidget);
      // Mismo flujo de dos pasos que al crear: abre en el mapa.
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('nueva-propiedad-mapa')), findsOne);
      expect(find.text('Siguiente'), findsOneWidget);
      await _siguiente(tester);
      expect(find.text('Editar propiedad'), findsOneWidget);
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      expect(
        tester.widget<TextField>(_campo('propiedad-nombre')).controller!.text,
        'Soya Norte',
      );
      expect(
        tester
            .widget<TextField>(_campo('propiedad-hectareas'))
            .controller!
            .text,
        '120',
      );
      expect(find.text('Guardar cambios'), findsOneWidget);
    });

    testWidgets('guardar los cambios actualiza la vista y avisa a la lista', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final demo = (await repo.demo.propiedades()).items.firstWhere(
        (p) => p.id == 'lote-soya-norte',
      );
      Propiedad? avisada;
      await _abrir(
        tester,
        repo,
        id: demo.id,
        inicial: demo,
        alActualizada: (p) => avisada = p,
      );
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      await _siguiente(tester);
      await tester.enterText(_campo('propiedad-nombre'), 'Soya Norte II');
      await tester.enterText(_campo('propiedad-hectareas'), '130,5');
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();

      expect(find.byType(NuevaPropiedadPantalla), findsNothing);
      final (id, datos) = repo.actualizadas.single;
      expect(id, 'lote-soya-norte');
      expect(datos.lote.nombre, 'Soya Norte II');
      expect(datos.lote.hectareas, Decimal.parse('130.5'));
      expect(repo.guardadas, isEmpty, reason: 'corrige, no crea otra');
      expect(avisada?.nombre, 'Soya Norte II');
      expect(find.text('Soya Norte II'), findsWidgets);
      expect(find.text('130,5 ha'), findsOneWidget);
      expect(
        find.text('Guardamos los cambios de «Soya Norte II».'),
        findsOneWidget,
      );
    });

    testWidgets(
      'mover el punto en el paso 1 y guardar envía la nueva ubicación',
      (tester) async {
        final repo = PropiedadesControladas();
        final demo = (await repo.demo.propiedades()).items.firstWhere(
          (p) => p.id == 'lote-soya-norte',
        );
        await _abrir(tester, repo, id: demo.id, inicial: demo);
        await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
        await tester.pumpAndSettle();
        // El punto actual llega precargado en el mapa.
        final mapa = tester.widget<MapaPuntoCentralCampo>(
          find.byKey(const ValueKey('nueva-propiedad-mapa')),
        );
        expect(mapa.inicial, demo.ubicacion);
        await _siguiente(tester);
        await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
        await tester.pumpAndSettle();
        final (_, datos) = repo.actualizadas.single;
        expect(datos.lote.poligono, [demo.ubicacion]);
        expect(datos.lote.nombre, 'Soya Norte');
      },
    );

    testWidgets('si no hay red al guardar, el formulario conserva lo escrito', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final demo = (await repo.demo.propiedades()).items.firstWhere(
        (p) => p.id == 'lote-soya-norte',
      );
      repo.falloActualizar = const SinConexion();
      await _abrir(tester, repo, id: demo.id, inicial: demo);
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      await _siguiente(tester);
      await tester.enterText(_campo('propiedad-nombre'), 'Otro nombre');
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(find.byType(NuevaPropiedadPantalla), findsOneWidget);
      expect(find.byKey(const ValueKey('nueva-propiedad-aviso')), findsOne);
      expect(
        tester.widget<TextField>(_campo('propiedad-nombre')).controller!.text,
        'Otro nombre',
      );
    });

    testWidgets('salir de la edición sin cambios no pregunta nada', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final demo = (await repo.demo.propiedades()).items.firstWhere(
        (p) => p.id == 'lote-soya-norte',
      );
      await _abrir(tester, repo, id: demo.id, inicial: demo);
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nueva-propiedad-volver')));
      await tester.pumpAndSettle();
      expect(find.byType(NuevaPropiedadPantalla), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('con cambios, salir pregunta antes de perderlos', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final demo = (await repo.demo.propiedades()).items.firstWhere(
        (p) => p.id == 'lote-soya-norte',
      );
      await _abrir(tester, repo, id: demo.id, inicial: demo);
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      await _siguiente(tester);
      await tester.enterText(_campo('propiedad-nombre'), 'Cambiado');
      await tester.tap(
        find.byKey(const ValueKey('nueva-propiedad-volver-datos')),
      );
      await tester.pumpAndSettle();
      // Volver del paso 2 regresa al mapa; salir de allí pregunta.
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nueva-propiedad-volver')));
      await tester.pumpAndSettle();
      expect(find.text('¿Salir sin guardar?'), findsOneWidget);
    });
  });

  group('accesibilidad', () {
    testWidgets('360x640 al 200 % no desborda y llega a las fotos', (
      tester,
    ) async {
      final repo = _repo();
      prepararPantallaPropiedades(
        tester,
        tamano: const Size(360, 640),
        escala: 2,
      );
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          conScaffold: false,
          child: const PropiedadDetallePantalla(propiedadId: '7'),
        ),
      );
      await precargarFotos(tester);
      await asentarPropiedades(tester);
      expect(tester.takeException(), isNull);
      await _hastaVerla(tester, find.byKey(const ValueKey('propiedad-fotos')));
      expect(tester.takeException(), isNull);
    });
  });

  group('desde Propiedades', () {
    testWidgets('tocar una tarjeta abre la vista de esa propiedad', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      prepararPantallaPropiedades(tester);
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          child: const PropiedadesPantalla(),
        ),
      );
      await asentarPropiedades(tester);
      final tarjeta = find.byKey(const ValueKey('propiedad-lote-maiz-sur'));
      await tester.ensureVisible(tarjeta);
      await tester.pump();
      await tester.tap(tarjeta);
      await tester.pumpAndSettle();
      expect(find.byType(PropiedadDetallePantalla), findsOneWidget);
      expect(find.text('La Curva'), findsWidgets);
      expect(find.text('85,5 ha'), findsOneWidget);
    });

    testWidgets('corregir allí pone al día la lista', (tester) async {
      final repo = PropiedadesControladas();
      prepararPantallaPropiedades(tester);
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          child: const PropiedadesPantalla(),
        ),
      );
      await asentarPropiedades(tester);
      final tarjeta = find.byKey(const ValueKey('propiedad-lote-maiz-sur'));
      await tester.ensureVisible(tarjeta);
      await tester.pump();
      await tester.tap(tarjeta);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('propiedad-editar')));
      await tester.pumpAndSettle();
      await _siguiente(tester);
      await tester.enterText(_campo('propiedad-nombre'), 'La Curva Nueva');
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      await asentarPropiedades(tester);
      expect(find.byType(PropiedadDetallePantalla), findsNothing);
      expect(find.text('La Curva Nueva'), findsOneWidget);
    });
  });
}
