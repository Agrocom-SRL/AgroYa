// Toda tarjeta, cuadro y grupo de filas lleva borde de 1 px con el token
// `bordeTarjeta`, igual en las dos apps, en claro y oscuro.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/superficie_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/acceso_rapido_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/chat_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_miniatura_foto_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';

Widget _app(Flavor flavor, ModoVisualCampo modo, Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: hijo)),
  ),
);

/// ¿Hay en el árbol una forma o decoración con borde de 1 px en [color]?
bool _hayBorde(WidgetTester t, Color color) {
  var hay = false;
  void ver(BorderSide? s) {
    if (s != null && s.color == color && s.width == 1) hay = true;
  }

  for (final w in t.allWidgets) {
    if (w is Material) {
      final f = w.shape;
      if (f is RoundedRectangleBorder) ver(f.side);
    } else if (w is DecoratedBox) {
      final d = w.decoration;
      if (d is BoxDecoration && d.border is Border) {
        ver((d.border! as Border).top);
      }
    }
  }
  return hay;
}

void main() {
  for (final flavor in Flavor.values) {
    for (final modo in ModoVisualCampo.values) {
      final paleta = PaletaCampo.deModo(modo, flavor: flavor);
      group('${flavor.name} ${modo.name}', () {
        test('el borde de tarjeta se nota (>= 1,6:1 sobre superficie)', () {
          expect(
            ContrasteWcag.ratio(paleta.bordeTarjeta, paleta.superficie),
            greaterThanOrEqualTo(1.6),
          );
          expect(
            ContrasteWcag.ratio(paleta.bordeTarjeta, paleta.fondo),
            greaterThanOrEqualTo(1.6),
          );
        });

        testWidgets('el Card del tema y bordePerfil usan el mismo borde', (
          t,
        ) async {
          late BuildContext ctx;
          await t.pumpWidget(
            _app(
              flavor,
              modo,
              Builder(
                builder: (c) {
                  ctx = c;
                  return const Card(child: Text('a'));
                },
              ),
            ),
          );
          final forma =
              Theme.of(ctx).cardTheme.shape! as RoundedRectangleBorder;
          expect(forma.side.color, paleta.bordeTarjeta);
          expect(ctx.bordePerfil.color, paleta.bordeTarjeta);
          expect(ctx.bordeTarjetaCompacta.color, paleta.bordeTarjeta);
          expect(ctx.bordeTarjetaCompacta.width, 1);
        });

        final casos = <String, Widget>{
          'AccesoRapidoCampo': AccesoRapidoCampo(
            icono: Icons.map,
            etiqueta: 'Mis propiedades',
            onTap: () {},
          ),
          'TarjetaMiniaturaFotoCampo': TarjetaMiniaturaFotoCampo(
            foto: 'assets/imagenes/cultivo_generico.jpg',
            titulo: 'Campo',
            onTap: () {},
          ),
          'TarjetaFotoEstadoCampo': const TarjetaFotoEstadoCampo(
            foto: 'assets/imagenes/cultivo_generico.jpg',
            titulo: 'Soya',
          ),
          'SuperficieMarketplace': const SuperficieMarketplace(
            child: Text('x'),
          ),
          'BurbujaTextoChatCampo ajena': const BurbujaTextoChatCampo(
            texto: 'Hola',
            propio: false,
            hora: '10:32',
            etiquetaSemantica: 'Hola',
          ),
        };
        casos.forEach((nombre, widget) {
          testWidgets('$nombre lleva borde de 1 px', (t) async {
            await t.pumpWidget(_app(flavor, modo, widget));
            expect(_hayBorde(t, paleta.bordeTarjeta), isTrue);
          });
        });

        testWidgets('las tarjetas usan el radio cuadro', (t) async {
          await t.pumpWidget(
            _app(flavor, modo, const SuperficieMarketplace(child: Text('x'))),
          );
          final m = t.widget<Material>(
            find
                .descendant(
                  of: find.byType(SuperficieMarketplace),
                  matching: find.byType(Material),
                )
                .first,
          );
          final f = m.shape! as RoundedRectangleBorder;
          expect(f.borderRadius, BorderRadius.circular(RadioCampo.cuadro));
        });
      });
    }
  }
}
