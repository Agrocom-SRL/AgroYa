import 'dart:async';

import 'package:agrocom_field/cliente/propiedades/domain/propiedad.dart';
import 'package:agrocom_field/cliente/propiedades/presentation/propiedades_pantalla.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

Future<PropiedadesControladas> _abrir(
  WidgetTester tester, {
  PropiedadesControladas? repo,
}) async {
  prepararPantallaPropiedades(tester);
  final r = repo ?? PropiedadesControladas();
  await tester.pumpWidget(
    envolverPropiedades(repositorio: r, child: const PropiedadesPantalla()),
  );
  await asentarPropiedades(tester);
  return r;
}

void main() {
  testWidgets('lista: cabecera con el resumen, vista previa y tarjetas', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.text('Mis propiedades'), findsOneWidget);
    expect(find.text('5 · 528 ha'), findsOneWidget);
    expect(find.byKey(const ValueKey('propiedades-vista-previa')), findsOne);
    expect(find.text('mapa · 5 ubicaciones'), findsOneWidget);
    expect(find.text('Girasol El Palmar'), findsOneWidget);
    expect(find.text('64 ha · Girasol'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Con obstáculos'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('210 ha · Trigo'), findsOneWidget);
    expect(find.text('Terreno limpio'), findsWidgets);
    expect(find.byKey(const Key('propiedades-agregar')), findsOneWidget);
  });

  testWidgets('el segmentado pasa al mapa y vuelve a la lista', (tester) async {
    await _abrir(tester);
    await tester.tap(find.text('Mapa'));
    await asentarPropiedades(tester);
    expect(find.byKey(const ValueKey('propiedades-mapa')), findsOneWidget);
    expect(find.text('Toca un pin para ver la propiedad.'), findsOneWidget);
    expect(find.byKey(const ValueKey('pin-lote-trigo')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pin-lote-trigo')));
    await asentarPropiedades(tester);
    expect(find.text('Trigo Okinawa'), findsOneWidget);
    expect(find.text('210 ha · Trigo'), findsOneWidget);

    await tester.tap(find.text('Lista'));
    await asentarPropiedades(tester);
    expect(find.byKey(const ValueKey('propiedades-vista-previa')), findsOne);
  });

  testWidgets('tocar una tarjeta la muestra en el mapa', (tester) async {
    await _abrir(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-lote-maiz-sur')));
    await asentarPropiedades(tester);
    expect(find.byKey(const ValueKey('propiedades-mapa')), findsOneWidget);
    expect(find.byKey(const ValueKey('elegida-lote-maiz-sur')), findsOne);
  });

  testWidgets('cargando: esqueleto con su texto y la acción a la vista', (
    tester,
  ) async {
    final repo = PropiedadesControladas()
      ..pendiente = Completer<List<Propiedad>>();
    await _abrir(tester, repo: repo);
    expect(find.text('Cargando tus propiedades…'), findsOneWidget);
    expect(find.byType(EsqueletoCampo), findsWidgets);
    expect(find.byKey(const Key('propiedades-agregar')), findsOneWidget);
    repo.pendiente!.complete(const []);
    await asentarPropiedades(tester);
  });

  testWidgets('vacío: orienta y deja la acción principal', (tester) async {
    await _abrir(tester, repo: PropiedadesControladas()..fijas = const []);
    expect(find.text('Todavía no tienes propiedades'), findsOneWidget);
    expect(find.byKey(const Key('propiedades-vista')), findsNothing);
    expect(find.byKey(const Key('propiedades-agregar')), findsOneWidget);
  });

  testWidgets('sin red: lo dice y reintenta', (tester) async {
    final repo = PropiedadesControladas()..falloCarga = const SinConexion();
    await _abrir(tester, repo: repo);
    expect(find.text('Sin conexión'), findsOneWidget);
    repo.falloCarga = null;
    await tester.tap(find.byKey(const Key('propiedades-reintentar')));
    await asentarPropiedades(tester);
    expect(find.text('Girasol El Palmar'), findsOneWidget);
  });

  testWidgets('error: dice qué no cargó', (tester) async {
    await _abrir(
      tester,
      repo: PropiedadesControladas()..falloCarga = Exception('500'),
    );
    expect(find.textContaining('tus propiedades'), findsWidgets);
    expect(find.text('Algo salió mal'), findsOneWidget);
    expect(find.byKey(const Key('propiedades-reintentar')), findsOneWidget);
  });

  testWidgets('agregar abre su página, guarda y la suma a la lista', (
    tester,
  ) async {
    final repo = await _abrir(tester);
    await tester.tap(find.byKey(const Key('propiedades-agregar')));
    await tester.pumpAndSettle();
    expect(find.byType(NuevaPropiedadPantalla), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsNothing);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('propiedad-nombre')),
        matching: find.byType(TextField),
      ),
      'Aroma',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('propiedad-hectareas')),
        matching: find.byType(TextField),
      ),
      '33',
    );
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maíz').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(NuevaPropiedadPantalla), findsNothing);
    expect(repo.guardadas.single.lote.nombre, 'Aroma');
    expect(find.text('Guardamos «Aroma» en tus propiedades.'), findsOneWidget);
    expect(find.text('6 · 561 ha'), findsOneWidget);
    expect(find.text('33 ha · Maíz'), findsOneWidget);
  });
}
