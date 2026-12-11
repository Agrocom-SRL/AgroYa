// Solicitudes del mismo terreno comparten centro: el mapa del operador las
// agrupa en un pin con contador y la hoja las lista todas.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SolicitudAbierta _s(int id, GeoPunto? centro) => SolicitudAbierta(
  id: id,
  centro: centro,
  lugar: 'La Franciscana',
  hectareas: Decimal.fromInt(10),
  precioHaPropuesto: Decimal.fromInt(100 + id),
  ofertasVigentes: 0,
);

void main() {
  const franciscana = GeoPunto(-17.7833, -63.1821);

  group('agruparPorUbicacion', () {
    test('mismo centro: un solo grupo con todas', () {
      final g = agruparPorUbicacion([
        _s(1, franciscana),
        _s(2, franciscana),
        _s(3, franciscana),
      ]);
      expect(g, hasLength(1));
      expect(g.single.map((s) => s.id), [1, 2, 3]);
    });

    test('centros cercanos (unos metros) se agrupan', () {
      final g = agruparPorUbicacion([
        _s(1, franciscana),
        _s(2, const GeoPunto(-17.78335, -63.18215)),
      ]);
      expect(g, hasLength(1));
    });

    test('centros distintos no se agrupan y ninguna se pierde', () {
      final g = agruparPorUbicacion([
        _s(1, franciscana),
        _s(2, const GeoPunto(-17.7900, -63.1821)),
        _s(3, const GeoPunto(-17.7833, -63.2000)),
      ]);
      expect(g, hasLength(3));
      expect(g.expand((x) => x).map((s) => s.id), [1, 2, 3]);
    });

    test('las que no tienen ubicación no entran', () {
      expect(agruparPorUbicacion([_s(1, null)]), isEmpty);
    });
  });

  testWidgets('la hoja del grupo lista todas y entrega la elegida', (
    tester,
  ) async {
    SolicitudAbierta? elegida;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        home: Scaffold(
          body: ListaSolicitudesDelLugar(
            solicitudes: [_s(1, franciscana), _s(2, franciscana)],
            ahora: DateTime(2026, 12, 10),
            alElegir: (s) => elegida = s,
          ),
        ),
      ),
    );
    expect(find.text('2 solicitudes en este lugar'), findsOneWidget);
    expect(find.byType(TarjetaSolicitudAbierta), findsNWidgets(2));
    await tester.tap(find.byType(TarjetaSolicitudAbierta).last);
    expect(elegida?.id, 2);
  });
}
