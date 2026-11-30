import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/geo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_punto_central_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/buscador_lugar_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/buscador_lugares.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/lugar.dart';
import 'package:agrocom_field/nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _campo = find.byKey(const ValueKey('buscador-lugar-texto'));
final _lista = find.byKey(const ValueKey('buscador-lugar-lista'));
final _limpiar = find.byKey(const ValueKey('buscador-lugar-limpiar'));

Widget _app(Widget child, {double escala = 1}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  builder: (context, hijo) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala)),
    child: hijo!,
  ),
  home: Scaffold(body: child),
);

/// La molécula sola, con lo que la prueba le pasa.
class _Molecula extends StatefulWidget {
  const _Molecula({this.resultados = const [], this.aviso});

  final List<ResultadoBuscadorCampo> resultados;
  final String? aviso;

  @override
  State<_Molecula> createState() => _MoleculaState();
}

class _MoleculaState extends State<_Molecula> {
  String texto = '';
  final elegidos = <int>[];
  var limpiezas = 0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        BuscadorLugarCampo(
          texto: texto,
          marcador: 'Municipio o localidad',
          etiqueta: 'Buscar un lugar',
          etiquetaLimpiar: 'Borrar la búsqueda',
          resultados: texto.isEmpty ? const [] : widget.resultados,
          aviso: texto.isEmpty ? null : widget.aviso,
          ayudaAviso: 'Prueba con otro nombre.',
          etiquetaResultados: '${widget.resultados.length} lugares',
          alCambiar: (t) => setState(() => texto = t),
          alLimpiar: () => setState(() {
            texto = '';
            limpiezas++;
          }),
          alElegir: (i) => setState(() {
            elegidos.add(i);
            texto = widget.resultados[i].titulo;
            FocusManager.instance.primaryFocus?.unfocus();
          }),
        ),
        const Expanded(child: ColoredBox(color: Colors.green)),
      ],
    ),
  );
}

const _resultados = [
  ResultadoBuscadorCampo(
    titulo: 'San Matías',
    detalle: 'Localidad · Ángel Sandoval · Santa Cruz',
  ),
  ResultadoBuscadorCampo(
    titulo: 'San Matías',
    detalle: 'Municipio · Ángel Sandoval · Santa Cruz',
    icono: Icons.account_balance_outlined,
  ),
];

class _BuscadorFijo implements BuscadorLugares {
  @override
  Future<List<Lugar>> buscar(String texto, {int limite = 8}) async =>
      normalizarTexto(texto).startsWith('san mat')
      ? const [
          Lugar(
            nombre: 'San Matías',
            tipo: TipoLugar.localidad,
            punto: GeoPunto(-16.3597, -58.4004),
            departamento: 'Santa Cruz',
            provincia: 'Ángel Sandoval',
            poblacion: 6352,
          ),
        ]
      : const [];
}

