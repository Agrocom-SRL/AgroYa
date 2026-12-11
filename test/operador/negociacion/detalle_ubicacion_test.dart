// Detalle de la solicitud abierta del operador: la ubicación se ve antes de
// ofertar. Con coordenadas, el mapa (bajo `flutter test`, «Mapa no
// disponible») y el botón de pantalla completa; sin coordenadas, ni mapa ni
// botón, pero sí el texto de ubicación.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _MercadoFijo extends Fake implements MercadoRepositorio {
  _MercadoFijo(this.solicitud, [SolicitudAbierta? completo])
    : completo = completo ?? solicitud;
  final SolicitudAbierta solicitud;
  final SolicitudAbierta completo;

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async => completo;
}

SolicitudAbierta _solicitud({GeoPunto? centro, Lote? terreno}) =>
    SolicitudAbierta(
      terreno: terreno,
      id: 7,
      hectareas: Decimal.fromInt(40),
      precioHaPropuesto: Decimal.fromInt(100),
      ofertasVigentes: 0,
      centro: centro,
      lugar: 'Ñuflo de Chávez, Santa Cruz',
      cultivo: 'Soya',
      observaciones: 'Línea eléctrica al sur',
      referenciasAcceso: 'Camino de tierra desde la ruta 4',
    );

Future<void> _abrir(
  WidgetTester tester,
  SolicitudAbierta s, {
  SolicitudAbierta? completo,
}) async {
  tester.view.physicalSize = const Size(824, 1830);
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    RepositoryProvider<MercadoRepositorio>.value(
      value: _MercadoFijo(s, completo),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(),
        home: SolicitudDetallePantalla(
          solicitud: s,
          reloj: () => DateTime(2026, 11, 20),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('con coordenadas, el mapa y «ampliar» se ven sin ofertar', (
    tester,
  ) async {
    await _abrir(tester, _solicitud(centro: const GeoPunto(-17.78, -63.18)));
    expect(find.text('Mapa no disponible'), findsOneWidget);
    expect(find.byKey(const ValueKey('mapa-expandir')), findsOneWidget);
    expect(find.textContaining('Ñuflo de Chávez'), findsWidgets);
  });

  testWidgets('sin coordenadas no hay mapa y queda el texto de ubicación', (
    tester,
  ) async {
    await _abrir(tester, _solicitud());
    expect(find.text('Mapa no disponible'), findsNothing);
    expect(find.byKey(const ValueKey('mapa-expandir')), findsNothing);
    expect(find.textContaining('Ñuflo de Chávez'), findsWidgets);
  });

  testWidgets('accesos y observaciones se leen antes de ofertar', (
    tester,
  ) async {
    await _abrir(tester, _solicitud(centro: const GeoPunto(-17.78, -63.18)));
    await tester.scrollUntilVisible(
      find.text('Línea eléctrica al sur'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Línea eléctrica al sur'), findsOneWidget);
    expect(find.text('Camino de tierra desde la ruta 4'), findsOneWidget);
  });

  testWidgets('con el detalle, el nombre de la propiedad se ve destacado', (
    tester,
  ) async {
    final lista = _solicitud(centro: const GeoPunto(-17.78, -63.18));
    final terreno = Lote(
      id: 't1',
      nombre: 'Hacienda El Triunfo',
      ubicacion: 'Ñuflo de Chávez',
      cultivo: 'Soya',
      hectareas: Decimal.fromInt(40),
      poligono: const [GeoPunto(-17.78, -63.18)],
    );
    await _abrir(tester, lista, completo: _solicitud(terreno: terreno));
    expect(find.text('Hacienda El Triunfo'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('detalle-propiedad-esqueleto')),
      findsNothing,
    );
    expect(find.text('Abrir en Google Maps'), findsOneWidget);
  });

  testWidgets('mientras carga el detalle hay esqueleto, no «Terreno»', (
    tester,
  ) async {
    final lista = _solicitud(centro: const GeoPunto(-17.78, -63.18));
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      RepositoryProvider<MercadoRepositorio>.value(
        value: _MercadoFijo(lista),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(),
          home: SolicitudDetallePantalla(
            solicitud: lista,
            reloj: () => DateTime(2026, 11, 20),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('detalle-propiedad-esqueleto')),
      findsOneWidget,
    );
    expect(find.text('Terreno'), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });
}
