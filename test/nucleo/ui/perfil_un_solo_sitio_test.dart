// Cada opción de Perfil y de la configuración vive en un solo sitio: la
// página del perfil (lo propio de la cuenta) o el menú ⋮ de su cabecera (la
// configuración de la app). Recorre los dos flavors con la demo y cuenta
// cada destino en los dos lugares.

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/nucleo/ui/ajustes/menu_configuracion_campo.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';
import 'package:agroya/operador/app/app_operador.dart';
import 'package:agroya/operador/di/dependencias_operador.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../marketplace/ayudas_prueba.dart';

/// Lo que es configuración de la app: va solo en el menú ⋮.
const _configuracion = {'Apariencia', 'Notificaciones', 'Acerca de AgroYa'};

/// Opciones quitadas del menú (ADR 0052): no vuelven ni aquí ni en el perfil.
const _quitadas = {'Huella o rostro', 'Permisos del teléfono'};

/// Lo propio de la cuenta: va solo en la página del perfil.
const _cuenta = {
  'Datos personales',
  'Teléfono',
  'Cambiar contraseña',
  'Calificaciones',
  'Eliminar mi cuenta',
  'Cerrar sesión',
};

/// Abre la pestaña Perfil en una pantalla alta (la lista se arma entera),
/// junta los títulos de sus filas y del botón de salir, y los del menú ⋮.
Future<({List<String> perfil, List<String> menu})> _recorrer(
  WidgetTester tester,
  Widget app,
) async {
  prepararTelefono(tester);
  tester.view.physicalSize = const Size(1236, 9000);
  await tester.pumpWidget(app);
  // La puerta de acceso y la primera carga de la demo.
  for (var i = 0; i < 50 && find.text('Perfil').evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.tap(find.text('Perfil').last);
  await _asentar(tester);
  final perfil = [
    for (final f in tester.widgetList<FilaAjusteCampo>(
      find.byType(FilaAjusteCampo),
    ))
      f.titulo,
  ];
  final menu = [
    for (final a
        in tester
            .widget<MenuAccionesCampo>(find.byKey(const Key('perfil-menu')))
            .acciones)
      a.texto,
  ];
  // El menú se abre y muestra lo mismo que declara.
  await tester.tap(find.byKey(const Key('perfil-menu')));
  await _asentar(tester);
  for (final texto in menu) {
    expect(find.text(texto), findsOneWidget, reason: texto);
  }
  return (perfil: perfil, menu: menu);
}

/// Sin `pumpAndSettle`: el mapa del operador programa cuadros sin fin.
Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Cierra el menú ⋮ y toca la fila: abre «Mis datos», no otra pantalla.
Future<void> _abreMisDatos(WidgetTester tester) async {
  await tester.tapAt(const Offset(4, 2900));
  await _asentar(tester);
  await tester.tap(find.byKey(const Key('perfil-mis-datos')));
  await _asentar(tester);
  expect(find.byType(MisDatosPantalla), findsOneWidget);
  expect(find.byType(VerificacionPantalla), findsNothing);
}

void _verificar(({List<String> perfil, List<String> menu}) r) {
  final todos = [...r.perfil, ...r.menu];
  final repetidos = {
    for (final t in todos)
      if (todos.where((x) => x == t).length > 1) t,
  };
  expect(repetidos, isEmpty, reason: 'Opciones en más de un sitio');
  expect(r.menu.toSet().difference(_configuracion), isEmpty);
  expect(r.perfil.toSet().intersection(_configuracion), isEmpty);
  expect(r.menu.toSet().intersection(_cuenta), isEmpty);
  expect(r.menu.toSet().intersection(_quitadas), isEmpty);
  expect(r.perfil.toSet().intersection(_quitadas), isEmpty);
  expect(r.perfil, contains('Cerrar sesión'));
  expect(r.perfil, contains('Calificaciones'));
  expect(r.menu, containsAll(['Apariencia', 'Notificaciones']));
  expect(
    r.menu.length,
    lessThanOrEqualTo(MenuConfiguracionCampo.claves.length),
  );
}

void main() {
  testWidgets('cliente: cada destino aparece una sola vez', (tester) async {
    final r = await _recorrer(
      tester,
      AppCliente(
        dependencias: DependenciasCliente.demo(
          almacen: AlmacenDemoCliente(),
          latencia: Duration.zero,
        ),
        almacenTema: AlmacenTemaVisualMemoria(),
      ),
    );
    _verificar(r);
    // El cliente demo tiene contactos de referencia.
    expect(r.perfil, contains('Contactos de referencia'));
    await _abreMisDatos(tester);
  });

  testWidgets('operador: cada destino aparece una sola vez', (tester) async {
    final r = await _recorrer(
      tester,
      AppOperadorDemo(
        dependencias: DependenciasOperador.demo(
          proveedor: DependenciasProveedor.demo(
            AlmacenDemoProveedor(),
            negociacion: DependenciasNegociacion.demo(
              almacen: AlmacenNegociacionDemo(latencia: Duration.zero),
            ),
          ),
        ),
      ),
    );
    _verificar(r);
    // Mi trabajo y luego Actividad, como en el perfil del cliente.
    expect(
      r.perfil.indexOf('Notificaciones de solicitudes'),
      lessThan(r.perfil.indexOf('Calificaciones')),
    );
    expect(
      r.perfil,
      containsAll([
        'Mis drones',
        'Disponibilidad',
        'Verificación y documentos',
        'Hectáreas',
        'Notificaciones de solicitudes',
      ]),
    );
    await _abreMisDatos(tester);
  });
}