void main() {
  group('BuscadorLugarCampo', () {
    testWidgets('mide 48 o más, con lupa y marcador; borrar solo con texto', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const _Molecula(resultados: _resultados)));
      expect(
        tester.getSize(find.byType(BuscadorLugarCampo)).height,
        greaterThanOrEqualTo(48),
      );
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.text('Municipio o localidad'), findsOneWidget);
      expect(_limpiar, findsNothing);
      await tester.enterText(_campo, 'san');
      await tester.pump();
      expect(find.byTooltip('Borrar la búsqueda'), findsOneWidget);
      expect(tester.getSize(_limpiar).height, greaterThanOrEqualTo(48));
    });

    testWidgets('con foco y texto muestra la lista bajo el campo', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const _Molecula(resultados: _resultados)));
      expect(_lista, findsNothing);
      await tester.enterText(_campo, 'san mat');
      await tester.pump();
      expect(_lista, findsOneWidget);
      expect(find.text('Localidad · Ángel Sandoval · Santa Cruz'), findsOne);
      final campo = tester.getRect(find.byType(BuscadorLugarCampo));
      final lista = tester.getRect(_lista);
      expect(lista.top, greaterThanOrEqualTo(campo.bottom));
      expect(lista.width, campo.width);
      expect(
        tester.getSize(
          find.byKey(const ValueKey('buscador-lugar-resultado-0')),
        ),
        isA<Size>().having((s) => s.height, 'alto', greaterThanOrEqualTo(56)),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('buscador-lugar-resultado-0')),
        ),
        isSemantics(
          isButton: true,
          label: 'San Matías, Localidad · Ángel Sandoval · Santa Cruz',
        ),
      );
    });

    testWidgets('elegir avisa el índice y cierra la lista', (tester) async {
      await tester.pumpWidget(_app(const _Molecula(resultados: _resultados)));
      await tester.enterText(_campo, 'san mat');
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('buscador-lugar-resultado-1')),
      );
      await tester.pump();
      final estado = tester.state<_MoleculaState>(find.byType(_Molecula));
      expect(estado.elegidos, [1]);
      expect(_lista, findsNothing);
      expect(tester.widget<TextField>(_campo).controller!.text, 'San Matías');
    });

    testWidgets('«Buscar» en el teclado elige el primero', (tester) async {
      await tester.pumpWidget(_app(const _Molecula(resultados: _resultados)));
      await tester.enterText(_campo, 'san mat');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      final estado = tester.state<_MoleculaState>(find.byType(_Molecula));
      expect(estado.elegidos, [0]);
    });

    testWidgets('borrar vacía el campo y avisa', (tester) async {
      await tester.pumpWidget(_app(const _Molecula(resultados: _resultados)));
      await tester.enterText(_campo, 'san');
      await tester.pump();
      await tester.tap(_limpiar);
      await tester.pump();
      final estado = tester.state<_MoleculaState>(find.byType(_Molecula));
      expect(estado.limpiezas, 1);
      expect(tester.widget<TextField>(_campo).controller!.text, isEmpty);
      expect(_limpiar, findsNothing);
    });

    testWidgets('sin resultados muestra el aviso', (tester) async {
      await tester.pumpWidget(
        _app(const _Molecula(aviso: 'Sin resultados para «xyz»')),
      );
      await tester.enterText(_campo, 'xyz');
      await tester.pump();
      expect(find.text('Sin resultados para «xyz»'), findsOneWidget);
      expect(find.text('Prueba con otro nombre.'), findsOneWidget);
    });

    testWidgets('con el texto al 200 % no desborda', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(const _Molecula(resultados: _resultados), escala: 2),
      );
      await tester.enterText(_campo, 'san mat');
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(_lista, findsOneWidget);
    });

    testWidgets('la lista se acorta sobre el teclado y se desplaza', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          _Molecula(
            resultados: [
              for (var i = 0; i < 8; i++)
                ResultadoBuscadorCampo(
                  titulo: 'Lugar $i',
                  detalle: 'Santa Cruz',
                ),
            ],
          ),
        ),
      );
      await tester.enterText(_campo, 'lu');
      await tester.pump();
      final lista = tester.getRect(_lista);
      expect(lista.bottom, lessThanOrEqualTo(640 - 400));
      expect(tester.takeException(), isNull);
    });
  });

  group('BuscadorLugaresMapaCampo', () {
    testWidgets('«san mat» propone San Matías y al elegirlo centra el mapa', (
      tester,
    ) async {
      ConfiguracionMapa.teselas = false;
      addTearDown(() => ConfiguracionMapa.teselas = true);
      final movidos = <GeoPunto>[];
      await tester.pumpWidget(
        _app(
          AmbitoMapaCampo(
            child: Column(
              children: [
                BuscadorLugaresMapaCampo(buscador: _BuscadorFijo()),
                Expanded(
                  child: MapaPuntoCentralCampo(
                    inicial: const GeoPunto(-17.2, -62.65),
                    alMover: movidos.add,
                    etiqueta: 'Mapa',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_campo, 'San Mat');
      await tester.pumpAndSettle();
      expect(find.text('San Matías'), findsOneWidget);
      expect(
        find.text('Localidad · Ángel Sandoval · Santa Cruz'),
        findsOneWidget,
      );
      await tester.tap(find.text('San Matías'));
      await tester.pumpAndSettle();
      expect(movidos.last.latitud, closeTo(-16.3597, 1e-6));
      expect(movidos.last.longitud, closeTo(-58.4004, 1e-6));
      final zoom = AmbitoMapaCampo.de(
        tester.element(find.byType(MapaPuntoCentralCampo)),
      )!.controlador.camera.zoom;
      expect(zoom, BuscadorLugaresMapaCampo.zoomDe(TipoLugar.localidad));
      expect(_lista, findsNothing);
      expect(tester.widget<TextField>(_campo).controller!.text, 'San Matías');
    });

    testWidgets('sin coincidencias dice «Sin resultados para …»', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(BuscadorLugaresMapaCampo(buscador: _BuscadorFijo())),
      );
      await tester.enterText(_campo, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Sin resultados para «zzz»'), findsOneWidget);
    });
  });
}
