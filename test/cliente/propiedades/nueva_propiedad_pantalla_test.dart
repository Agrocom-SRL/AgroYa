import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/nueva_propiedad_cubit.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/fila_seleccionable_campo.dart';
import 'package:agroya/nucleo/ui/componentes/miniatura_cultivo_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

Finder _texto(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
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

Future<void> _aDatos(
  WidgetTester tester, {
  GeoPunto punto = const GeoPunto(-17.2, -62.65),
}) async {
  await marcarPuntoPropiedad(tester, punto: punto);
  await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
  await tester.pumpAndSettle();
}

Future<void> _completar(WidgetTester tester) async {
  await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
  await tester.enterText(_texto('propiedad-hectareas'), '420');
  await tester.tap(_selectorCultivo);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Soya').last);
  await tester.pumpAndSettle();
  await elegirUbicacionPropiedad(tester);
}

// Se toca la caja del selector y no su centro: con el rótulo largo la etiqueta
// ocupa dos líneas y el centro del campo cae sobre ella.
final _selectorCultivo = find.descendant(
  of: find.byKey(const ValueKey('propiedad-cultivo')),
  matching: find.byType(InkWell),
);

void main() {
  testWidgets('tocar el mapa marca el punto en el cubit y lo mueve al tocar '
      'otro lugar', (tester) async {
    await _abrir(tester);
    final cubit = BlocProvider.of<NuevaPropiedadCubit>(
      tester.element(find.byKey(const ValueKey('nueva-propiedad-mapa'))),
    );
    expect(cubit.state.puntoMarcado, isFalse);
    final mapa = find.byKey(const ValueKey('nueva-propiedad-mapa'));
    await marcarPuntoPropiedad(tester);
    final primero = cubit.state.ubicacion;
    expect(cubit.state.puntoMarcado, isTrue);
    expect(tester.widget<MapaPuntoCentralCampo>(mapa).marcado, isNotNull);
    expect(find.byKey(const ValueKey('nueva-propiedad-coordenadas')), findsOne);
    expect(
      tester
          .widget<BotonPrimarioCampo>(
            find.byKey(const ValueKey('nueva-propiedad-usar-punto')),
          )
          .onPressed,
      isNotNull,
    );
    await marcarPuntoPropiedad(tester, punto: const GeoPunto(-17.5, -62.9));
    expect(cubit.state.ubicacion, isNot(primero));
    expect(tester.widget<MapaPuntoCentralCampo>(mapa).marcado, isNotNull);
  });

  testWidgets('el botón «Marcar aquí» marca el centro del mapa en el cubit', (
    tester,
  ) async {
    await _abrir(tester);
    final cubit = BlocProvider.of<NuevaPropiedadCubit>(
      tester.element(find.byKey(const ValueKey('nueva-propiedad-mapa'))),
    );
    expect(cubit.state.puntoMarcado, isFalse);
    // Sin Google Maps la tarjeta no ofrece «Marcar aquí»; el control se monta
    // aparte, conectado a la misma salida del mapa.
    final alMarcar = tester
        .widget<MapaPuntoCentralCampo>(
          find.byKey(const ValueKey('nueva-propiedad-mapa')),
        )
        .alMarcar!;
    expect(find.byKey(const ValueKey('mapa-marcar-aqui')), findsNothing);
    Overlay.of(
      tester.element(find.byKey(const ValueKey('nueva-propiedad-mapa'))),
    ).insert(
      OverlayEntry(
        builder: (_) => ControlMarcarCentroCampo(
          alMarcar: () => alMarcar(const GeoPunto(-17.8, -63.2)),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('mapa-marcar-aqui')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(cubit.state.puntoMarcado, isTrue);
  });

  testWidgets('paso 1: mapa completo con buscador, pin, zoom y la acción', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.text('Paso 1 de 2'), findsOneWidget);
    expect(find.text('Ubica tu propiedad'), findsOneWidget);
    // Sin tocar el mapa no hay marcador ni coordenadas, y no se avanza.
    expect(
      tester
          .widget<MapaPuntoCentralCampo>(
            find.byKey(const ValueKey('nueva-propiedad-mapa')),
          )
          .marcado,
      isNull,
    );
    expect(
      find.byKey(const ValueKey('nueva-propiedad-coordenadas')),
      findsNothing,
    );
    expect(
      tester
          .widget<BotonPrimarioCampo>(
            find.byKey(const ValueKey('nueva-propiedad-usar-punto')),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text(
        'Toca el mapa sobre la entrada del campo para marcar tu propiedad. '
        'Puedes tocar otro lugar para moverla.',
      ),
      findsOneWidget,
    );
    expect(find.text('Municipio o localidad'), findsOneWidget);
    expect(find.text('Usar mi ubicación'), findsNothing);
    expect(find.byTooltip('Ver el mapa en pantalla completa'), findsNothing);
    expect(find.text('Usar este punto'), findsOneWidget);
    // El mapa llega hasta arriba (bajo la barra de estado) y a los lados.
    final mapa = tester.getRect(
      find.byKey(const ValueKey('nueva-propiedad-mapa')),
    );
    expect(mapa.top, 0);
    expect(mapa.width, 412);
    // Todavía no hay formulario.
    expect(find.byKey(const ValueKey('propiedad-nombre')), findsNothing);
  });

  testWidgets('marcar otro punto cambia las coordenadas', (tester) async {
    await _abrir(tester);
    await marcarPuntoPropiedad(tester);
    expect(find.text('-17.2000, -62.6500'), findsOneWidget);
    await marcarPuntoPropiedad(tester, punto: const GeoPunto(-17.5, -62.9));
    await tester.pumpAndSettle();
    expect(find.text('-17.2000, -62.6500'), findsNothing);
    expect(find.text('-17.5000, -62.9000'), findsOneWidget);
  });

  testWidgets('paso 2 lleva la coordenada elegida y los campos', (
    tester,
  ) async {
    await _abrir(tester);
    await marcarPuntoPropiedad(tester);
    final elegido = tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey('nueva-propiedad-coordenadas')),
            matching: find.byType(Text),
          ),
        )
        .data!;
    await _aDatos(tester);
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.text('Datos de la propiedad'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('nueva-propiedad-coordenadas-datos')),
        matching: find.text(elegido),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('nueva-propiedad-miniatura')), findsOne);
    // Sin mapa, las coordenadas van debajo de la tarjeta, no sobre su texto.
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey('nueva-propiedad-coordenadas-datos')),
          )
          .dy,
      greaterThanOrEqualTo(
        tester
            .getBottomLeft(
              find.byKey(const ValueKey('nueva-propiedad-miniatura')),
            )
            .dy,
      ),
    );
    expect(find.text('Cambiar ubicación'), findsOneWidget);
    expect(find.text('Departamento'), findsOneWidget);
    expect(find.text('Guardar propiedad'), findsOneWidget);
    // El buscador y «Usar este punto» del paso 1 ya no están a la vista.
    expect(find.text('Usar este punto'), findsNothing);
  });

  testWidgets('cambiar ubicación vuelve al mapa y conserva lo escrito', (
    tester,
  ) async {
    await _abrir(tester);
    await _aDatos(tester);
    await _completar(tester);
    final cambiar = find.byKey(
      const ValueKey('nueva-propiedad-cambiar-ubicacion'),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(cambiar);
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('propiedad-nombre')), findsNothing);
    await _aDatos(tester, punto: const GeoPunto(-17.5, -62.9));
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const ValueKey('propiedad-nombre')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'El Palmar',
    );
    expect(find.text('Soya'), findsWidgets);
    expect(find.text('-17.2000, -62.6500'), findsNothing);
  });

  testWidgets('volver en el paso 2 regresa al 1; en el 1 sale', (tester) async {
    final devueltas = await _abrir(tester);
    await _aDatos(tester);
    await tester.tap(
      find.byKey(const ValueKey('nueva-propiedad-volver-datos')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 2'), findsOneWidget);
    expect(devueltas, isEmpty);
    await tester.tap(find.byKey(const ValueKey('nueva-propiedad-volver')));
    await tester.pumpAndSettle();
    expect(devueltas.single, isNull);
  });

  testWidgets('salir del paso 1 con datos escritos pregunta antes', (
    tester,
  ) async {
    final devueltas = await _abrir(tester);
    await _aDatos(tester);
    await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
    await tester.tap(
      find.byKey(const ValueKey('nueva-propiedad-volver-datos')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nueva-propiedad-volver')));
    await tester.pumpAndSettle();
    expect(find.text('¿Salir sin guardar?'), findsOneWidget);
    await tester.tap(find.text('Seguir aquí'));
    await tester.pumpAndSettle();
    expect(devueltas, isEmpty);
    expect(find.text('Paso 1 de 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nueva-propiedad-volver')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('nueva-propiedad-confirmar-salir')),
    );
    await tester.pumpAndSettle();
    expect(devueltas.single, isNull);
  });

  testWidgets('guardar con lo que falta lo marca en cada campo', (
    tester,
  ) async {
    final devueltas = await _abrir(tester);
    await _aDatos(tester);
    expect(find.text('Escribe el nombre de la propiedad.'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el nombre de la propiedad.'), findsOneWidget);
    expect(find.text('Escribe las hectáreas.'), findsOneWidget);
    expect(find.text('Elige el cultivo, pasto o potrero.'), findsOneWidget);
    expect(devueltas, isEmpty);
    // Completar un campo quita su marca.
    await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
    await tester.pump();
    expect(find.text('Escribe el nombre de la propiedad.'), findsNothing);
  });

  testWidgets('guardar con datos válidos llama al repositorio con la '
      'coordenada', (tester) async {
    final repo = PropiedadesControladas();
    final devueltas = await _abrir(tester, repo: repo, guardando: true);
    await _aDatos(tester, punto: const GeoPunto(-17.5, -62.9));
    await _completar(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();
    final guardada = repo.guardadas.single;
    expect(guardada.lote.nombre, 'El Palmar');
    expect(guardada.lote.poligono.single, const GeoPunto(-17.5, -62.9));
    expect(devueltas.single!.lote.poligono, guardada.lote.poligono);
  });

  testWidgets('hectáreas que no son número muestran el error en línea', (
    tester,
  ) async {
    await _abrir(tester);
    await _aDatos(tester);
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
    await _aDatos(tester);
    await _completar(tester);
    await tester.tap(
      find.byKey(const ValueKey('opcion-TipoTerreno.muchosObstaculos')),
    );
    await tester.pump();
    // Bajo el buscador y el mapa, «Cómo se llega» queda más abajo.
    await tester.dragUntilVisible(
      _texto('propiedad-accesos'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.enterText(_texto('propiedad-accesos'), 'Tranca norte');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();

    final r = devueltas.single!;
    expect(r.lote.nombre, 'El Palmar');
    expect(r.lote.hectareas, Decimal.fromInt(420));
    expect(r.lote.cultivo, 'Soya');
    // El punto es el que se tocó, en el centro del mapa.
    expect(r.lote.poligono.single.latitud, closeTo(-17.2, 0.01));
    expect(r.lote.poligono.single.longitud, closeTo(-62.65, 0.01));
    expect(r.tipoTerreno, TipoTerreno.muchosObstaculos);
    expect(r.accesos, 'Tranca norte');
    expect(r.lote.lugar.departamentoCodigo, '07');
    expect(r.lote.lugar.provinciaCodigo, '0711');
    expect(r.lote.ubicacion, 'Ñuflo de Chávez, Santa Cruz');
  });

  testWidgets('sin red avisa y no cierra', (tester) async {
    final repo = PropiedadesControladas()..falloGuardar = const SinConexion();
    final devueltas = await _abrir(tester, repo: repo, guardando: true);
    await _aDatos(tester);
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
    await _aDatos(tester);
    await _completar(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('Ya tienes una propiedad así.'), findsOneWidget);
  });

  testWidgets('el buscador de lugares propone San Matías y no marca el punto', (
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
    // El buscador solo centra el mapa: el punto lo marca la persona.
    expect(
      find.byKey(const ValueKey('nueva-propiedad-coordenadas')),
      findsNothing,
    );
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
    await _aDatos(tester);
    await tester.tap(_selectorCultivo);
    await tester.pumpAndSettle();
    expect(find.byType(FilaSeleccionableCampo), findsNWidgets(9));
    expect(find.byType(MiniaturaCultivoCampo), findsNWidgets(9));
    // Dos secciones: cultivos y pastos y potreros.
    expect(find.text('Cultivos'), findsOneWidget);
    expect(find.text('Pastos y potreros'), findsOneWidget);
    // Sin foto propia (Girasol, Sorgo, Arroz, Caña, Pasto, Potrero) va el
    // ícono.
    expect(
      find.byKey(const ValueKey('miniatura-cultivo-icono')),
      findsNWidgets(6),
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
