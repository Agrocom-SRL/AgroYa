// La negociación del operador (pantalla 15): el precio del cliente en su
// tarjeta ámbar, una sola indicación de ronda y turno, el historial a ancho
// completo, stepper de ±1 Bs/ha con el total en vivo, una sola acción
// principal (aceptar con su precio, contraofertar si lo cambias), «Sin
// señal» cuando falla, y todos sus estados.

import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> abrir(
    WidgetTester tester,
    int id, {
    Size tamano = telefonoGrande,
    double escala = 1.0,
    bool conFila = true,
  }) async {
    final solicitud = entorno.almacenNegociacion.solicitudes.firstWhere(
      (s) => s.id == id,
    );
    await montar(
      tester,
      NegociacionPantalla(
        solicitudId: id,
        solicitud: conFila ? solicitud : null,
      ),
      dependencias: entorno.dependencias,
      tamano: tamano,
      escala: escala,
      envolverEnScaffold: false,
    );
    await esperar(tester);
  }

  Finder boton(String clave) => find.descendant(
    of: find.byKey(ValueKey(clave)),
    matching: find.byType(FilledButton),
  );

  group('Primera contraoferta (desde el mapa)', () {
    for (final (tamano, escala) in matriz) {
      testWidgets('se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, 1, tamano: tamano, escala: escala);
        expect(find.text('Negociación'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(tester, 'negociacion_primera_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('muestra las fotos del terreno al final y se abren en el '
        'visor', (tester) async {
      await abrir(tester, 1);
      final lista = find.byKey(const ValueKey('negociacion-desplazable'));
      final galeria = find.byKey(const ValueKey('negociacion-fotos-terreno'));
      // La lista es perezosa: cada pieza se mide, con lo desplazado, cuando
      // está construida.
      double desplazado() => tester
          .state<ScrollableState>(
            find.descendant(of: lista, matching: find.byType(Scrollable)).first,
          )
          .position
          .pixels;
      final total = find.byKey(const ValueKey('negociacion-total'));
      await tester.dragUntilVisible(total, lista, const Offset(0, -100));
      final finDelTotal = tester.getBottomLeft(total).dy + desplazado();
      await tester.dragUntilVisible(galeria, lista, const Offset(0, -200));
      // Sube la galería sobre la acción anclada al pie.
      await tester.drag(lista, const Offset(0, -300));
      await tester.pump();
      expect(find.text('Fotos del terreno'), findsOneWidget);
      expect(galeria, findsOneWidget);
      // Primero va el precio: la galería queda debajo de la acción de precio.
      expect(
        tester.getTopLeft(galeria).dy + desplazado(),
        greaterThan(finDelTotal),
      );
      await tester.tap(find.byKey(const ValueKey('visor-foto-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 de '), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar las fotos'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 de '), findsNothing);
    });

    testWidgets('sin fotos del terreno no pinta la galería', (tester) async {
      await abrir(tester, 2);
      expect(
        find.byKey(const ValueKey('negociacion-fotos-terreno')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('negociacion-rondas')), findsOneWidget);
    });

    testWidgets('muestra la solicitud publicada como ronda 1 y la ronda 2', (
      tester,
    ) async {
      await abrir(tester, 1);
      expect(find.byKey(const ValueKey('historial-ronda-1')), findsOneWidget);
      expect(find.text('Ronda 1 · Publicado'), findsOneWidget);
      expect(find.text('Ronda 2 de 5'), findsOneWidget);
      // Una sola indicación de ronda y turno.
      expect(find.text('Tu turno'), findsOneWidget);
      expect(find.textContaining('ronda 2 de 5'), findsNothing);
    });

    testWidgets('el precio del cliente va en el cuerpo, no en la cabecera', (
      tester,
    ) async {
      await abrir(tester, 1);
      final tarjeta = find.byKey(const ValueKey('negociacion-precio-cliente'));
      expect(tarjeta, findsOneWidget);
      expect(
        find.descendant(of: tarjeta, matching: find.text('Precio del cliente')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tarjeta, matching: find.text('Bs 121/ha')),
        findsOneWidget,
      );
      expect(find.text('Total Bs 4.840 · 40 ha'), findsOneWidget);
      // El título de la cabecera cabe en una línea (20/800).
      expect(tester.getSize(find.text('Negociación')).height, lessThan(2 * 20));
      // La tarjeta queda bajo la cabecera, no al costado del título.
      expect(
        tester.getTopLeft(tarjeta).dy,
        greaterThan(tester.getBottomLeft(find.text('Negociación')).dy),
      );
    });

    testWidgets('el precio va con el lenguaje de «Publicar solicitud»: '
        'selector, total como vista previa y botones de 56', (tester) async {
      await abrir(tester, 1);
      expect(find.text('Tu precio por hectárea'), findsWidgets);
      expect(find.byKey(const ValueKey('negociacion-total')), findsOneWidget);
      expect(
        find.textContaining('el monto final lo calcula el servidor'),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      for (final clave in [
        'negociacion-aceptar',
        'negociacion-enviar',
        'selector-menos',
        'selector-mas',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey(clave))).height,
          greaterThanOrEqualTo(56),
          reason: clave,
        );
      }
      expect(
        tester.getSize(find.byKey(const ValueKey('cabecera-volver'))).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('el stepper sube y baja de a 1 y recalcula el total', (
      tester,
    ) async {
      await abrir(tester, 1);
      // 40 ha al precio del cliente: 121 Bs/ha. La cifra va sola, sin «Bs»
      // en mono delante.
      expect(find.text('121'), findsOneWidget);
      expect(find.text('Bs 4.840'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      expect(find.text('Contraofertar Bs 119/ha'), findsOneWidget);
      expect(find.text('Bs 4.760'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      expect(find.text('Bs 4.800'), findsOneWidget);
    });

    testWidgets('escribir el precio con el teclado lo fija y recalcula el '
        'total', (tester) async {
      await abrir(tester, 1);
      await tester.enterText(
        find.byKey(const ValueKey('negociacion-precio')),
        '180',
      );
      await tester.pump();
      expect(find.text('Contraofertar Bs 180/ha'), findsOneWidget);
      expect(find.text('Bs 7.200'), findsOneWidget);
    });

    testWidgets('con el precio del cliente, la única acción es aceptar', (
      tester,
    ) async {
      await abrir(tester, 1);
      expect(find.text('Aceptar Bs 121/ha'), findsOneWidget);
      expect(find.byKey(const ValueKey('negociacion-enviar')), findsNothing);
      expect(
        find.byKey(const ValueKey('negociacion-ayuda-precio')),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(boton('negociacion-aceptar')).onPressed,
        isNotNull,
      );
    });

    testWidgets('al cambiar el precio, contraofertar es la principal y '
        'aceptar queda como secundaria', (tester) async {
      await abrir(tester, 1);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      expect(boton('negociacion-enviar'), findsOneWidget);
      expect(boton('negociacion-aceptar'), findsNothing);
      expect(find.text('Aceptar Bs 121/ha'), findsOneWidget);
      expect(find.text('Contraofertar Bs 122/ha'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('negociacion-ayuda-precio')),
        findsNothing,
      );
      // La principal queda abajo, en la zona del pulgar.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('negociacion-enviar'))).dy,
        greaterThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('negociacion-aceptar')))
              .dy,
        ),
      );
    });

    testWidgets('enviar manda la contraoferta y queda esperando al cliente', (
      tester,
    ) async {
      await abrir(tester, 1);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      await tester.tap(find.text('Contraofertar Bs 120/ha'));
      await esperar(tester);
      expect(find.textContaining('Esperando al cliente'), findsOneWidget);
      expect(find.byKey(const ValueKey('historial-ronda-2')), findsOneWidget);
      expect(find.text('Tú'), findsOneWidget);
      expect(find.text('Ver mis ofertas'), findsOneWidget);
      // Esperando, nadie tiene el turno en el operador.
      expect(find.text('Tu turno'), findsNothing);
      final oferta = entorno.almacenNegociacion.ofertas.first;
      expect(oferta.solicitudId, 1);
      expect(oferta.precioHa, Decimal.fromInt(120));
      await golden(tester, 'negociacion_enviada_412x915_x1');
    });

    testWidgets('aceptar el precio del cliente envía la oferta', (
      tester,
    ) async {
      await abrir(tester, 1);
      await tester.tap(find.text('Aceptar Bs 121/ha'));
      await esperar(tester);
      expect(find.textContaining('Esperando al cliente'), findsOneWidget);
      expect(
        entorno.almacenNegociacion.ofertas.first.tipo,
        TipoOferta.aceptaPropuesta,
      );
    });

    testWidgets('sin red avisa «Sin señal», conserva el precio y reintenta', (
      tester,
    ) async {
      await abrir(tester, 1);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pump();
      entorno.almacenNegociacion.enLinea = false;
      await tester.tap(find.text('Contraofertar Bs 120/ha'));
      await esperar(tester);
      expect(
        find.textContaining('Sin señal · ofertar necesita red'),
        findsOneWidget,
      );
      expect(find.text('Reintentar Bs 120/ha'), findsOneWidget);
      await golden(tester, 'negociacion_sin_red_412x915_x1');
      entorno.almacenNegociacion.enLinea = true;
      await tester.tap(find.text('Reintentar Bs 120/ha'));
      await esperar(tester);
      expect(find.textContaining('Esperando al cliente'), findsOneWidget);
      expect(entorno.almacenNegociacion.ofertas, hasLength(4));
    });

    testWidgets('sin la fila del mapa pide el detalle y carga igual', (
      tester,
    ) async {
      await abrir(tester, 1, conFila: false);
      expect(find.text('Ronda 2 de 5'), findsOneWidget);
    });

    testWidgets('sin red al abrir, explica y deja reintentar', (tester) async {
      entorno.almacenNegociacion.enLinea = false;
      await abrir(tester, 1, tamano: telefonoChico, conFila: false);
      expect(find.text('Sin conexión'), findsOneWidget);
      await golden(tester, 'negociacion_sin_red_abrir_360x640_x1');
      entorno.almacenNegociacion.enLinea = true;
      await tester.tap(find.text('Reintentar ahora'));
      await esperar(tester);
      expect(find.text('Ronda 2 de 5'), findsOneWidget);
    });
  });

  group('Respuesta a la oferta del cliente', () {
    testWidgets('lista las rondas y acepta la última del cliente', (
      tester,
    ) async {
      await abrir(tester, 4);
      // R1 publicada (125) y la contraoferta del cliente (ronda 3, 122).
      expect(find.text('Ronda 1 · Publicado'), findsOneWidget);
      expect(find.text('Ronda 3'), findsOneWidget);
      expect(find.text('Ronda 4 de 5'), findsOneWidget);
      expect(find.text('Tu turno'), findsOneWidget);
      expect(
        find.text('Después de esta solo queda la ronda 5.'),
        findsOneWidget,
      );
      // La tarjeta muestra lo último que dijo el cliente.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('negociacion-precio-cliente')),
          matching: find.text('Bs 122/ha'),
        ),
        findsOneWidget,
      );
      await golden(tester, 'negociacion_respuesta_412x915_x1');
      await tester.tap(find.text('Aceptar Bs 122/ha'));
      await esperar(tester);
      expect(find.textContaining('la solicitud es tuya'), findsOneWidget);
    });

    testWidgets('contraofertar de vuelta agrega la ronda del operador', (
      tester,
    ) async {
      await abrir(tester, 4);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      await tester.tap(find.text('Contraofertar Bs 123/ha'));
      await esperar(tester);
      expect(find.byKey(const ValueKey('historial-ronda-4')), findsOneWidget);
      expect(find.textContaining('Esperando al cliente'), findsOneWidget);
    });

    testWidgets('con la oferta propia vigente se puede retirar', (
      tester,
    ) async {
      await abrir(tester, 5);
      expect(find.textContaining('Esperando al cliente'), findsOneWidget);
      await tester.tap(find.text('Retirar mi oferta'));
      await esperar(tester);
      expect(find.textContaining('Retiraste tu oferta'), findsOneWidget);
    });

    testWidgets('la oferta definitiva solo se acepta o se rechaza', (
      tester,
    ) async {
      final base = entorno.almacenNegociacion.ofertas.firstWhere(
        (o) => o.id == 501,
      );
      entorno.almacenNegociacion.reemplazarOferta(
        OfertaNegociada(
          id: base.id,
          uuidCliente: base.uuidCliente,
          solicitudId: base.solicitudId,
          numero: base.numero,
          autor: base.autor,
          tipo: base.tipo,
          precioHa: base.precioHa,
          monto: base.monto,
          estado: base.estado,
          esDefinitiva: true,
          venceEn: base.venceEn,
          lugar: base.lugar,
        ),
      );
      await abrir(tester, 4);
      expect(find.textContaining('ronda final'), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsNothing);
      expect(find.text('Aceptar Bs 122/ha'), findsOneWidget);
      expect(find.text('Rechazar'), findsOneWidget);
      await tester.tap(find.text('Rechazar'));
      await esperar(tester);
      expect(find.textContaining('Rechazaste la oferta'), findsOneWidget);
    });

    testWidgets('una negociación cerrada no admite ofertar', (tester) async {
      await abrir(tester, 2);
      expect(find.textContaining('ya se cerró'), findsOneWidget);
      expect(find.text('Volver'), findsOneWidget);
      expect(find.textContaining('Aceptar Bs'), findsNothing);
    });
  });
}
