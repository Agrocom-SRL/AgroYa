import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/nucleo/marketplace/dominio/dia_bolivia.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';
import 'package:agroya/nucleo/ui/componentes/barra_inferior_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';

import '../nucleo/marketplace/ayudas_prueba.dart';

// Con el reloj real: las pantallas de ofertas calculan lo que
// falta con la hora del dispositivo, y la demo parte de esa misma hora.
DependenciasCliente _demo() => DependenciasCliente.demo(
  almacen: AlmacenDemoCliente(),
  latencia: Duration.zero,
);

void main() {
  testWidgets('el inicio es una guía de accesos', (tester) async {
    prepararTelefono(tester);
    await tester.pumpWidget(
      AppCliente(
        dependencias: _demo(),
        almacenTema: AlmacenTemaVisualMemoria(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hola, Hugo'), findsOneWidget);
    expect(find.byKey(const Key('inicio-solicitar')), findsOneWidget);
    expect(find.text('Publicar solicitud'), findsOneWidget);
    expect(find.text('Mis solicitudes'), findsOneWidget);
    expect(find.text('Mis calificaciones'), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsOneWidget);
  });

  testWidgets('publicar una solicitud en cuatro pasos la deja abierta', (
    tester,
  ) async {
    prepararTelefono(tester);
    await tester.pumpWidget(
      AppCliente(
        dependencias: _demo(),
        almacenTema: AlmacenTemaVisualMemoria(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tocar(Finder objetivo) async {
      await tester.scrollUntilVisible(
        objetivo,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(objetivo);
      await tester.pumpAndSettle();
      await tester.tap(objetivo);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('inicio-solicitar')));
    await tester.pumpAndSettle();
    const continuar = ValueKey('solicitar-continuar');
    expect(find.text('1 de 4'), findsOneWidget);

    await tocar(find.text('La Curva'));
    await tester.tap(find.byKey(continuar));
    await tester.pumpAndSettle();
    expect(find.text('2 de 4'), findsOneWidget);

    // Los obstáculos se eligen siempre, también con una propiedad guardada.
    await tocar(find.byKey(const ValueKey('opcion-TipoTerreno.limpio')));
    await tocar(find.byKey(const ValueKey('opcion-Insecticida')));
    await tester.tap(find.byKey(continuar));
    await tester.pumpAndSettle();
    expect(find.text('3 de 4'), findsOneWidget);

    // La fecha se elige en tres cuadros; el del día abre su hoja.
    // Pasado mañana: a fin de mes o de año cae fuera del mes abierto, y la
    // hoja del día solo lista ese, así que antes se cambian año y mes.
    final hoy = DiaBolivia.de(DateTime.now());
    final fecha = DateTime(hoy.year, hoy.month, hoy.day + 2);
    Future<void> elegir(String cuadro, String opcion) async {
      await tocar(find.byKey(ValueKey('publicar-fecha-cuadro-$cuadro')));
      final celda = find.byKey(ValueKey(opcion));
      await tester.ensureVisible(celda);
      await tester.pumpAndSettle();
      await tester.tap(celda);
      await tester.pumpAndSettle();
    }

    if (fecha.year != hoy.year) {
      await elegir('anio', 'calendario-anio-${fecha.year}');
    }
    if (fecha.month != hoy.month) {
      await elegir('mes', 'calendario-mes-${fecha.year}-${fecha.month}');
    }
    await elegir('dia', 'fecha-2');
    await tester.tap(find.byKey(continuar));
    await tester.pumpAndSettle();
    expect(find.text('4 de 4'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('solicitar-precio')),
      '120',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('10.260', findRichText: true), findsWidgets);
    await tester.tap(find.byKey(continuar));
    await tester.pumpAndSettle();
    expect(find.text('Tu solicitud está publicada'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('publicar-ver-solicitud')));
    await tester.pumpAndSettle();

    // Abre el detalle de la solicitud, abierta y todavía sin ofertas.
    expect(find.text('Buscando operador'), findsWidgets);
    expect(find.text('Tu precio'), findsOneWidget);
    expect(find.byKey(const ValueKey('precio-propuesto')), findsOneWidget);
    expect(find.text('La Curva'), findsWidgets);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Hugo'), findsOneWidget);
  });

  testWidgets(
    'comparar las ofertas y elegir un operador lleva al detalle del trabajo',
    (tester) async {
      prepararTelefono(tester);
      await tester.pumpWidget(
        AppCliente(
          dependencias: _demo(),
          almacenTema: AlmacenTemaVisualMemoria(),
        ),
      );
      await tester.pumpAndSettle();

      // El detalle de la solicitud ya no está en el inicio: se llega por la
      // pestaña Solicitudes.
      await tester.tap(find.text('Solicitudes').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Soya Norte').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Ver 3 ofertas'),
        200,
      );
      await tester.tap(find.textContaining('Ver 3 ofertas'));
      await tester.pumpAndSettle();
      expect(find.text('Ofertas'), findsWidgets);
      // La primera oferta (la recomendada) va desplegada con sus acciones.
      expect(find.text('3 ofertas'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('aceptar-of-4101-a')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('aceptar-of-4101-a')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Las demás ofertas se cierran'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('confirmar-aceptar')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('trabajo-terminado')), findsNothing);
      expect(find.byKey(const ValueKey('trabajo-contacto')), findsOneWidget);
      expect(find.byKey(const ValueKey('trabajo-chat')), findsOneWidget);
    },
  );

  testWidgets('en iPad la navegación pasa a riel lateral', (tester) async {
    prepararIpad(tester);
    await tester.pumpWidget(
      AppCliente(
        dependencias: _demo(),
        almacenTema: AlmacenTemaVisualMemoria(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsNothing);
  });

  testWidgets(
    'las pestañas Solicitudes, Propiedades y Perfil cargan sus datos',
    (tester) async {
      prepararTelefono(tester);
      await tester.pumpWidget(
        AppCliente(
          dependencias: _demo(),
          almacenTema: AlmacenTemaVisualMemoria(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solicitudes').last);
      await tester.pumpAndSettle();
      expect(find.text('Mis solicitudes'), findsOneWidget);
      await tester.tap(find.text('Propiedades').last);
      await tester.pumpAndSettle();
      expect(find.text('La Curva'), findsOneWidget);
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      expect(find.text('Hugo Antelo Suárez'), findsOneWidget);
      // El perfil ya no lista los lotes (viven en su pestaña); sí las secciones.
      await tester.scrollUntilVisible(
        find.text('Mi cuenta'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Mi cuenta'), findsOneWidget);
      expect(find.text('Mis lotes'), findsNothing);
    },
  );

  testWidgets('el perfil cambia el tema y lo guarda', (tester) async {
    prepararTelefono(tester);
    final almacen = AlmacenTemaVisualMemoria();
    await tester.pumpWidget(
      AppCliente(dependencias: _demo(), almacenTema: almacen),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('perfil-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apariencia'));
    await tester.pumpAndSettle();
    final campo = find.text('Oscuro');
    await tester.ensureVisible(campo);
    await tester.pumpAndSettle();
    await tester.tap(campo);
    await tester.pumpAndSettle();
    expect(almacen.modo, ModoVisualCampo.oscuro);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(app.theme?.scaffoldBackgroundColor, PaletaCampo.oscuro.fondo);
  });
}
