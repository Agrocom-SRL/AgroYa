// Inicio del cliente: reglas del resumen, cubit y pantalla en sus estados.

import 'dart:async';

import 'package:agrocom_field/cliente/app_cliente.dart';
import 'package:agrocom_field/cliente/inicio/data/inicio_cliente_demo.dart';
import 'package:agrocom_field/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agrocom_field/cliente/inicio/domain/reglas_inicio_cliente.dart';
import 'package:agrocom_field/cliente/inicio/presentation/inicio_cliente_cubit.dart';
import 'package:agrocom_field/cliente/solicitudes/domain/solicitud.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/ayudas_prueba.dart';
import '../dobles_cliente.dart';

ResumenInicio _resumenDemo() => ReglasInicioCliente.resumir(
  nombre: 'Hugo',
  empresa: 'Agropecuaria Los Tajibos',
  solicitudes: almacenFijo().solicitudes,
  avisos: InicioClienteDemo.avisos,
);

Future<void> _abrir(
  WidgetTester tester,
  InicioClienteRepositorio inicio,
) async {
  await tester.pumpWidget(
    AppCliente(dependencias: dependenciasDePrueba(inicio: inicio)),
  );
  // La splash termina; el inicio queda en el estado que dicte `inicio`.
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('ReglasInicioCliente', () {
    test('la que espera una decisión del cliente es la principal', () {
      final r = _resumenDemo();
      expect(r.solicitudActiva?.estado, EstadoSolicitud.conOfertas);
      expect(r.otrosActivos, 1);
      // La finalizada sin calificar tiene su propio bloque.
      expect(r.porCalificar.map((s) => s.id), ['4103']);
      expect(
        r.recientes.length,
        lessThanOrEqualTo(ReglasInicioCliente.maximoRecientes),
      );
      expect(r.recientes.map((s) => s.id), ['4104']);
      expect(r.recientes.every((s) => s.puntajeDelCliente != null), isTrue);
    });

    test('sin solicitudes no hay activa ni historial', () {
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: const [],
      );
      expect(r.solicitudActiva, isNull);
      expect(r.otrosActivos, 0);
      expect(r.recientes, isEmpty);
    });

    test('sin ofertas esperando, la que está en ejecución es la activa', () {
      final solicitudes = almacenFijo().solicitudes
          .where((s) => s.estado != EstadoSolicitud.conOfertas)
          .toList();
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: solicitudes,
      );
      expect(r.solicitudActiva?.estado, EstadoSolicitud.enEjecucion);
      expect(r.otrosActivos, 0);
    });

    test('una abierta sin ofertas es activa pero pesa menos', () {
      final solicitudes = almacenFijo().solicitudes;
      final abierta = solicitudes.first.copiarCon(
        estado: EstadoSolicitud.abierta,
      );
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: [abierta, solicitudes[1]],
      );
      expect(r.solicitudActiva?.estado, EstadoSolicitud.enEjecucion);
      expect(r.otrosActivos, 1);
    });
  });

  group('InicioClienteCubit', () {
    blocTest<InicioClienteCubit, InicioClienteEstado>(
      'carga y expone el resumen',
      build: () => InicioClienteCubit(InicioControlado.fijo(_resumenDemo())),
      act: (c) => c.cargar(),
      expect: () => [
        isA<InicioClienteCargando>(),
        isA<InicioClienteListo>().having(
          (e) => e.resumen.avisos.length,
          'avisos',
          2,
        ),
      ],
    );

    blocTest<InicioClienteCubit, InicioClienteEstado>(
      'un error de red queda como sin conexión',
      build: () => InicioClienteCubit(
        InicioControlado(() => Stream.error(const InicioSinConexion())),
      ),
      act: (c) => c.cargar(),
      skip: 1,
      expect: () => [
        isA<InicioClienteFallido>().having(
          (e) => e.sinConexion,
          'sinConexion',
          isTrue,
        ),
      ],
    );

    test('un aviso descartado no vuelve al actualizar', () async {
      final cubit = InicioClienteCubit(InicioControlado.fijo(_resumenDemo()))
        ..cargar();
      await Future<void>.delayed(Duration.zero);
      cubit.descartarAviso('clima-favorable');
      expect((cubit.state as InicioClienteListo).resumen.avisos.length, 1);
      await cubit.actualizar();
      expect((cubit.state as InicioClienteListo).resumen.avisos.length, 1);
      await cubit.close();
    });
  });

  group('InicioClientePantalla', () {
    testWidgets('mientras carga muestra el esqueleto', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.pendiente());
      expect(find.byType(EsqueletoListaCampo), findsWidgets);
      expect(find.byKey(const Key('inicio-solicitar')), findsNothing);
    });

    testWidgets(
      'muestra el saludo, la acción, los cuatro accesos y el historial',
      (tester) async {
        prepararTelefono(tester);
        await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
        await tester.pumpAndSettle();
        expect(find.text('Hola, Hugo'), findsOneWidget);
        expect(find.text('Agropecuaria Los Tajibos'), findsNothing);
        expect(find.text('¿Qué quieres fumigar?'), findsOneWidget);
        expect(find.byKey(const Key('inicio-solicitar')), findsOneWidget);
        // Ya no hay tarjeta de solicitud activa ni avisos: solo accesos.
        expect(find.text('SOLICITUD ACTIVA'), findsNothing);
        expect(find.text('Comparar ofertas'), findsNothing);
        for (final k in [
          'propiedades',
          'servicios',
          'calificaciones',
          'cultivos',
        ]) {
          expect(find.byKey(Key('inicio-acceso-$k')), findsOneWidget);
        }
        // «Mis solicitudes» lleva el contador de las activas (1 + 1 más).
        expect(
          find.descendant(
            of: find.byKey(const Key('inicio-acceso-servicios')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(find.text('Historial'), 200);
        expect(find.text('Historial reciente'), findsNothing);
        expect(find.text('Ver todo'), findsOneWidget);
      },
    );

    testWidgets('«Ver todo» lleva a la pestaña Solicitudes', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Ver todo'), 200);
      await tester.tap(find.text('Ver todo'));
      await tester.pumpAndSettle();
      expect(find.text('Mis solicitudes'), findsOneWidget);
    });

    testWidgets('sin solicitudes orienta hacia la primera solicitud', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(
        tester,
        InicioControlado.fijo(const ResumenInicio(nombre: 'Ana')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hola, Ana'), findsOneWidget);
      expect(find.text('Historial'), findsNothing);
      await tester.tap(find.byKey(const Key('inicio-solicitar')));
      await tester.pumpAndSettle();
      expect(find.text('Paso 1 de 4 · Lote'), findsOneWidget);
    });

    testWidgets('sin conexión explica y permite reintentar', (tester) async {
      prepararTelefono(tester);
      var intentos = 0;
      final inicio = InicioControlado(() {
        intentos++;
        return intentos == 1
            ? Stream.error(const InicioSinConexion())
            : Stream.value(_resumenDemo());
      });
      await _abrir(tester, inicio);
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsOneWidget);
      await tester.tap(find.byKey(const Key('inicio-reintentar')));
      await tester.pumpAndSettle();
      expect(find.text('Hola, Hugo'), findsOneWidget);
    });

    testWidgets('volver a la pestaña Inicio no repite la carga', (
      tester,
    ) async {
      prepararTelefono(tester);
      final inicio = InicioControlado.fijo(_resumenDemo());
      await _abrir(tester, inicio);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inicio').last);
      await tester.pumpAndSettle();
      expect(find.text('Hola, Hugo'), findsOneWidget);
      expect(inicio.suscripciones, 1);
    });

    testWidgets('en iPad los accesos y el historial van en dos columnas', (
      tester,
    ) async {
      prepararIpad(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final accesos = tester.getTopLeft(find.text('Accesos rápidos'));
      final historial = tester.getTopLeft(find.text('Historial'));
      expect(historial.dx, greaterThan(accesos.dx + 200));
    });
  });
}
