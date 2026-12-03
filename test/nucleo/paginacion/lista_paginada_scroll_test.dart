import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/calificaciones_pantalla.dart';
import 'package:agrocom_field/nucleo/paginacion/pagina_de.dart';
import 'package:agrocom_field/nucleo/paginacion/paginacion_cubit.dart';
import 'package:agrocom_field/nucleo/ui/componentes/lista_paginada_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

List<CalificacionRecibida> _resenas(int pagina) => [
  for (var i = 0; i < 20; i++)
    CalificacionRecibida(
      servicioId: 's$pagina-$i',
      autor: 'Operador $pagina-$i',
      puntaje: 5,
      fecha: DateTime(2026, 11, 20),
    ),
];

void main() {
  testWidgets('al desplazar hasta el final pide la página siguiente y '
      'construye solo lo visible', (t) async {
    final pedidos = <Object?>[];
    final cubit = PaginacionCubit<int>((desde) async {
      pedidos.add(desde);
      final n = (desde as int?) ?? 1;
      return PaginaDe(
        items: [for (var i = 0; i < 30; i++) n * 100 + i],
        siguiente: n < 2 ? n + 1 : null,
      );
    });
    addTearDown(cubit.close);
    await t.pumpWidget(
      _app(
        BlocBuilder<PaginacionCubit<int>, EstadoPaginacion<int>>(
          bloc: cubit,
          builder: (context, estado) => ListaPaginadaCampo<int>(
            estado: estado.paraLista(),
            onRefrescar: cubit.refrescar,
            onCargarMas: cubit.cargarMas,
            constructorItem: (context, n, _) =>
                SizedBox(height: 80, child: Text('fila $n')),
          ),
        ),
      ),
    );
    await cubit.cargarInicial();
    await t.pump();

    // Perezoso: 30 filas de 80 dp no caben; solo se construyen las visibles.
    expect(find.text('fila 100'), findsOneWidget);
    expect(find.text('fila 129'), findsNothing);
    expect(pedidos, [null]);

    await t.drag(find.byType(ListView), const Offset(0, -5000));
    await t.pump();
    await t.pump();
    expect(pedidos, [null, 2]);
    expect(cubit.state.items, hasLength(60));
  });

  testWidgets('calificaciones: reseñas por páginas al desplazarse', (t) async {
    final pedidas = <int>[];
    await t.pumpWidget(
      _app(
        CalificacionesPantalla(
          reloj: () => DateTime(2026, 11, 30),
          resumen: ResumenCalificaciones(
            promedio: 5,
            total: 40,
            porPuntaje: const {5: 40},
            recientes: _resenas(1),
            paginas: 2,
          ),
          cargarPagina: (pagina) async {
            pedidas.add(pagina);
            return ResumenCalificaciones(
              promedio: 5,
              total: 40,
              recientes: _resenas(pagina),
              paginas: 2,
            );
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(ResumenCalificacionesCampo), findsOneWidget);
    expect(find.text('Operador 1-0'), findsOneWidget);
    expect(find.text('Operador 1-19'), findsNothing);
    expect(pedidas, isEmpty);

    await t.drag(find.byType(ListView), const Offset(0, -20000));
    await t.pumpAndSettle();
    expect(pedidas, [2]);
    await t.drag(find.byType(ListView), const Offset(0, -20000));
    await t.pumpAndSettle();
    expect(find.text('Operador 2-19'), findsOneWidget);
    expect(pedidas, [2]);
  });
}
