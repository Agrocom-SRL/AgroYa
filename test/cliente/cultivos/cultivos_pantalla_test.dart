import 'dart:async';

import 'package:agrocom_field/cliente/cultivos/presentation/cultivo_detalle_pantalla.dart';
import 'package:agrocom_field/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

CultivosControlado _repo() => CultivosControlado([
  propiedadDe('1', 'Soya', '120', nombre: 'La Cañada'),
  propiedadDe('2', 'Maíz', '85.5', nombre: 'El Palmar'),
  propiedadDe('3', 'Soya', '30', nombre: 'Rincón Norte'),
  propiedadDe('4', '', '10', nombre: 'Sin sembrar'),
]);

Future<void> _abrir(
  WidgetTester tester,
  CultivosControlado repo, {
  Size tamano = const Size(360, 640),
  double escala = 1,
}) async {
  prepararPantallaCultivos(tester, tamano: tamano, escala: escala);
  await tester.pumpWidget(envolverCultivos(repo, const CultivosPantalla()));
  await asentarCultivos(tester);
}

Future<void> _elegirPropiedad(WidgetTester tester, String id) async {
  final fila = find.byKey(ValueKey('cultivo-propiedad-$id'));
  await tester.ensureVisible(fila);
  await tester.pump();
  await tester.tap(fila);
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lista', () {
    testWidgets('usa la plantilla del perfil y nombra las propiedades de '
        'cada cultivo con sus hectáreas', (tester) async {
      await _abrir(tester, _repo());
      expect(find.byType(PaginaPerfilCampo), findsOneWidget);
      expect(find.byType(FondoPastoCampo), findsOneWidget);
      expect(find.text('Mis cultivos'), findsOneWidget);
      expect(find.byType(MiniaturaCultivoCampo), findsNWidgets(2));
      expect(find.text('Soya'), findsOneWidget);
      expect(find.text('La Cañada, Rincón Norte'), findsOneWidget);
      expect(find.text('El Palmar'), findsOneWidget);
      expect(find.text('150 ha', findRichText: true), findsOneWidget);
      // La propiedad sin cultivo no aparece.
      expect(find.text('Sin sembrar'), findsNothing);
    });

    testWidgets('el agregar es un ícono ámbar en la cabecera, sin FAB ni '
        'botón abajo', (tester) async {
      await _abrir(tester, _repo());
      final boton = find.byKey(const ValueKey('cultivos-agregar'));
      expect(boton, findsOneWidget);
      expect(
        find.descendant(of: find.byType(CabeceraVerdeCampo), matching: boton),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
      final contexto = tester.element(boton);
      final relleno = tester.widget<Material>(
        find.descendant(of: boton, matching: find.byType(Material)).first,
      );
      expect(relleno.color, contexto.paleta.ambar);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(tester.getSize(boton), const Size(48, 48));
    });

    testWidgets('sin cultivos orienta con el estado vacío', (tester) async {
      await _abrir(tester, CultivosControlado([propiedadDe('1', '', '10')]));
      expect(find.text('Aún no tienes cultivos'), findsOneWidget);
      expect(find.byType(MiniaturaCultivoCampo), findsNothing);
      expect(find.byKey(const ValueKey('cultivos-agregar')), findsOneWidget);
    });

    testWidgets('carga con esqueleto y el agregar espera a los datos', (
      tester,
    ) async {
      final repo = _repo()..cargaPendiente = Completer<void>();
      await _abrir(tester, repo);
      expect(find.byType(EsqueletoGrupoFilasCampo), findsOneWidget);
      final boton = tester.widget<BotonIconoAmbarCampo>(
        find.byKey(const ValueKey('cultivos-agregar')),
      );
      expect(boton.onPressed, isNull);
      repo.cargaPendiente!.complete();
      await asentarCultivos(tester);
      expect(find.byType(EsqueletoGrupoFilasCampo), findsNothing);
      expect(find.text('Soya'), findsOneWidget);
    });

    testWidgets('el error ofrece reintentar y se recupera', (tester) async {
      final repo = _repo()..falloCarga = StateError('x');
      await _abrir(tester, repo);
      expect(find.text('No pudimos cargar tus cultivos'), findsOneWidget);
      repo.falloCarga = null;
      await tester.tap(find.text('Reintentar ahora'));
      await asentarCultivos(tester);
      expect(find.text('Soya'), findsOneWidget);
    });
  });

  group('detalle', () {
    testWidgets('tocar un cultivo muestra sus propiedades', (tester) async {
      await _abrir(tester, _repo());
      await tester.tap(find.text('Soya'));
      await asentarCultivos(tester);
      expect(find.byType(CultivoDetallePantalla), findsOneWidget);
      expect(find.text('Propiedades con este cultivo'), findsOneWidget);
      expect(find.text('La Cañada'), findsOneWidget);
      expect(find.text('Rincón Norte'), findsOneWidget);
      expect(find.text('El Palmar'), findsNothing);
      expect(find.byKey(const ValueKey('cultivo-detalle-agregar')), findsOne);
    });

    testWidgets('quitar la última propiedad cierra el detalle', (tester) async {
      final repo = _repo();
      await _abrir(tester, repo);
      await tester.tap(find.text('Maíz'));
      await asentarCultivos(tester);
      await tester.tap(find.text('El Palmar'));
      await asentarCultivos(tester);
      await tester.tap(find.byKey(const ValueKey('cultivo-quitar')));
      await asentarCultivos(tester);
      await tester.tap(find.byKey(const ValueKey('cultivo-quitar-confirmar')));
      await asentarCultivos(tester);
      expect(repo.asignados.single, ('2', null));
      expect(find.byType(CultivoDetallePantalla), findsNothing);
      expect(find.text('Maíz'), findsNothing);
      expect(find.byType(CultivosPantalla), findsOneWidget);
    });
  });

  group('agregar', () {
    testWidgets('elige la propiedad y acepta un cultivo propio que no está '
        'en el catálogo', (tester) async {
      final repo = _repo();
      await _abrir(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivos-agregar')));
      await asentarCultivos(tester);
      expect(find.text('Agregar cultivo'), findsWidgets);
      // Las propiedades con cultivo avisan que se reemplaza.
      expect(find.textContaining('se reemplazará'), findsNWidgets(3));
      final guardar = find.byKey(const ValueKey('cultivo-guardar'));
      expect(
        tester.widget<BotonPrimarioCampo>(guardar).onPressed,
        isNull,
        reason: 'sin propiedad ni cultivo no se guarda',
      );

      await _elegirPropiedad(tester, '4');
      await tester.pump();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cultivo-campo')),
          matching: find.byType(TextFormField),
        ),
        'Quinua real',
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cultivo-sugerencias')),
        findsNothing,
        reason: 'ninguna sugerencia coincide y el texto propio vale',
      );
      expect(tester.widget<BotonPrimarioCampo>(guardar).onPressed, isNotNull);
      await tester.tap(guardar);
      await asentarCultivos(tester);

      expect(repo.asignados.single, ('4', 'Quinua real'));
      expect(find.byType(CultivosPantalla), findsOneWidget);
      expect(find.text('Quinua real'), findsOneWidget);
      expect(find.text('Sin sembrar'), findsOneWidget);
    });

    testWidgets('sugiere los del catálogo mientras escribe y al tocar uno '
        'lo completa', (tester) async {
      final repo = _repo()..catalogo = ['Soya', 'Sorgo', 'Trigo'];
      await _abrir(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivos-agregar')));
      await asentarCultivos(tester);
      await _elegirPropiedad(tester, '4');
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cultivo-campo')),
          matching: find.byType(TextFormField),
        ),
        'so',
      );
      await tester.pump();
      final sugerencias = find.byKey(const ValueKey('cultivo-sugerencias'));
      await tester.ensureVisible(sugerencias);
      expect(
        find.descendant(of: sugerencias, matching: find.text('Sorgo')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sugerencias, matching: find.text('Trigo')),
        findsNothing,
      );
      await tester.tap(
        find.descendant(of: sugerencias, matching: find.text('Sorgo')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await asentarCultivos(tester);
      expect(repo.asignados.single, ('4', 'Sorgo'));
    });

    testWidgets('sin catálogo sigue siendo solo texto libre', (tester) async {
      final repo = _repo()..catalogo = const [];
      await _abrir(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivos-agregar')));
      await asentarCultivos(tester);
      expect(find.byKey(const ValueKey('cultivo-sugerencias')), findsNothing);
      await _elegirPropiedad(tester, '4');
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cultivo-campo')),
          matching: find.byType(TextFormField),
        ),
        'Chía',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await asentarCultivos(tester);
      expect(repo.asignados.single, ('4', 'Chía'));
    });

    testWidgets('mientras guarda el botón muestra «Guardando…»', (
      tester,
    ) async {
      final repo = _repo()..asignarPendiente = Completer<void>();
      await _abrir(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivos-agregar')));
      await asentarCultivos(tester);
      await _elegirPropiedad(tester, '4');
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cultivo-campo')),
          matching: find.byType(TextFormField),
        ),
        'Chía',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await tester.pump();
      expect(find.text('Guardando…'), findsOneWidget);
      repo.asignarPendiente!.complete();
      await asentarCultivos(tester);
      expect(find.text('Guardando…'), findsNothing);
    });

    testWidgets('un fallo del servidor se muestra y deja reintentar', (
      tester,
    ) async {
      final repo = _repo()..falloAsignar = const SinConexion();
      await _abrir(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivos-agregar')));
      await asentarCultivos(tester);
      await _elegirPropiedad(tester, '4');
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cultivo-campo')),
          matching: find.byType(TextFormField),
        ),
        'Chía',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await asentarCultivos(tester);
      expect(find.byKey(const ValueKey('cultivo-fallo')), findsOneWidget);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      repo.falloAsignar = null;
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await asentarCultivos(tester);
      expect(repo.asignados, hasLength(2));
      expect(find.byType(CultivosPantalla), findsOneWidget);
    });
  });

  group('cambiar y quitar', () {
    Future<void> irAEditar(WidgetTester tester, CultivosControlado repo) async {
      await _abrir(tester, repo);
      await tester.tap(find.text('Maíz'));
      await asentarCultivos(tester);
      await tester.tap(find.text('El Palmar'));
      await asentarCultivos(tester);
    }

    testWidgets('cambia el cultivo de la propiedad', (tester) async {
      final repo = _repo();
      await irAEditar(tester, repo);
      expect(find.text('Cambiar cultivo'), findsWidgets);
      final campo = find.descendant(
        of: find.byKey(const ValueKey('cultivo-campo')),
        matching: find.byType(TextFormField),
      );
      expect(tester.widget<TextFormField>(campo).controller!.text, 'Maíz');
      await tester.enterText(campo, 'Girasol');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cultivo-guardar')));
      await asentarCultivos(tester);
      expect(repo.asignados.single, ('2', 'Girasol'));
      // El grupo «Maíz» desapareció y el detalle se cerró solo.
      expect(find.byType(CultivosPantalla), findsOneWidget);
      expect(find.text('Girasol'), findsOneWidget);
      expect(find.text('Maíz'), findsNothing);
    });

    testWidgets('quitar pide confirmación y cancelar no cambia nada', (
      tester,
    ) async {
      final repo = _repo();
      await irAEditar(tester, repo);
      await tester.tap(find.byKey(const ValueKey('cultivo-quitar')));
      await asentarCultivos(tester);
      expect(find.text('¿Quitar el cultivo?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await asentarCultivos(tester);
      expect(repo.asignados, isEmpty);
      expect(find.text('Cambiar cultivo'), findsWidgets);
    });

    testWidgets('el botón guardar espera a que el cultivo cambie', (
      tester,
    ) async {
      await irAEditar(tester, _repo());
      expect(
        tester
            .widget<BotonPrimarioCampo>(
              find.byKey(const ValueKey('cultivo-guardar')),
            )
            .onPressed,
        isNull,
      );
    });
  });

  group('sin desbordes', () {
    for (final escala in [1.0, 2.0]) {
      testWidgets('lista, detalle y formularios a 360x640 al '
          '${(escala * 100).round()} %', (tester) async {
        final repo = CultivosControlado(
          [
            propiedadDe(
              '1',
              'Soya',
              '120',
              nombre: 'Hacienda La Cañada del Norte, lote grande',
            ),
            propiedadDe('2', 'Maíz amarillo duro de invierno', '85.5'),
            propiedadDe('3', '', '30', nombre: 'Rincón Norte'),
          ],
          catalogo: ['Soya', 'Sorgo', 'Sésamo', 'Caña de azúcar'],
        );
        await _abrir(tester, repo, escala: escala);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Soya'));
        await asentarCultivos(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('cultivo-detalle-agregar')));
        await asentarCultivos(tester);
        expect(tester.takeException(), isNull);
        await _elegirPropiedad(tester, '3');
        await tester.ensureVisible(find.byKey(const ValueKey('cultivo-campo')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('cabecera-volver')));
        await asentarCultivos(tester);
        await tester.tap(
          find.textContaining('Hacienda La Cañada', findRichText: true).first,
        );
        await asentarCultivos(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
