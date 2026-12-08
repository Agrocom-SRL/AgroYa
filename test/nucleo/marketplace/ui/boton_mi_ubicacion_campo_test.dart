import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/permisos_servicio.dart';
import 'package:agroya/nucleo/permisos/ubicacion_puntual.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

const _boton = ValueKey('mapa-mi-ubicacion');

class _Prueba {
  _Prueba(this.permisos, this.ubicacion);

  final PermisosServicioFalso permisos;
  final UbicacionPuntualFalsa ubicacion;
  MapaControladoCampo? ambito;
  final ubicados = <GeoPunto>[];
}

Future<_Prueba> _montar(
  WidgetTester tester, {
  EstadoPermiso inicial = EstadoPermiso.concedido,
  EstadoPermiso alSolicitar = EstadoPermiso.concedido,
  LecturaUbicacion lectura = const UbicacionLeida(-17.78, -63.18),
  double lado = 48,
}) async {
  final p = _Prueba(
    PermisosServicioFalso(inicial: inicial, alSolicitar: alSolicitar),
    UbicacionPuntualFalsa(lectura),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: AmbitoMapaCampo(
          child: Builder(
            builder: (context) {
              p.ambito = AmbitoMapaCampo.de(context);
              return Stack(
                children: [
                  const Positioned.fill(
                    child: MapaPuntosCampo(puntos: [], etiqueta: 'Mapa'),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: BotonMiUbicacionCampo(
                      lado: lado,
                      permisos: p.permisos,
                      ubicacion: p.ubicacion,
                      alUbicar: p.ubicados.add,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return p;
}

Future<void> _tocar(WidgetTester tester) async {
  await tester.tap(find.byKey(_boton));
  await tester.pumpAndSettle();
}

Finder _icono(IconData icono) =>
    find.descendant(of: find.byKey(_boton), matching: find.byIcon(icono));

void main() {
  testWidgets('con permiso: centra el mapa y dibuja el punto, sin pedir ni '
      'explicar', (tester) async {
    final p = await _montar(tester);
    expect(_icono(Icons.my_location_rounded), findsOneWidget);
    expect(find.byType(CircleLayer), findsNothing);

    await _tocar(tester);

    expect(p.permisos.solicitados, isEmpty);
    expect(find.byKey(const Key('permiso-motivo')), findsNothing);
    expect(p.ubicacion.lecturas, 1);
    expect(p.ambito!.miUbicacion.value, const GeoPunto(-17.78, -63.18));
    expect(p.ubicados, [const GeoPunto(-17.78, -63.18)]);
    expect(find.byType(CircleLayer), findsOneWidget);
    expect(_icono(Icons.my_location_rounded), findsOneWidget);
  });

  testWidgets('el lector lee el botón con su estado en un solo nodo', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    await _tocar(tester);
    final datos = tester.getSemantics(find.byKey(_boton)).getSemanticsData();
    expect(datos.tooltip, 'Usar mi ubicación');
    expect(datos.value, 'Mapa centrado en tu ubicación');
    expect(datos.flagsCollection.isButton, isTrue);
    semantica.dispose();
  });

  testWidgets('sin preguntar: explica el motivo antes del aviso del sistema '
      'y, al continuar, centra', (tester) async {
    final p = await _montar(tester, inicial: EstadoPermiso.denegado);
    await tester.tap(find.byKey(_boton));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permiso-motivo')), findsOneWidget);
    expect(p.permisos.solicitados, isEmpty);
    await tester.tap(find.byKey(const Key('permiso-continuar')));
    await tester.pumpAndSettle();

    expect(p.permisos.solicitados, [PermisoApp.ubicacion]);
    expect(p.ubicados, hasLength(1));
  });

  testWidgets('«Ahora no»: no pide al sistema, no lee y el botón queda igual', (
    tester,
  ) async {
    final p = await _montar(tester, inicial: EstadoPermiso.denegado);
    await _tocar(tester);
    await tester.tap(find.byKey(const Key('permiso-ahora-no')));
    await tester.pumpAndSettle();

    expect(p.permisos.solicitados, isEmpty);
    expect(p.ubicacion.lecturas, 0);
    expect(_icono(Icons.my_location_rounded), findsOneWidget);
  });

  testWidgets('denegado: dice que el mapa sigue funcionando y no lee', (
    tester,
  ) async {
    final p = await _montar(
      tester,
      inicial: EstadoPermiso.denegado,
      alSolicitar: EstadoPermiso.denegado,
    );
    await _tocar(tester);
    await tester.tap(find.byKey(const Key('permiso-continuar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('permiso-denegado')), findsOneWidget);
    expect(find.byKey(const Key('permiso-abrir-ajustes')), findsNothing);
    expect(p.ubicacion.lecturas, 0);
    expect(p.ambito!.miUbicacion.value, isNull);
  });

  testWidgets('denegado para siempre: ofrece los ajustes y tacha la mira', (
    tester,
  ) async {
    final p = await _montar(tester, inicial: EstadoPermiso.denegadoParaSiempre);
    await _tocar(tester);

    expect(find.byKey(const Key('permiso-abrir-ajustes')), findsOneWidget);
    await tester.tap(find.byKey(const Key('permiso-abrir-ajustes')));
    await tester.pumpAndSettle();

    expect(p.permisos.ajustesAbiertos, 1);
    expect(p.permisos.solicitados, isEmpty);
    expect(p.ubicacion.lecturas, 0);
    expect(_icono(Icons.location_disabled_rounded), findsOneWidget);
  });

  testWidgets('ubicación del teléfono apagada: ofrece activarla en los '
      'ajustes', (tester) async {
    final p = await _montar(tester, lectura: const UbicacionServicioApagado());
    await _tocar(tester);

    expect(find.byKey(const Key('ubicacion-apagada')), findsOneWidget);
    expect(find.text('La ubicación del teléfono está apagada'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ubicacion-apagada-activar')));
    await tester.pumpAndSettle();

    expect(p.ubicacion.ajustesAbiertos, 1);
    expect(p.ambito!.miUbicacion.value, isNull);
    expect(_icono(Icons.location_disabled_rounded), findsOneWidget);
  });

  testWidgets('sin lectura: avisa y el mapa queda donde estaba', (
    tester,
  ) async {
    final p = await _montar(tester, lectura: const UbicacionSinLectura());
    await _tocar(tester);

    expect(find.textContaining('No pudimos leer tu ubicación'), findsOneWidget);
    expect(p.ambito!.miUbicacion.value, isNull);
    expect(p.ubicados, isEmpty);
  });

  testWidgets('tiene etiqueta y responde en el lado pedido (56 con '
      'guantes)', (tester) async {
    await _montar(tester, lado: 56);
    expect(find.byTooltip('Usar mi ubicación'), findsOneWidget);
    expect(tester.getSize(find.byKey(_boton)), const Size.square(56));
  });

  test('la ubicación aproximada cuenta como concedida', () {
    expect(
      PermisosServicioReal.conAproximada(
        EstadoPermiso.denegado,
        aproximadaConcedida: true,
      ),
      EstadoPermiso.concedido,
    );
    expect(
      PermisosServicioReal.conAproximada(
        EstadoPermiso.denegadoParaSiempre,
        aproximadaConcedida: false,
      ),
      EstadoPermiso.denegadoParaSiempre,
    );
    expect(
      PermisosServicioReal.conAproximada(
        EstadoPermiso.denegado,
        aproximadaConcedida: false,
      ),
      EstadoPermiso.denegado,
    );
  });
}
