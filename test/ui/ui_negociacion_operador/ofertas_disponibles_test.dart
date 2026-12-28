// «Mis ofertas» del operador también lista las solicitudes disponibles del
// mercado (el filtro «Disponibles»), con la misma lista, el mismo cubit y los
// mismos errores del servidor que la hoja del mapa.

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/lista_solicitudes_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _Rechaza extends MercadoDemo {
  _Rechaza(super.almacen, this.falla);

  final OperacionRechazada falla;

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
  }) => throw falla;
}

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> abrirDisponibles(
    WidgetTester tester, {
    MercadoRepositorio? mercado,
  }) async {
    await montar(
      tester,
      const MisOfertasPantalla(),
      dependencias: entorno.dependencias,
      envoltorios: [
        if (mercado != null)
          (w) => RepositoryProvider<MercadoRepositorio>.value(
            value: mercado,
            child: w,
          ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('ofertas-filtro-disponibles')));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('Disponibles lista el mercado y abre el detalle para ofertar', (
    tester,
  ) async {
    await abrirDisponibles(tester);
    expect(find.byKey(const ValueKey('ofertas-disponibles')), findsOneWidget);
    final total = tester
        .element(find.byType(ListaSolicitudesMercado))
        .read<MapaSolicitudesCubit>()
        .state
        .totalSolicitudes;
    expect(total, greaterThan(0));
    expect(find.text('Disponibles $total'), findsOneWidget);
    expect(find.byType(TarjetaSolicitudAbierta), findsWidgets);
    final tarjeta = find.byType(TarjetaSolicitudAbierta).first;
    await tester.ensureVisible(tarjeta);
    await tester.pump();
    await tester.tap(tarjeta);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SolicitudAbiertaPantalla), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('proveedor_no_habilitado: el mensaje del servidor y Reintentar', (
    tester,
  ) async {
    await abrirDisponibles(
      tester,
      mercado: _Rechaza(
        entorno.almacenNegociacion,
        const OperacionRechazada(
          'Tu proveedor todavía no está habilitado.',
          codigo: 403,
          motivo: 'proveedor_no_habilitado',
        ),
      ),
    );
    expect(
      find.text('Tu proveedor todavía no está habilitado.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('estado-reintentar')), findsOneWidget);
    expect(find.byType(TarjetaSolicitudAbierta), findsNothing);
  });

  testWidgets('403 cuenta_en_espera: el motivo y Verificar identidad', (
    tester,
  ) async {
    await abrirDisponibles(
      tester,
      mercado: _Rechaza(
        entorno.almacenNegociacion,
        const OperacionRechazada(
          'Tu cuenta está en espera.',
          codigo: 403,
          motivo: 'cuenta_en_espera',
          detalle: {'codigo': 'cuenta_en_espera', 'motivo': 'Falta tu selfie'},
        ),
      ),
    );
    expect(find.textContaining('Falta tu selfie'), findsOneWidget);
    expect(find.text('Verificar identidad'), findsOneWidget);
    expect(find.byType(ListaSolicitudesMercado), findsNothing);
  });
}
