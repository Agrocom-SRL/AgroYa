import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/nucleo/ui/componentes/menu_acciones_campo.dart';
import 'package:agroya/nucleo/ui/componentes/navegacion_adaptativa_campo.dart';
import 'package:agroya/operador/app/app_operador.dart';
import 'package:agroya/operador/di/dependencias_operador.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';

DependenciasOperador _dependencias() => DependenciasOperador.demo(
  proveedor: DependenciasProveedor.demo(
    AlmacenDemoProveedor(),
    negociacion: DependenciasNegociacion.demo(
      almacen: AlmacenNegociacionDemo(latencia: Duration.zero),
    ),
  ),
);

void main() {
  Future<void> montar(WidgetTester tester) async {
    prepararTelefono(tester);
    await tester.pumpWidget(AppOperadorDemo(dependencias: _dependencias()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('abre en el mapa de solicitudes abiertas', (tester) async {
    await montar(tester);
    // El inicio es el mapa: sin segmentado Lista | Mapa; la búsqueda y los
    // filtros viven en su hoja.
    expect(find.byType(MapaSolicitudes), findsOneWidget);
    expect(find.text('Lista'), findsNothing);
    expect(find.text('Buscar lugar o cultivo'), findsOneWidget);
    // «Vence hoy» vive en la franja de filtros rápidos, que se desplaza en
    // horizontal: se recorre hasta él y debe quedar visible.
    final franja = find.byKey(const ValueKey('mercado-filtros'));
    final venceHoy = find.descendant(
      of: franja,
      matching: find.text('Vence hoy'),
    );
    await tester.scrollUntilVisible(
      venceHoy,
      150,
      scrollable: find.descendant(
        of: franja,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(venceHoy);
    await tester.pump();
    expect(venceHoy.hitTestable(), findsOneWidget);
  });

  testWidgets('el avatar del saludo abre la pestaña del perfil', (
    tester,
  ) async {
    await montar(tester);
    await tester.tap(find.byKey(const ValueKey('mercado-avatar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('perfil-menu')), findsOneWidget);
  });

  testWidgets('el destino Solicitudes pinta bajo la barra de estado', (
    tester,
  ) async {
    await montar(tester);
    final destinos = tester
        .widget<NavegacionAdaptativaCampo>(
          find.byType(NavegacionAdaptativaCampo),
        )
        .destinos;
    expect(destinos.first.etiqueta, 'Solicitudes');
    expect(destinos.first.bajoBarraEstado, isTrue);
  });

  testWidgets(
    'ofertas, servicios y perfil cargan con datos; el dron se abre desde el perfil',
    (tester) async {
      await montar(tester);

      await tester.tap(find.text('Ofertas').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Mis ofertas'), findsOneWidget);
      expect(find.text('Tu turno · R4/5'), findsOneWidget);

      await tester.tap(find.text('Servicios').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Los servicios adjudicados se presentan como contratos, sin avance.
      expect(find.text('Trabajo en marcha'), findsWidgets);

      await tester.tap(find.text('Perfil').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('perfil-menu')), findsOneWidget);
      expect(find.text('Rodrigo Sandoval Justiniano'), findsOneWidget);

      // El dron y la licencia viven en el perfil.
      final dron = find.byKey(const Key('perfil-ver-drones'));
      await tester.scrollUntilVisible(
        dron,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(dron);
      await tester.pump();
      await tester.tap(dron);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Mis drones'), findsOneWidget);
      expect(find.text('DJI Agras T50'), findsOneWidget);
    },
  );

  Future<void> abrirPerfil(WidgetTester tester) async {
    await tester.tap(find.text('Perfil').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> irA(WidgetTester tester, Finder destino) async {
    await tester.scrollUntilVisible(
      destino,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(destino), alignment: 0.5);
    await tester.pump();
  }

  testWidgets(
    'el perfil abre los avisos de solicitudes; la bandeja vive en el mapa',
    (tester) async {
      await montar(tester);
      await abrirPerfil(tester);
      final avisos = find.byKey(const Key('perfil-avisos-solicitudes'));
      await irA(tester, avisos);
      expect(avisos, findsOneWidget);
      // La bandeja no se repite en el perfil: está en la campana del mapa.
      expect(find.byKey(const Key('perfil-avisos')), findsNothing);
      await tester.tap(avisos);
      await tester.pumpAndSettle();
      // La pantalla única de Notificaciones, con lo del operador debajo de
      // las categorías de la cuenta (ADR 0060, fase 5).
      expect(find.text('Recibir notificaciones'), findsOneWidget);
      await irA(tester, find.text('Nuevas solicitudes'));
      expect(find.text('Nuevas solicitudes'), findsOneWidget);
    },
  );

  testWidgets('el menú ⋮ lleva solo la configuración de la app', (
    tester,
  ) async {
    await montar(tester);
    await abrirPerfil(tester);
    await tester.tap(find.byKey(const Key('perfil-menu')));
    await tester.pumpAndSettle();
    for (final texto in ['Apariencia', 'Notificaciones', 'Acerca de AgroYa']) {
      expect(find.text(texto), findsOneWidget, reason: texto);
    }
    // Sin huella ni rostro y sin atajo a los permisos del sistema (ADR 0052).
    expect(find.text('Huella o rostro'), findsNothing);
    expect(find.text('Permisos del teléfono'), findsNothing);
    // Lo propio de la cuenta y del trabajo no está en el menú (la página de
    // abajo sí tiene «Cerrar sesión»).
    for (final texto in ['Cerrar sesión', 'Cobertura', 'Ajustes']) {
      expect(
        find.widgetWithText(PopupMenuItem<AccionMenuCampo>, texto),
        findsNothing,
        reason: texto,
      );
    }
    await tester.tap(find.text('Notificaciones'));
    // Sin `pumpAndSettle`: el mapa programa cuadros sin fin.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Recibir notificaciones'), findsOneWidget);
  });

  testWidgets('la navegación tiene los cuatro destinos del operador', (
    tester,
  ) async {
    await montar(tester);
    for (final etiqueta in ['Solicitudes', 'Ofertas', 'Servicios', 'Perfil']) {
      expect(find.text(etiqueta), findsWidgets);
    }
    expect(find.text('Drones'), findsNothing);
  });

  testWidgets('cerrar sesión está al pie del perfil y pide confirmación', (
    tester,
  ) async {
    await montar(tester);
    await abrirPerfil(tester);
    final salir = find.byKey(const Key('perfil-cerrar-sesion'));
    await irA(tester, salir);
    // Es la última fila: se sube un poco más para que no quede bajo la barra.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(salir);
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('perfil-confirmar-salida')));
    await tester.pumpAndSettle();
    // La demo vuelve al inicio: el mapa de solicitudes.
    expect(find.text('Buscar lugar o cultivo'), findsOneWidget);
  });

  testWidgets('el perfil no muestra el selector de tema (vive en el menú ⋮)', (
    tester,
  ) async {
    await montar(tester);
    await tester.tap(find.text('Perfil').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Oscuro'), findsNothing);
    expect(find.byKey(const Key('perfil-tema')), findsNothing);
  });
}
