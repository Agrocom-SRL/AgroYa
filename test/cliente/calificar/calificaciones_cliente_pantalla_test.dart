// La pantalla de calificaciones en el flavor cliente: muestra las reseñas
// que dejaron los operadores (ADR 0051 de `agrocom-api`) con el mismo
// componente que el operador, y orienta cuando todavía no hay ninguna.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/calificaciones_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  home: MediaQuery(
    data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
    child: home,
  ),
);

void main() {
  testWidgets('sin calificaciones: «Todavía no tienes calificaciones»', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        const CalificacionesPantalla(
          resumen: ResumenCalificaciones(promedio: 0, total: 0, recientes: []),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Todavía no tienes calificaciones'), findsOneWidget);
    expect(find.byType(ResenaCalificacionCampo), findsNothing);
  });

  testWidgets('con reseñas: cada operador con su comentario, sin aviso de '
      'comentarios privados', (t) async {
    await t.pumpWidget(
      _app(
        CalificacionesPantalla(
          reloj: () => DateTime(2026, 11, 30),
          resumen: ResumenCalificaciones(
            promedio: 4.5,
            total: 2,
            porPuntaje: const {5: 1, 4: 1},
            recientes: [
              CalificacionRecibida(
                servicioId: 's2',
                autor: 'Fumigaciones Pampa Verde',
                puntaje: 5,
                fecha: DateTime(2026, 11, 25),
                comentario: 'Lote bien señalizado.',
              ),
              CalificacionRecibida(
                servicioId: 's1',
                autor: 'Rodrigo Sandoval',
                puntaje: 4,
                fecha: DateTime(2026, 11, 10),
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('4,5'), findsOneWidget);
    expect(find.byType(ResenaCalificacionCampo), findsNWidgets(2));
    expect(find.text('Fumigaciones Pampa Verde'), findsOneWidget);
    expect(find.text('Lote bien señalizado.'), findsOneWidget);
    expect(find.text('Rodrigo Sandoval'), findsOneWidget);
    expect(find.textContaining('privados'), findsNothing);
  });
}
