import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/barra_inferior_campo.dart';
import 'package:agroya/nucleo/ui/componentes/navegacion_adaptativa_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _barras = {
  'operador': ['Solicitudes', 'Ofertas', 'Servicios', 'Perfil'],
  'cliente': ['Inicio', 'Solicitudes', 'Propiedades', 'Perfil'],
};

void main() {
  setUpAll(() async {
    final fuente = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/fonts/Manrope.ttf'));
    await fuente.load();
  });

  for (final barra in _barras.entries) {
    for (final ancho in [360.0, 412.0]) {
      for (final escala in [1.0, 1.3, 1.6, 2.0]) {
        testWidgets('${barra.key} $ancho x$escala: etiquetas enteras, sin '
            'encimarse y completas para el lector', (t) async {
          final semantica = t.ensureSemantics();
          t.view.physicalSize = Size(ancho, 640);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AgrocomThemeCampo.construir(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(escala)),
                child: child!,
              ),
              home: Scaffold(
                bottomNavigationBar: BarraInferiorCampo(
                  destinos: [
                    for (final e in barra.value)
                      DestinoCampo(
                        icono: Icons.circle_outlined,
                        iconoActivo: Icons.circle,
                        etiqueta: e,
                      ),
                  ],
                  indice: 0,
                  onSeleccionar: (_) {},
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          Rect? anterior;
          final tamanos = {
            for (final e in barra.value)
              t
                  .renderObject<RenderParagraph>(find.text(e))
                  .textScaler
                  .scale(12),
          };
          expect(tamanos, hasLength(1), reason: 'mismo tamaño: $tamanos');
          for (final e in barra.value) {
            final texto = t.renderObject<RenderParagraph>(find.text(e));
            expect(texto.didExceedMaxLines, isFalse, reason: e);
            final caja = MatrixUtils.transformRect(
              texto.getTransformTo(null),
              Offset.zero & texto.size,
            );
            if (anterior != null) {
              expect(anterior.right, lessThan(caja.left), reason: e);
            }
            anterior = caja;
            expect(find.bySemanticsLabel(e), findsOneWidget);
          }
          for (final destino in find.byType(InkWell).evaluate()) {
            expect(destino.size!.height, greaterThanOrEqualTo(56));
          }
          semantica.dispose();
        });
      }
    }
  }
}
