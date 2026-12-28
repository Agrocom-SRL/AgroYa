import 'dart:async';

import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedad_detalle_pantalla.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedades_pantalla.dart';
import 'package:agroya/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ubicacion/data/buscador_lugares_asset.dart';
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

/// Sirve las propiedades de la demo en dos páginas (3 y el resto).
class _PorPaginas extends PropiedadesControladas {
  final pedidos = <Object?>[];

  @override
  Future<PaginaDe<Propiedad>> propiedades({Object? desde}) async {
    pedidos.add(desde);
    final todas = (await demo.propiedades()).items;
    return desde == null
        ? PaginaDe(items: todas.sublist(0, 3), siguiente: 2)
        : PaginaDe.unica(todas.sublist(3));
  }
}

bool _seleccionada(WidgetTester tester, String id) => tester
    .widget<TarjetaFotoFilaCampo>(find.byKey(ValueKey('propiedad-$id')))
    .seleccionada;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(BuscadorLugaresAsset.compartido.indice);

  testWidgets('mapa a sangre, sin cabecera ni conmutador, con la hoja', (
    tester,
  ) async {
    // Barra de estado de 24 dp.
    tester.view.padding = const FakeViewPadding(top: 48);
    await _abrir(tester);
    // El mapa empieza arriba de todo, bajo la barra de estado.
    expect(
      tester.getRect(find.byKey(const ValueKey('propiedades-mapa'))).top,
      0,
    );
    expect(find.byType(CabeceraVerdeCampo), findsNothing);
    expect(find.text('Lista'), findsNothing);
    // Los controles flotantes respetan el área segura.
    expect(
      tester.getRect(find.byKey(const ValueKey('mapa-con-hoja-ampliar'))).top,
      greaterThanOrEqualTo(24),
    );
    // La hoja lleva el título, el resumen y las tarjetas.
    expect(find.text('Mis propiedades'), findsOneWidget);
    expect(find.text('7 · 774 ha'), findsOneWidget);
    expect(
      find.bySemanticsLabel('7 propiedades, 774 ha en total'),
      findsOneWidget,
    );
    expect(find.text('Toca un pin para ver la propiedad.'), findsOneWidget);
    expect(find.text('Girasol El Palmar'), findsOneWidget);
    expect(find.text('64 ha'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('210 ha'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('210 ha'), findsOneWidget);
    expect(find.text('Muchos obstáculos'), findsNothing);
    expect(find.byKey(const Key('propiedades-agregar')), findsOneWidget);
  });

  testWidgets('tocar un pin resalta la propiedad y muestra su tarjeta', (
    tester,
  ) async {
    await _abrir(tester);
    expect(_seleccionada(tester, 'lote-trigo'), isFalse);
    await tocarPinPropiedad(tester, 'lote-trigo');
    await asentarPropiedades(tester);
    expect(_seleccionada(tester, 'lote-trigo'), isTrue);
    expect(find.text('Toca un pin para ver la propiedad.'), findsNothing);
    // La hoja quedó a media altura con la tarjeta a la vista, sobre el pie.
    final tarjeta = tester.getRect(
      find.byKey(const ValueKey('propiedad-lote-trigo')),
    );
    final pie = tester.getRect(find.byKey(const Key('propiedades-agregar')));
    expect(tarjeta.bottom, lessThanOrEqualTo(pie.top));
    expect(tarjeta.top, greaterThan(300));
  });

  testWidgets('tocar una tarjeta abre su vista y al volver sigue resaltada', (
    tester,
  ) async {
    await _abrir(tester);
    final maiz = find.byKey(const ValueKey('propiedad-lote-maiz-sur'));
    await tester.ensureVisible(maiz);
    await tester.pump();
    await tester.tap(maiz);
    await tester.pumpAndSettle();
    expect(find.byType(PropiedadDetallePantalla), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await asentarPropiedades(tester);
    expect(find.byType(PropiedadDetallePantalla), findsNothing);
    expect(_seleccionada(tester, 'lote-maiz-sur'), isTrue);
  });

  testWidgets('desde la hoja completa, tocar una tarjeta abre su vista y al '
      'volver la hoja queda a media altura', (tester) async {
    await _abrir(tester);
    await tester.tap(find.byTooltip('Ver a pantalla completa'));
    await asentarPropiedades(tester);
    expect(find.byTooltip('Ver el mapa'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('propiedad-lote-maiz-sur')));
    await tester.pumpAndSettle();
    expect(find.byType(PropiedadDetallePantalla), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await asentarPropiedades(tester);
    expect(_seleccionada(tester, 'lote-maiz-sur'), isTrue);
    expect(find.byTooltip('Ver a pantalla completa'), findsOneWidget);
  });

  testWidgets('arrastrar la hoja hacia abajo la deja en la altura mínima', (
    tester,
  ) async {
    await _abrir(tester);
    final asa = find.byKey(const ValueKey('mapa-con-hoja-asa'));
    await tester.drag(asa, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(asa).value, 'Contraída');
    // Solo el asa y «Mis propiedades» sobre el pie: el mapa casi entero.
    final pie = tester.getRect(find.byKey(const Key('propiedades-agregar')));
    final arriba = tester.getTopLeft(asa).dy;
    expect(pie.top - arriba, inInclusiveRange(80, 120));
    expect(find.text('Mis propiedades'), findsOneWidget);
  });

  testWidgets('controles chicos y translúcidos, sin zoom; 48 de toque', (
    tester,
  ) async {
    await _abrir(tester);
    final completa = find.byKey(const ValueKey('mapa-con-hoja-ampliar'));
    expect(tester.getSize(completa), const Size.square(48));
    final superficie = tester.getSize(
      find.byType(SuperficieFlotanteCampo).first,
    );
    expect(superficie, const Size.square(ControlFlotanteCampo.visible));
    expect(find.byKey(const ValueKey('mapa-acercar')), findsNothing);
  });

  testWidgets('la hoja sube a pantalla completa y vuelve', (tester) async {
    await _abrir(tester);
    await tester.tap(find.byTooltip('Ver a pantalla completa'));
    await asentarPropiedades(tester);
    expect(find.byTooltip('Ver el mapa'), findsOneWidget);
    await tester.tap(find.byTooltip('Ver el mapa'));
    await asentarPropiedades(tester);
    expect(find.byTooltip('Ver a pantalla completa'), findsOneWidget);
  });

  testWidgets('ampliar el mapa baja la hoja al mínimo y reducir la devuelve', (
    tester,
  ) async {
    await _abrir(tester);
    final lista = find.byKey(const ValueKey('mapa-con-hoja-lista'));
    final ampliar = find.byKey(const ValueKey('mapa-con-hoja-ampliar'));
    final antes = tester.getTopLeft(lista).dy;
    expect(find.byTooltip('Ampliar mapa'), findsOneWidget);

    await tester.tap(ampliar);
    await asentarPropiedades(tester);
    expect(tester.getTopLeft(lista).dy, greaterThan(antes + 100));
    expect(find.byTooltip('Reducir mapa'), findsOneWidget);

    await tester.tap(ampliar);
    await asentarPropiedades(tester);
    expect(tester.getTopLeft(lista).dy, closeTo(antes, 1));

    await tester.tap(ampliar);
    await asentarPropiedades(tester);
    await tester.drag(
      find.byKey(const ValueKey('mapa-con-hoja-asa')),
      const Offset(0, -300),
    );
    await asentarPropiedades(tester);
    expect(find.byTooltip('Ampliar mapa'), findsOneWidget);
  });

  testWidgets('cargando: esqueleto con su texto y la acción a la vista', (
    tester,
  ) async {
    final repo = PropiedadesControladas()
      ..pendiente = Completer<List<Propiedad>>();
    await _abrir(tester, repo: repo);
    expect(find.text('Cargando tus propiedades…'), findsOneWidget);
    expect(find.byType(EsqueletoCampo), findsWidgets);
    // El mapa ya está detrás de la hoja.
    expect(find.byKey(const ValueKey('propiedades-mapa')), findsOneWidget);
    expect(find.byKey(const Key('propiedades-agregar')), findsOneWidget);
    repo.pendiente!.complete(const []);
    await asentarPropiedades(tester);
  });

  testWidgets('vacío: orienta y deja la acción principal', (tester) async {
    await _abrir(tester, repo: PropiedadesControladas()..fijas = const []);
    expect(find.text('Todavía no tienes propiedades'), findsOneWidget);
    expect(find.text('7 · 774 ha'), findsNothing);
    expect(find.byKey(const ValueKey('propiedades-mapa')), findsOneWidget);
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
    await marcarPuntoPropiedad(tester);
    await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(NuevaPropiedadPantalla), findsNothing);
    expect(repo.guardadas.single.lote.nombre, 'Aroma');
    expect(find.text('Guardamos «Aroma» en tus propiedades.'), findsOneWidget);
    // Llega a su vista con las fotos primero y a la vista, sin obligar.
    expect(find.byType(PropiedadDetallePantalla), findsOneWidget);
    expect(
      find.byKey(const Key('fotos-terreno-agregar')).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('8 · 807 ha'), findsOneWidget);
    expect(find.text('33 ha'), findsOneWidget);
  });

  testWidgets('al desplazar la hoja hasta el final pide la página que sigue', (
    tester,
  ) async {
    final repo = _PorPaginas();
    await _abrir(tester, repo: repo);
    // Las tres primeras no llenan la hoja: llegó al final y pide la siguiente.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await asentarPropiedades(tester);
    expect(repo.pedidos, [null, 2]);
    expect(find.text('7 · 774 ha'), findsOneWidget);
  });
}
