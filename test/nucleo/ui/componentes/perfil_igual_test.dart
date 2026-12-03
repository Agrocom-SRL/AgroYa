// El perfil se ve igual en las dos apps por construcción: borde en toda
// tarjeta, botones con el radio chico (nunca cápsula) y foco ámbar en los
// campos, en claro y oscuro.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/colores_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/fila_accion_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/pagina_perfil_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';

Widget _app(Flavor flavor, ModoVisualCampo modo, Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(
    body: TemaPerfilCampo(child: Center(child: hijo)),
  ),
);

const _combinaciones = [
  (Flavor.cliente, ModoVisualCampo.claro),
  (Flavor.cliente, ModoVisualCampo.oscuro),
  (Flavor.operador, ModoVisualCampo.claro),
  (Flavor.operador, ModoVisualCampo.oscuro),
];

void main() {
  for (final (flavor, modo) in _combinaciones) {
    group('${flavor.name} ${modo.name}', () {
      final paleta = PaletaCampo.deModo(modo, flavor: flavor);

      testWidgets('la tarjeta y el grupo de filas llevan borde y radio chico', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            flavor,
            modo,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TarjetaPaginaCampo(child: Text('a')),
                GrupoFilasCampo(
                  filas: [
                    FilaAjusteCampo(
                      icono: Icons.lock,
                      titulo: 'Fila',
                      alToque: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        final formas = tester
            .widgetList<Material>(
              find.descendant(
                of: find.byType(Center),
                matching: find.byType(Material),
              ),
            )
            .map((m) => m.shape)
            .whereType<RoundedRectangleBorder>()
            .where((s) => s.side != BorderSide.none)
            .toList();
        expect(formas, hasLength(2));
        for (final f in formas) {
          expect(f.side.color, paleta.bordeTarjeta);
          expect(f.side.width, TemaCampo.bordePagina);
          expect(f.borderRadius, BorderRadius.circular(RadioCampo.cuadro));
        }
      });

      testWidgets('los botones no son cápsula y miden el radio chico', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            flavor,
            modo,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BotonPrimarioCampo(
                  texto: 'Guardar',
                  tono: TonoBotonCampo.marca,
                  onPressed: () {},
                ),
                BotonSecundarioCampo(texto: 'Otro', onPressed: () {}),
              ],
            ),
          ),
        );
        final lleno = tester.widget<FilledButton>(find.byType(FilledButton));
        final contorno = tester.widget<OutlinedButton>(
          find.byType(OutlinedButton),
        );
        for (final estilo in [lleno.style, contorno.style]) {
          final forma = estilo!.shape!.resolve({}) as RoundedRectangleBorder;
          expect(forma.borderRadius, BorderRadius.circular(RadioCampo.cuadro));
        }
      });

      testWidgets('el foco del campo, el cursor y la selección son ámbar', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            flavor,
            modo,
            const Padding(
              padding: EdgeInsets.all(16),
              child: CampoFormularioMarketplace(etiqueta: 'Clave'),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pump();
        final campo = tester.widget<TextField>(find.byType(TextField));
        expect(campo.cursorColor, paleta.focoAmbar);
        final borde = campo.decoration!.focusedBorder! as OutlineInputBorder;
        expect(borde.borderSide.color, paleta.focoAmbar);
        final seleccion = DefaultSelectionStyle.of(
          tester.element(find.byType(TextField)),
        );
        expect(seleccion.selectionColor, isNotNull);
        final tema = Theme.of(tester.element(find.byType(TextField)));
        expect(tema.textSelectionTheme.selectionHandleColor, paleta.focoAmbar);
        expect(tema.textSelectionTheme.selectionColor, paleta.seleccionAmbar);
      });

      test('la hora en ámbar llega a 4,5:1 sobre su cuadro', () {
        expect(
          ContrasteWcag.ratio(paleta.alerta, paleta.ambarContenedor),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        );
      });

      test('el ámbar del foco llega a 3:1 sobre fondo y superficie', () {
        for (final base in [paleta.fondo, paleta.superficie]) {
          expect(
            ContrasteWcag.ratio(paleta.focoAmbar, base),
            greaterThanOrEqualTo(3),
          );
        }
      });
    });
  }

  test('en claro el foco usa el ámbar oscuro y en oscuro el ámbar vivo', () {
    expect(PaletaCampo.claroCliente.focoAmbar, ColoresCampo.ambarFocoClaro);
    expect(PaletaCampo.oscuro.focoAmbar, ColoresCampo.acentoAmbar);
  });
}
