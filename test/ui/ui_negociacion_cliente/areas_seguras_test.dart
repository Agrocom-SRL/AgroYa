// Las barras del sistema de Android no tapan el detalle de la solicitud ni
// los estilos de barra cambian entre temas.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_pantalla.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/splash_pantalla.dart';
import 'package:agroya/cliente/calificar/domain/calificacion_repositorio.dart';
import 'package:agroya/cliente/calificar/domain/fuente_proveedor.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_pagina.dart';
import 'package:agroya/cliente/chat/presentation/chat_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/solicitar/presentation/confirmacion_publicada.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

/// Ningún texto ni control empieza sobre la barra de estado (32) ni termina
/// bajo la barra de navegación (48). Las fotos a sangre no se cuentan.
void _afirmarAreasSeguras(WidgetTester tester) {
  final alto = tester.view.physicalSize.height;
  final candidatos = [
    ...find.byType(Text).evaluate(),
    ...find.byWidgetPredicate((w) => w is ButtonStyleButton).evaluate(),
    ...find.byType(TextField).evaluate(),
  ];
  expect(candidatos, isNotEmpty);
  for (final e in candidatos) {
    final r = tester.getRect(find.byElementPredicate((x) => x == e));
    if (r.height == 0) continue;
    // Lo que un desplazable recorta se alcanza al desplazar: no cuenta.
    final desplazable = e.findAncestorStateOfType<ScrollableState>();
    if (desplazable != null) {
      final vista = tester
          .getRect(find.byWidget(desplazable.widget))
          .inflate(0.5);
      if (!vista.contains(r.topLeft) || !vista.contains(r.bottomRight)) {
        continue;
      }
    }
    expect(
      r.top,
      greaterThanOrEqualTo(32),
      reason: '${e.widget} sobre la barra de estado',
    );
    expect(
      r.bottom,
      lessThanOrEqualTo(alto - 48),
      reason: '${e.widget} bajo la barra de navegación',
    );
  }
}

void _conBarras(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 48);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

void main() {
  for (final v in [Variante.matriz[1], Variante.matriz[2]]) {
    testWidgets(
      'cliente: la alarma de oferta respeta las barras (${v.sufijo})',
      (tester) async {
        await montar(
          tester,
          flavor: Flavor.cliente,
          variante: v,
          pantalla: AlarmaOfertaPantalla(
            alerta: AlertaCliente(
              Aviso(
                id: 1,
                tipo: 'oferta_aceptada',
                titulo: 'Un operador aceptó tu solicitud',
                recursoTipo: 'solicitud',
                recursoId: 4101,
                leida: false,
                creadaEn: ahoraDePrueba,
              ),
              pantallaCompleta: true,
            ),
            alResponder: (_) {},
          ),
          dependencias: dependenciasDePrueba(almacenDePrueba()),
        );
        _conBarras(tester);
        await asentar(tester);
        _afirmarAreasSeguras(tester);
      },
    );

    testWidgets('cliente: calificar respeta las barras (${v.sufijo})', (
      tester,
    ) async {
      final almacen = almacenDePrueba();
      final deps = dependenciasDePrueba(almacen);
      await montar(
        tester,
        flavor: Flavor.cliente,
        variante: v,
        pantalla: Builder(
          builder: (c) => CalificarPagina(
            fuente: FuenteProveedor(c.read<CalificacionRepositorio>(), '4102'),
            titulo: 'Calificar al operador',
          ),
        ),
        dependencias: deps,
      );
      _conBarras(tester);
      await asentar(tester);
      _afirmarAreasSeguras(tester);
    });

    testWidgets(
      'cliente: «solicitud publicada» respeta las barras (${v.sufijo})',
      (tester) async {
        final almacen = almacenDePrueba();
        await montar(
          tester,
          flavor: Flavor.cliente,
          variante: v,
          pantalla: ConfirmacionPublicada(
            solicitud: almacen.porId('4101')!,
            alVerSolicitud: () {},
            alVolverAlInicio: () {},
          ),
          dependencias: dependenciasDePrueba(almacen),
        );
        _conBarras(tester);
        await asentar(tester);
        _afirmarAreasSeguras(tester);
      },
    );

    testWidgets('cliente: la portada respeta las barras (${v.sufijo})', (
      tester,
    ) async {
      await montar(
        tester,
        flavor: Flavor.cliente,
        variante: v,
        pantalla: OnboardingPantalla(
          contenido: contenidoOnboardingCliente,
          marcarVisto: () async {},
          alTerminar: () {},
          alComenzar: () {},
        ),
        dependencias: dependenciasDePrueba(almacenDePrueba()),
      );
      _conBarras(tester);
      await asentar(tester);
      _afirmarAreasSeguras(tester);
    });

    testWidgets('cliente: la splash respeta las barras (${v.sufijo})', (
      tester,
    ) async {
      await montar(
        tester,
        flavor: Flavor.cliente,
        variante: v,
        pantalla: SplashPantalla(rol: RolApp.cliente, alTerminar: () {}),
        dependencias: dependenciasDePrueba(almacenDePrueba()),
      );
      _conBarras(tester);
      await tester.pump(
        SplashPantalla.duracion + const Duration(milliseconds: 100),
      );
      _afirmarAreasSeguras(tester);
    });
  }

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
      pantalla: const ChatConOperadorPantalla(solicitudId: '4102'),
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
    // El recorte del texto del encabezado lo deja bajo el 42 % (sin él,
    // ocupaba cerca del 57 %).
    expect(banda.height, lessThan(alto * 0.42));
    // El primer mensaje empieza por debajo del borde inferior de la banda.
    final lista = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    // La lista va al revés (lo último junto al redactor): el principio del
    // chat está al final del desplazamiento.
    lista.position.jumpTo(lista.position.maxScrollExtent);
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
