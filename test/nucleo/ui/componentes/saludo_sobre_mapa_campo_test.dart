import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/componentes/saludo_sobre_mapa_campo.dart';
import 'package:agroya/nucleo/ui/contraste_wcag.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/saludo_por_hora.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    Widget hijo, {
    ModoVisualCampo modo = ModoVisualCampo.oscuro,
    double escala = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(escala)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(alignment: Alignment.topLeft, child: hijo),
      ),
    ),
  );

  testWidgets('muestra las dos líneas y se lee como encabezado', (t) async {
    await montar(
      t,
      const SaludoSobreMapaCampo(franja: FranjaDelDia.tarde, nombre: 'Hugo'),
    );
    expect(find.text('Buenas tardes'), findsOneWidget);
    expect(find.text('Hola, Hugo'), findsOneWidget);
    expect(
      t
          .getSemantics(find.text('Hola, Hugo'))
          .getSemanticsData()
          .flagsCollection
          .isHeader,
      isTrue,
    );
  });

  testWidgets('en el claro también se pinta, con el texto de la paleta', (
    t,
  ) async {
    await montar(
      t,
      const SaludoSobreMapaCampo(franja: FranjaDelDia.manana, nombre: 'Hugo'),
      modo: ModoVisualCampo.claro,
    );
    final texto = t.widget<Text>(find.text('Hola, Hugo'));
    expect(texto.style!.color, isNotNull);
    expect(texto.style!.shadows, isNotEmpty);
  });

  testWidgets('sin nombre solo muestra la franja', (t) async {
    await montar(t, const SaludoSobreMapaCampo(franja: FranjaDelDia.manana));
    expect(find.text('Buenos días'), findsOneWidget);
    expect(find.textContaining('Hola'), findsNothing);
  });

  testWidgets('con texto grande sigue el nombre, acotado y sin desbordar', (
    t,
  ) async {
    await montar(
      t,
      const SaludoSobreMapaCampo(franja: FranjaDelDia.noche, nombre: 'Hugo'),
      escala: 2,
    );
    expect(t.takeException(), isNull);
    expect(find.text('Buenas noches'), findsOneWidget);
    final hola = t.widget<Text>(find.text('Hola, Hugo'));
    expect(
      hola.textScaler!.scale(10),
      moreOrLessEquals(10 * SaludoSobreMapaCampo.escalaMaxima),
    );
    expect(hola.maxLines, 2);
  });

  group('contraste contra el peor caso del mapa (tesela blanca)', () {
    const tesela = Color(0xFFFFFFFF);

    test('claro: texto oscuro con el velo claro es AAA', () {
      const paleta = PaletaCampo.claroOperador;
      final fondo = Color.alphaBlend(ColoresCampo.veloMapaClaro, tesela);
      expect(
        ContrasteWcag.ratio(paleta.texto, fondo),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
      );
    });

    test('oscuro: con el degradado superior el texto es AAA', () {
      const paleta = PaletaCampo.oscuro;
      final velado = Color.alphaBlend(ColoresCampo.veloMapaCampo, tesela);
      final fondo = Color.alphaBlend(
        paleta.fondo.withValues(alpha: VeloSuperiorMapaCampo.opacidad),
        velado,
      );
      expect(
        ContrasteWcag.ratio(paleta.texto, fondo),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
      );
    });

    test('oscuro: sin el degradado no alcanzaría AAA (por eso existe)', () {
      const paleta = PaletaCampo.oscuro;
      final velado = Color.alphaBlend(ColoresCampo.veloMapaCampo, tesela);
      expect(
        ContrasteWcag.ratio(paleta.texto, velado),
        lessThan(ContrasteWcag.aaaTexto),
      );
    });
  });
}
