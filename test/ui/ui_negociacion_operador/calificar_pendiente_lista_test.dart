// «Mis trabajos» del operador: un trabajo terminado que el servidor deja
// calificar (`puede_calificar_cliente`) muestra «Calificar» en su tarjeta; el
// resto de la tarjeta abre el trabajo sin saltar a la calificación.

import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _SinCalificarPendiente extends ContratosDemo {
  _SinCalificarPendiente() : super(reloj: relojFijo);

  @override
  Future<List<Contrato>> listar() async => [
    for (final c in await super.listar())
      c.estado == EstadoContrato.finalizado
          ? Contrato(
              id: c.id,
              estado: c.estado,
              hectareas: c.hectareas,
              cultivo: c.cultivo,
              terreno: c.terreno,
              precioHaAcordado: c.precioHaAcordado,
            )
          : c,
  ];
}

void main() {
  setUpAll(cargarFuentes);

  Future<void> abrir(
    WidgetTester tester, {
    ContratosDemo? repo,
    double escala = 1.0,
  }) async {
    final entorno = EntornoNegociacion(contratos: repo);
    await montar(
      tester,
      const ContratosPantalla(),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
      escala: escala,
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> asentar(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('el terminado que se puede calificar lleva «Calificar» y solo '
      'ese', (tester) async {
    await abrir(tester);
    expect(find.byKey(const ValueKey('tarjeta-calificar')), findsOneWidget);
    expect(find.text('Calificar'), findsOneWidget);
    final alto = tester
        .getSize(find.byKey(const ValueKey('tarjeta-calificar')))
        .height;
    expect(alto, greaterThanOrEqualTo(56));
  });

  testWidgets('«Calificar» abre la calificación del cliente', (tester) async {
    await abrir(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('tarjeta-calificar')));
    await tester.tap(find.byKey(const ValueKey('tarjeta-calificar')));
    await asentar(tester);
    expect(find.byType(CalificarClientePantalla), findsOneWidget);
  });

  testWidgets('tocar el cuerpo de la tarjeta abre el trabajo sin saltar a '
      'calificar', (tester) async {
    await abrir(tester);
    final boton = find.byKey(const ValueKey('tarjeta-calificar'));
    await tester.ensureVisible(boton);
    final tarjeta = find.ancestor(
      of: boton,
      matching: find.byType(TarjetaFotoEstadoCampo),
    );
    await tester.tapAt(tester.getTopLeft(tarjeta) + const Offset(40, 24));
    await asentar(tester);
    expect(find.byType(ContratoPantalla), findsOneWidget);
    expect(find.byType(CalificarClientePantalla), findsNothing);
  });

  testWidgets('si el servidor no deja calificar, la tarjeta no ofrece '
      '«Calificar»', (tester) async {
    await abrir(tester, repo: _SinCalificarPendiente());
    expect(find.byKey(const ValueKey('tarjeta-calificar')), findsNothing);
    expect(find.text('Calificar'), findsNothing);
  });

  testWidgets('con texto al 200 % en 360×640 no se corta', (tester) async {
    tester.view.physicalSize = telefonoChico * 2;
    await abrir(tester, escala: 2.0);
    await tester.ensureVisible(find.byKey(const ValueKey('tarjeta-calificar')));
    expect(tester.takeException(), isNull);
    expect(find.text('Calificar'), findsOneWidget);
  });
}
