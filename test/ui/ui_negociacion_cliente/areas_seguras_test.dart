// Las barras del sistema de Android no tapan el detalle de la solicitud ni
// los estilos de barra cambian entre temas.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/chat/presentation/chat_pantalla.dart';
import 'package:agroya/cliente/comun/presentation/fila_dato.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/barras_sistema_campo.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

import 'ayudas.dart';

void main() {
  testWidgets('cliente: el último bloque sube sobre la barra de navegación y '
      'el fondo cubre la barra de estado al desplazar', (tester) async {
    final almacen = almacenDePrueba();
    almacen.reemplazar(
      almacen.porId('4102')!.copiarCon(estado: EstadoSolicitud.cancelada),
    );
    await montar(
      tester,
      flavor: Flavor.cliente,
      pantalla: const SolicitudDetallePantalla(solicitudId: '4102'),
      dependencias: dependenciasDePrueba(almacen),
    );
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await asentar(tester);

    const scrim = ValueKey('scrim-barra-estado');
    expect(find.byKey(scrim), findsNothing);

    await tester.drag(find.byType(ListView).first, const Offset(0, -5000));
    await tester.pumpAndSettle();

    expect(find.byKey(scrim), findsOneWidget);
    expect(tester.getSize(find.byKey(scrim)).height, 32);

    final alto = tester.view.physicalSize.height;
    final ultimo = tester.getBottomLeft(find.byType(FilaDato).last).dy;
    expect(ultimo, lessThanOrEqualTo(alto - 48));
  });

  testWidgets('cliente: la lista de ofertas termina sobre la barra de '
      'navegación', (tester) async {
    await montar(
      tester,
      flavor: Flavor.cliente,
      pantalla: OfertasPantalla(
        solicitudId: '4101',
        reloj: () => ahoraDePrueba,
      ),
      dependencias: dependenciasDePrueba(almacenDePrueba()),
    );
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await asentar(tester, veces: 10);

    final lista = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    lista.position.jumpTo(lista.position.maxScrollExtent);
    await tester.pumpAndSettle();

    final alto = tester.view.physicalSize.height;
    final caja = tester.getRect(find.byType(ListView).first);
    expect(caja.bottom, closeTo(alto, 1));
    final padding =
        tester.widget<ListView>(find.byType(ListView).first).padding!
            as EdgeInsets;
    expect(padding.bottom, greaterThanOrEqualTo(48));
  });

  testWidgets('cliente: el chat con texto al 200 % deja el primer mensaje '
      'bajo el encabezado y el campo sobre la barra de navegación', (
    tester,
  ) async {
    await montar(
      tester,
      flavor: Flavor.cliente,
      pantalla: const ChatPantalla(solicitudId: '4102'),
      dependencias: dependenciasDePrueba(almacenDePrueba()),
      variante: Variante.matriz[1],
    );
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await asentar(tester, veces: 10);

    final alto = tester.view.physicalSize.height;
    final banda = tester.getRect(find.byType(CabeceraVerdeCampo));
    expect(banda.top, 0);
    // El título queda bajo la barra de estado.
    expect(
      tester.getTopLeft(find.text('Marcelo Roca Vaca')).dy,
      greaterThanOrEqualTo(32),
    );
    // Con el texto limitado la banda no pasa de la mitad de la pantalla.
    expect(banda.bottom, lessThan(alto / 2));
    // El primer mensaje empieza por debajo del borde inferior de la banda.
    final lista = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    lista.position.jumpTo(0);
    await tester.pumpAndSettle();
    final primero = find.textContaining('Empezamos por el lado oeste');
    expect(primero, findsOneWidget);
    expect(tester.getTopLeft(primero).dy, greaterThanOrEqualTo(banda.bottom));
    // El campo de escritura termina sobre la barra de navegación.
    final campo = tester.getRect(find.byType(TextField));
    expect(campo.bottom, lessThanOrEqualTo(alto - 48));
  });

  for (final flavor in Flavor.values) {
    testWidgets('$flavor: barras transparentes con iconos de contraste', (
      tester,
    ) async {
      for (final modo in ModoVisualCampo.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
            home: const BarrasSistemaCampo(child: SizedBox()),
          ),
        );
        await tester.pumpAndSettle();
        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.descendant(
            of: find.byType(BarrasSistemaCampo),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        final iconos = modo == ModoVisualCampo.oscuro
            ? Brightness.light
            : Brightness.dark;
        expect(region.value.statusBarColor, Colors.transparent);
        expect(region.value.systemNavigationBarColor, Colors.transparent);
        expect(region.value.statusBarIconBrightness, iconos);
        expect(region.value.systemNavigationBarIconBrightness, iconos);
        expect(region.value.systemNavigationBarContrastEnforced, isFalse);
      }
    });
  }
}
