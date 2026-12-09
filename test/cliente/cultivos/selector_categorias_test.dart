import 'package:agroya/cliente/cultivos/domain/cultivo_sugerido.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/selector_opciones_hoja_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _abrir(
  WidgetTester t,
  List<CultivoSugerido> cultivos,
  void Function(String?) alElegir,
) async {
  final grupos = agruparPorCategoria(cultivos);
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => alElegir(
            await mostrarSelectorOpcionesCampo<String>(
              context: context,
              titulo: 'Qué cultivo',
              opciones: [
                for (final (cat, lista) in grupos)
                  for (final c in lista)
                    OpcionHojaCampo(
                      valor: c.nombre,
                      texto: c.nombre,
                      seccion: grupos.length > 1
                          ? (cat == CategoriaDeCultivo.cultivo
                                ? 'Cultivos'
                                : 'Pastos y potreros')
                          : null,
                    ),
              ],
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

const _mixto = [
  CultivoSugerido('Soya'),
  CultivoSugerido('Pasto', categoria: CategoriaDeCultivo.pastura),
  CultivoSugerido('Maíz'),
  CultivoSugerido('Potrero', categoria: CategoriaDeCultivo.pastura),
];

void main() {
  test('agrupa por categoría y omite las vacías', () {
    final g = agruparPorCategoria(_mixto);
    expect(g.map((e) => e.$1), [
      CategoriaDeCultivo.cultivo,
      CategoriaDeCultivo.pastura,
    ]);
    expect(g.first.$2.map((c) => c.nombre), ['Soya', 'Maíz']);
    expect(agruparPorCategoria(const [CultivoSugerido('Soya')]), hasLength(1));
  });

  test('categoría desconocida o ausente es cultivo', () {
    expect(CategoriaDeCultivo.desdeApi(null), CategoriaDeCultivo.cultivo);
    expect(CategoriaDeCultivo.desdeApi('x'), CategoriaDeCultivo.cultivo);
    expect(CategoriaDeCultivo.desdeApi('pastura'), CategoriaDeCultivo.pastura);
  });

  testWidgets('dos secciones con título y elegir Pasto devuelve su nombre', (
    t,
  ) async {
    String? elegido;
    await _abrir(t, _mixto, (v) => elegido = v);
    expect(find.text('Cultivos'), findsOneWidget);
    expect(find.text('Pastos y potreros'), findsOneWidget);
    final corte = t.getTopLeft(find.text('Pastos y potreros')).dy;
    expect(t.getTopLeft(find.text('Soya')).dy, lessThan(corte));
    expect(t.getTopLeft(find.text('Pasto')).dy, greaterThan(corte));
    await t.tap(find.text('Pasto'));
    await t.pumpAndSettle();
    expect(elegido, 'Pasto');
  });

  testWidgets('una sola sección no dibuja título', (t) async {
    await _abrir(t, const [CultivoSugerido('Soya')], (_) {});
    expect(find.text('Cultivos'), findsNothing);
    expect(find.text('Pastos y potreros'), findsNothing);
    expect(find.text('Soya'), findsOneWidget);
  });
}
