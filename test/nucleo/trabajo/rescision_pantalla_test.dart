import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_trabajo.dart';

void main() {
  setUpAll(cargarFuentesTrabajo);

  Future<void> escribirMotivo(WidgetTester tester, String texto) async {
    await tester.enterText(
      find.byKey(const ValueKey('motivo-rescision')),
      texto,
    );
    await tester.pump();
  }

  Future<void> confirmar(WidgetTester tester) async {
    final boton = find.byKey(const ValueKey('confirmar-rescindir'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await asentar(tester);
  }

  testWidgets('muestra la consecuencia del servidor y exige el motivo', (
    tester,
  ) async {
    final repo = TrabajoDemo();
    await montarTrabajo(tester, repo);
    expect(find.byKey(const ValueKey('tarjeta-consecuencia')), findsOneWidget);
    expect(find.text('Tramo: cercana al inicio'), findsOneWidget);
    expect(find.byKey(const ValueKey('consecuencia-promedio')), findsOneWidget);
    final boton = find.byKey(const ValueKey('confirmar-rescindir'));
    expect(tester.widget<FilledButton>(boton).onPressed, isNull);

    await escribirMotivo(tester, 'corto');
    expect(find.text('Escribe al menos 10 caracteres.'), findsOneWidget);
    expect(tester.widget<FilledButton>(boton).onPressed, isNull);

    await escribirMotivo(tester, 'Ya no hace falta el servicio');
    expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);
    await confirmar(tester);
    expect(repo.rescisiones.single.motivo, 'Ya no hace falta el servicio');
    expect(find.byKey(const ValueKey('rescision-hecha')), findsOneWidget);
  });

  testWidgets('prioridad_baja no se anuncia: los puntos van al historial', (
    tester,
  ) async {
    await montarTrabajo(tester, TrabajoDemo());
    expect(
      find.byKey(const ValueKey('consecuencia-historial')),
      findsOneWidget,
    );
    expect(find.textContaining('prioridad'), findsNothing);
  });

  testWidgets('cambiar la causa cambia lo que se muestra', (tester) async {
    await montarTrabajo(tester, TrabajoDemo());
    expect(
      find.byKey(const ValueKey('consecuencia-provisional')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('causa-fuerza_mayor')));
    await asentar(tester);
    expect(
      find.byKey(const ValueKey('consecuencia-provisional')),
      findsOneWidget,
    );
  });

  testWidgets('sin red al cargar ofrece reintentar', (tester) async {
    final repo = TrabajoDemo()..falla = const SinConexion();
    await montarTrabajo(tester, repo);
    expect(find.byKey(const ValueKey('rescision-error')), findsOneWidget);
    expect(find.byKey(const ValueKey('confirmar-rescindir')), findsNothing);
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);
    expect(find.byKey(const ValueKey('tarjeta-consecuencia')), findsOneWidget);
  });

  testWidgets('usar_rescindir se explica con su salida', (tester) async {
    final repo = TrabajoDemo();
    await montarTrabajo(tester, repo);
    await escribirMotivo(tester, 'Ya no hace falta el servicio');
    repo.falla = const OperacionRechazada('x', motivo: 'usar_rescindir');
    await confirmar(tester);
    expect(
      find.textContaining('La única salida es rescindirlo'),
      findsOneWidget,
    );
  });

  testWidgets('si la consecuencia cambió pide confirmar de nuevo', (
    tester,
  ) async {
    final repo = TrabajoDemo();
    await montarTrabajo(tester, repo, flavor: Flavor.operador);
    await escribirMotivo(tester, 'Ya no hace falta el servicio');
    repo.versionVigente = 'v2';
    await confirmar(tester);
    expect(find.byKey(const ValueKey('rescision-cambio')), findsOneWidget);
    expect(find.text('Confirmar con la consecuencia nueva'), findsOneWidget);
    expect(repo.rescisiones, isEmpty);
  });
}
