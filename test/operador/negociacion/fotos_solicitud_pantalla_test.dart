// Integración de las fotos del terreno en el operador: la página carga el
// detalle por el repositorio del mercado, pinta las miniaturas (no el
// original), abre el visor y cubre vacío, error y sin red con reintento.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/fotos_solicitud_pantalla.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Mercado implements MercadoRepositorio {
  _Mercado(this.respuestas);

  /// Una respuesta por llamada: una lista de fotos o una falla.
  final List<Object> respuestas;
  int llamadas = 0;

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async {
    final r = respuestas[llamadas++ % respuestas.length];
    if (r is Exception) throw r;
    return SolicitudAbierta(
      id: solicitudId,
      hectareas: Decimal.parse('40'),
      precioHaPropuesto: Decimal.parse('121'),
      ofertasVigentes: 0,
      terreno: Lote(
        id: 't1',
        nombre: 'Lote',
        ubicacion: 'Warnes',
        cultivo: 'soya',
        hectareas: Decimal.parse('40'),
        poligono: const [],
        fotos: r as List<FotoTerreno>,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<FotoTerreno> _fotos(int n) => [
  for (var i = 0; i < n; i++)
    FotoTerreno(
      id: i + 1,
      url: '/api/terrenos/fotos/${i + 1}/archivo?firma=o$i',
      urlMiniatura: '/api/terrenos/fotos/${i + 1}/archivo?variante=miniatura',
      descripcion: i == 0 ? 'Borde norte' : null,
    ),
];

Future<void> _montar(WidgetTester tester, _Mercado mercado) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<MercadoRepositorio>.value(
      value: mercado,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const FotosSolicitudPantalla(solicitudId: 7),
      ),
    ),
  );
}

void main() {
  test('FotoTerreno lee las URL de miniatura y media del contrato', () {
    final f = FotoTerreno.desdeJson({
      'id': 5,
      'url': '/o',
      'url_miniatura': '/m',
      'url_media': '/x',
    });
    expect(f.urlParaLista, '/m');
    expect(f.urlMedia, '/x');
    final sin = FotoTerreno.desdeJson({'id': 6, 'url': '/o'});
    expect(sin.urlMiniatura, isNull);
    expect(sin.urlParaLista, '/o', reason: 'sin derivado se usa el original');
  });

  testWidgets('muestra el esqueleto y luego las miniaturas', (tester) async {
    final mercado = _Mercado([_fotos(4)]);
    await _montar(tester, mercado);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byKey(const ValueKey('foto-solicitud-0')), findsNothing);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(ValueKey('foto-solicitud-$i')), findsOneWidget);
    }
    expect(find.text('4 fotos'), findsOneWidget);
    expect(mercado.llamadas, 1);
  });

  testWidgets('tocar una miniatura abre el visor con deslizamiento', (
    tester,
  ) async {
    await _montar(tester, _Mercado([_fotos(3)]));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('foto-solicitud-1')));
    await tester.pumpAndSettle();
    expect(find.byType(VisorFotosCampo), findsOneWidget);
    expect(find.text('2 de 3'), findsOneWidget);
  });

  testWidgets('sin fotos orienta al operador', (tester) async {
    await _montar(tester, _Mercado([<FotoTerreno>[]]));
    await tester.pumpAndSettle();
    expect(find.textContaining('El cliente no subió fotos'), findsOneWidget);
  });

  testWidgets('sin red avisa y «Reintentar» vuelve a pedir', (tester) async {
    final mercado = _Mercado([const SinConexion(), _fotos(2)]);
    await _montar(tester, mercado);
    await tester.pumpAndSettle();
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('foto-solicitud-1')), findsOneWidget);
    expect(mercado.llamadas, 2);
  });

  testWidgets('un error del servidor ofrece reintentar y no finge éxito', (
    tester,
  ) async {
    await _montar(tester, _Mercado([Exception('500')]));
    await tester.pumpAndSettle();
    expect(find.textContaining('No pudimos cargar las fotos'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
  });
}
