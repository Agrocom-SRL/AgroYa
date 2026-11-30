import 'package:agrocom_field/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Solo responde las propiedades: la pantalla no pide otra cosa.
class _Lotes implements SolicitudRepositorio {
  _Lotes(this.lotes);

  final List<Lote> lotes;

  @override
  Future<List<Lote>> lotesDelCliente() async => lotes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Lote _lote(String id, String cultivo, String ha) => Lote(
  id: id,
  nombre: 'Lote $id',
  zona: 'Zona',
  cultivo: cultivo,
  hectareas: Decimal.parse(ha),
  poligono: const [GeoPunto(-17.0, -62.0)],
);

Future<void> _abrir(WidgetTester tester, List<Lote> lotes) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<SolicitudRepositorio>.value(
      value: _Lotes(lotes),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        home: const CultivosPantalla(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('usa la plantilla de las páginas del perfil y muestra cada '
      'cultivo con su miniatura y las hectáreas en mono', (tester) async {
    await _abrir(tester, [
      _lote('1', 'Soya', '120'),
      _lote('2', 'Maíz', '85.5'),
      _lote('3', 'Soya', '30'),
    ]);
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byType(FondoPastoCampo), findsOneWidget);
    expect(find.text('Mis cultivos'), findsOneWidget);
    expect(find.byType(MiniaturaCultivoCampo), findsNWidgets(2));
    expect(find.text('Soya'), findsOneWidget);
    expect(find.text('150 ha', findRichText: true), findsOneWidget);
  });

  testWidgets('sin cultivos orienta con el estado vacío', (tester) async {
    await _abrir(tester, [_lote('1', '', '10')]);
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byType(MiniaturaCultivoCampo), findsNothing);
    expect(find.byType(FondoPastoCampo), findsOneWidget);
  });
}
