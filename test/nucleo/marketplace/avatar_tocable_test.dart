// El avatar del saludo abre el perfil: se toca con efecto, con el área de
// cada app y con su etiqueta para el lector de pantalla.

import 'package:agroya/nucleo/marketplace/ui/avatar_aleatorio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final lado in <double>[48, 56]) {
    testWidgets('área de $lado, con efecto y etiqueta', (tester) async {
      final semantica = tester.ensureSemantics();
      var toques = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: Center(
            child: AvatarCuenta(
              cuentaId: null,
              iniciales: 'H',
              etiqueta: 'Abrir mi perfil',
              ladoTocable: lado,
              alTocar: () => toques++,
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(InkWell)), Size.square(lado));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Abrir mi perfil')),
        matchesSemantics(
          label: 'Abrir mi perfil',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byType(InkWell));
      expect(toques, 1);
      semantica.dispose();
    });
  }
}
