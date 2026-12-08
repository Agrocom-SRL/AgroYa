import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/capa_mapa_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:shared_preferences/shared_preferences.dart';

const _boton = ValueKey('mapa-capa');

Future<void> _montar(WidgetTester tester, {bool forzar = true}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: Center(child: BotonCapaMapaCampo(forzarVisible: forzar)),
        ),
      ),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CapaMapaPreferida.reiniciar();
  });

  test('las dos capas son el mapa estándar y el híbrido de Google', () {
    expect(CapaMapaCampo.mapa.tipoGoogle, gm.MapType.normal);
    expect(CapaMapaCampo.hibrido.tipoGoogle, gm.MapType.hybrid);
    expect(CapaMapaCampo.mapa.siguiente, CapaMapaCampo.hibrido);
    expect(CapaMapaCampo.hibrido.siguiente, CapaMapaCampo.mapa);
  });

  test('arranca en «Mapa» y recuerda la capa elegida', () async {
    await CapaMapaPreferida.cargar();
    expect(CapaMapaPreferida.actual.value, CapaMapaCampo.mapa);

    await CapaMapaPreferida.elegir(CapaMapaCampo.hibrido);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(CapaMapaPreferida.clave), 'hibrido');

    // Otra sesión de la app lee lo guardado.
    CapaMapaPreferida.reiniciar();
    await CapaMapaPreferida.cargar();
    expect(CapaMapaPreferida.actual.value, CapaMapaCampo.hibrido);
  });

  testWidgets('sin Google Maps (respaldo flutter_map) no se muestra', (
    tester,
  ) async {
    await _montar(tester, forzar: false);
    expect(find.byKey(_boton), findsNothing);
  });

  testWidgets('un toque alterna entre «Mapa» e «Híbrido»; el ícono muestra '
      'a cuál se pasa', (tester) async {
    await _montar(tester);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cambiar a Híbrido'), findsOneWidget);
    expect(find.byIcon(Icons.satellite_alt_rounded), findsOneWidget);

    await tester.tap(find.byKey(_boton));
    await tester.pumpAndSettle();
    expect(CapaMapaPreferida.actual.value, CapaMapaCampo.hibrido);
    expect(find.byTooltip('Cambiar a Mapa'), findsOneWidget);
    expect(find.byIcon(Icons.map_outlined), findsOneWidget);

    await tester.tap(find.byKey(_boton));
    await tester.pumpAndSettle();
    expect(CapaMapaPreferida.actual.value, CapaMapaCampo.mapa);
  });

  testWidgets('el lector de pantalla dice la capa actual', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    await tester.pumpAndSettle();
    final datos = tester.getSemantics(find.byKey(_boton)).getSemanticsData();
    expect(datos.tooltip, 'Cambiar a Híbrido');
    expect(datos.value, 'Capa actual: Mapa');
    expect(datos.flagsCollection.isButton, isTrue);
    semantica.dispose();
  });
}
