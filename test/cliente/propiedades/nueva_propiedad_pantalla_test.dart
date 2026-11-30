import 'package:agrocom_field/cliente/propiedades/domain/propiedad.dart';
import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/ui/componentes/fila_seleccionable_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/miniatura_cultivo_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

Finder _texto(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
);

FilledButton _guardar(WidgetTester tester) => tester.widget<FilledButton>(
  find.descendant(
    of: find.byKey(const ValueKey('propiedad-guardar')),
    matching: find.byType(FilledButton),
  ),
);

/// Abre la página desde un botón para poder leer lo que devuelve.
Future<List<PropiedadNueva?>> _abrir(
  WidgetTester tester, {
  PropiedadesControladas? repo,
  bool guardando = false,
}) async {
  prepararPantallaPropiedades(tester, tamano: const Size(412, 915));
  final r = repo ?? PropiedadesControladas();
  final devueltas = <PropiedadNueva?>[];
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: r,
      child: Builder(
        builder: (context) => TextButton(
          onPressed: () async => devueltas.add(
            await Navigator.of(context).push<PropiedadNueva>(
              MaterialPageRoute(
                builder: (_) => NuevaPropiedadPantalla(
                  alGuardar: guardando ? r.guardar : null,
                ),
              ),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return devueltas;
}

Future<void> _completar(WidgetTester tester) async {
  await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
  await tester.enterText(_texto('propiedad-hectareas'), '420');
  await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Soya').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('título, mapa con pin central, coordenadas y campos', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.text('Agregar propiedad'), findsOneWidget);
    expect(find.byKey(const ValueKey('mapa-punto-central-pin')), findsOne);
    expect(find.text('-17.2000, -62.6500'), findsOneWidget);
    expect(
      find.text(
        'Mueve el mapa hasta dejar el punto sobre la entrada del campo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Usar mi ubicación'), findsNothing);
    expect(find.text('Obstáculos en el terreno'), findsOneWidget);
    expect(_guardar(tester).onPressed, isNull);
    expect(
      find.text('Completa el nombre, las hectáreas y el cultivo para guardar.'),
      findsOneWidget,
    );
  });

  testWidgets('mover el mapa cambia las coordenadas', (tester) async {
    await _abrir(tester);
    await tester.drag(
      find.byKey(const ValueKey('nueva-propiedad-mapa')),
      const Offset(-120, 80),
    );
    await tester.pumpAndSettle();
    expect(find.text('-17.2000, -62.6500'), findsNothing);
  });

  testWidgets('el mapa a pantalla completa ubica el punto y lo conserva', (
    tester,
  ) async {
    await _abrir(tester);
    await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
    await tester.tap(
      find.byKey(const ValueKey('nueva-propiedad-pantalla-completa')),
    );
    await tester.pumpAndSettle();
    final completo = find.byKey(
      const ValueKey('nueva-propiedad-mapa-completo'),
    );
    // La página sigue debajo (la ruta no es opaca): se busca dentro.
    Finder dentro(Finder f) => find.descendant(of: completo, matching: f);
    expect(find.text('Ubica la entrada del campo'), findsOneWidget);
    expect(find.text('Punto elegido'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('nueva-propiedad-coordenadas-completo')),
      findsOne,
    );
    // El formulario también está en la hoja, con lo ya escrito.
    expect(
      dentro(
        find.descendant(
          of: find.byKey(const ValueKey('propiedad-nombre')),
          matching: find.byType(EditableText),
        ),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<EditableText>(
            dentro(
              find.descendant(
                of: find.byKey(const ValueKey('propiedad-nombre')),
                matching: find.byType(EditableText),
              ),
            ),
          )
          .controller
          .text,
      'El Palmar',
    );
    // El pin queda en la parte del mapa que la hoja deja a la vista.
    final pin = tester.getRect(
      dentro(find.byKey(const ValueKey('mapa-punto-central-pin'))),
    );
    final hoja = tester.getRect(
      find.byKey(const ValueKey('mapa-con-hoja-lista')),
    );
    expect(pin.bottom, lessThan(hoja.top));

    await tester.drag(
      find.byKey(const ValueKey('nueva-propiedad-mapa-grande')),
      const Offset(-120, 60),
    );
    await tester.pumpAndSettle();
    final elegido = tester
        .widget<Text>(
          find.byKey(const ValueKey('nueva-propiedad-coordenadas-completo')),
        )
        .data!;
    expect(elegido, isNot('-17.2000, -62.6500'));

    await tester.tap(
      find.byKey(const ValueKey('nueva-propiedad-confirmar-ubicacion')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubica la entrada del campo'), findsNothing);
    expect(find.text(elegido), findsOneWidget);
    expect(find.byKey(const ValueKey('nueva-propiedad-mapa')), findsOne);
  });

  testWidgets('hectáreas que no son número muestran el error en línea', (
    tester,
  ) async {
    await _abrir(tester);
    await tester.enterText(_texto('propiedad-hectareas'), '0');
    await tester.pump();
    expect(
      find.text('Escribe un número mayor que 0, por ejemplo 120 o 85,5.'),
      findsOneWidget,
    );
  });

  testWidgets('sin guardar en el servidor, devuelve lo declarado', (
    tester,
  ) async {
    final devueltas = await _abrir(tester);
    await _completar(tester);
    await tester.tap(
      find.byKey(const ValueKey('opcion-TipoTerreno.muchosObstaculos')),
    );
    await tester.pump();
    await tester.enterText(_texto('propiedad-distancia'), '12');
    // Bajo el buscador y el mapa, «Cómo se llega» queda más abajo.
    await tester.dragUntilVisible(
      _texto('propiedad-accesos'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.enterText(_texto('propiedad-accesos'), 'Tranca norte');
    await tester.pump();
    expect(_guardar(tester).onPressed, isNotNull);
    await tester.ensureVisible(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();

    final r = devueltas.single!;
    expect(r.lote.nombre, 'El Palmar');
    expect(r.lote.hectareas, Decimal.fromInt(420));
    expect(r.lote.cultivo, 'Soya');
    expect(r.lote.poligono, [const GeoPunto(-17.2, -62.65)]);
    expect(r.tipoTerreno, TipoTerreno.muchosObstaculos);
    expect(r.distanciaKm, Decimal.fromInt(12));
    expect(r.accesos, 'Tranca norte');
  });

  testWidgets('sin red avisa y no cierra', (tester) async {
    final repo = PropiedadesControladas()..falloGuardar = const SinConexion();
    final devueltas = await _abrir(tester, repo: repo, guardando: true);
    await _completar(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();
    expect(devueltas, isEmpty);
    expect(find.byKey(const ValueKey('nueva-propiedad-aviso')), findsOne);
    expect(find.textContaining('No hay conexión'), findsOneWidget);
  });

  testWidgets('el error del servidor va en su campo', (tester) async {
    final repo = PropiedadesControladas()
      ..falloGuardar = const PropiedadRechazada(
        porCampo: {CampoPropiedad.nombre: 'Ya tienes una propiedad así.'},
      );
    await _abrir(tester, repo: repo, guardando: true);
    await _completar(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();
    expect(find.text('Ya tienes una propiedad así.'), findsOneWidget);
  });

  testWidgets('volver cierra sin devolver nada', (tester) async {
    final devueltas = await _abrir(tester);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(devueltas.single, isNull);
  });
  testWidgets('el buscador de lugares centra el mapa en San Matías', (
    tester,
  ) async {
    await _abrir(tester);
    final campo = find.descendant(
      of: find.byKey(const ValueKey('nueva-propiedad-buscador')),
      matching: find.byType(TextField),
    );
    expect(find.text('Municipio o localidad'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.enterText(campo, 'san mat');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    final fila = find.text('Localidad · Ángel Sandoval · Santa Cruz');
    expect(fila, findsOneWidget);
    await tester.tap(fila);
    await tester.pumpAndSettle();
    expect(find.text('-16.3597, -58.4004'), findsOneWidget);
  });

  testWidgets('el mapa tiene acercar y alejar de 48', (tester) async {
    await _abrir(tester);
    expect(find.byTooltip('Acercar el mapa'), findsOneWidget);
    expect(find.byTooltip('Alejar el mapa'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('mapa-acercar'))),
      const Size(48, 48),
    );
  });

  testWidgets('cada cultivo lleva su miniatura, en la hoja y en el campo', (
    tester,
  ) async {
    await _abrir(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await tester.pumpAndSettle();
    expect(find.byType(FilaSeleccionableCampo), findsNWidgets(7));
    expect(find.byType(MiniaturaCultivoCampo), findsNWidgets(7));
    // Sin foto propia (Girasol, Sorgo, Arroz, Caña) va el ícono.
    expect(
      find.byKey(const ValueKey('miniatura-cultivo-icono')),
      findsNWidgets(4),
    );
    await tester.tap(find.text('Soya').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('propiedad-cultivo')),
        matching: find.byType(MiniaturaCultivoCampo),
      ),
      findsOneWidget,
    );
  });
}
