// El operador con el que el cliente negociaba ya no está disponible (ADR
// 0070): la oferta retirada, el aviso y el `409`, sin decir nunca el motivo.

import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_demo.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_pantalla.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _YaNoPuede extends OfertasDemo {
  _YaNoPuede(super.almacen) : super(latencia: Duration.zero);

  @override
  Future<void> aceptar(String ofertaId) async => throw const OperacionRechazada(
    'x',
    codigo: 409,
    motivo: 'otra_parte_no_disponible',
  );
}

AlmacenDemoCliente _almacen() => AlmacenDemoCliente(
  datos: DatosDemo(reloj: () => ahoraDePrueba),
  conOperadorNoDisponible: true,
);

void main() {
  setUpAll(cargarFuentes);

  final l10n = lookupAppLocalizations(const Locale('es'));

  Widget ofertas() =>
      OfertasPantalla(solicitudId: '4101', reloj: () => ahoraDePrueba);

  test('los textos del cliente no hablan de otro trabajo ni otro trato', () {
    for (final texto in [
      l10n.clienteOperadorNoDisponible,
      l10n.clienteOperadorNoDisponibleElige,
    ]) {
      expect(texto, startsWith('Este operador ya no está disponible'));
      expect(texto, isNot(matches(RegExp('trabajo|trato|cerr'))));
    }
  });

  test('sin no_disponible la oferta es como antes', () {
    final j = {'id': 1, 'solicitud_id': 2, 'estado': 'retirada'};
    expect(MapeoSolicitud.oferta(j).noDisponible, isFalse);
    expect(
      MapeoSolicitud.oferta({...j, 'no_disponible': true}).noDisponible,
      isTrue,
    );
  });

  test('el aviso operador_no_disponible se reconoce', () {
    final aviso = Aviso.deJson({
      'id': 1,
      'tipo': 'operador_no_disponible',
      'recurso_tipo': 'solicitud',
      'recurso_id': 4101,
      'creada_en': '2026-11-23T09:00:00Z',
    })!;
    expect(aviso.esOperadorNoDisponible, isTrue);
    expect(aviso.categoria, CategoriaAviso.ofertasRecibidas);
  });

  testWidgets('el 409 lo dice y deja las demás ofertas', (tester) async {
    final almacen = _almacen();
    await montar(
      tester,
      pantalla: ofertas(),
      dependencias: dependenciasDePrueba(almacen, ofertas: _YaNoPuede(almacen)),
      variante: const Variante(ModoVisualCampo.claro, Variante.compacto, 1),
      flavor: Flavor.cliente,
    );
    await asentar(tester);
    final boton = find.byWidgetPredicate(
      (w) => '${w.key}'.startsWith("[<'aceptar-"),
    );
    await tester.scrollUntilVisible(
      boton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(boton.first), alignment: 0.5);
    await tester.pump();
    await tester.tap(boton.first);
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('confirmar-aceptar')));
    await asentar(tester);
    expect(find.text(l10n.clienteOperadorNoDisponibleElige), findsOneWidget);
    expect(find.text(l10n.tratoNoDisponible), findsNothing);
  });

  for (final (modo, tamano, escala) in [
    (ModoVisualCampo.claro, Variante.compacto, 1.0),
    (ModoVisualCampo.claro, Variante.amplio, 1.0),
    (ModoVisualCampo.oscuro, Variante.compacto, 1.0),
    (ModoVisualCampo.oscuro, Variante.amplio, 1.0),
    (ModoVisualCampo.claro, Variante.compacto, 2.0),
  ]) {
    final variante = Variante(modo, tamano, escala);
    testWidgets('operador no disponible ${variante.sufijo}', (tester) async {
      await montar(
        tester,
        pantalla: ofertas(),
        dependencias: dependenciasDePrueba(_almacen()),
        variante: variante,
        flavor: Flavor.cliente,
      );
      await asentar(tester);
      final texto = find.text(l10n.clienteOperadorNoDisponible);
      await tester.scrollUntilVisible(
        texto,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(texto), alignment: 0.7);
      await asentar(tester);
      expect(tester.takeException(), isNull);
      if (!saltarGolden) {
        await precargarFotos(tester);
        await esperarGolden(
          tester,
          'operador_no_disponible_${variante.sufijo}.png',
        );
      }
    });
  }
}
