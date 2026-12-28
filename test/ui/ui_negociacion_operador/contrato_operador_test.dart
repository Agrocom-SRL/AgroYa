// El contrato adjudicado del operador: sin rastro de ejecución,
// con «Pasar a En trabajo», «Rescindir trabajo» y «Calificar al cliente»
// (llamadas en línea, con sus estados de error y sin red), y la oferta
// rápida con su nota «¿Por qué este precio?».

import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() {
    entorno = EntornoNegociacion();
  });

  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Con [sinCalificar], el servidor no ofrece calificar (ya calificado o
  /// plazo vencido): el trabajo terminado se queda en su pantalla. Si no, un
  /// trabajo terminado y calificable abre la calificación en su lugar.
  Future<void> abrir(
    WidgetTester tester,
    int id, {
    bool sinCalificar = false,
  }) async {
    var elegido = (await entorno.contratosDemo.listar()).firstWhere(
      (c) => c.id == id,
    );
    if (sinCalificar) {
      // El mismo trabajo, pero el servidor ya no deja calificar.
      elegido = Contrato(
        id: elegido.id,
        estado: elegido.estado,
        hectareas: elegido.hectareas,
        tipoAplicacion: elegido.tipoAplicacion,
        cultivo: elegido.cultivo,
        ventanaDesde: elegido.ventanaDesde,
        ventanaHasta: elegido.ventanaHasta,
        terreno: elegido.terreno,
        precioHaAcordado: elegido.precioHaAcordado,
        contactoNombre: elegido.contactoNombre,
        contactoTelefono: elegido.contactoTelefono,
      );
    }
    await montar(
      tester,
      ContratoPantalla(contrato: elegido),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
    );
    await esperar(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
  }

  Future<void> alInicio(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
  }

  Future<void> abrirDialogo(WidgetTester tester) async {
    final boton = find.byKey(const ValueKey('rescindir-contrato'));
    await irA(tester, boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  group('Trabajo en marcha', () {
    testWidgets('no deja ningún rastro de avance ni de ejecución', (
      tester,
    ) async {
      await abrir(tester, 10);
      expect(find.text('Trabajo en marcha'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      for (final texto in [
        'Marcar en ejecución',
        'Marcar avance',
        'Subir foto de avance',
        'Finalizar servicio',
        'Compartir mi ubicación',
        'Dile al cliente dónde estás',
        'Avance',
        'Precio final a pagar',
        'Todo enviado',
      ]) {
        expect(find.text(texto), findsNothing, reason: texto);
      }
      expect(find.textContaining('%'), findsNothing);
      expect(find.textContaining('fotos de avance'), findsNothing);
    });

    testWidgets('muestra el precio, el monto acordado y el periodo', (
      tester,
    ) async {
      await abrir(tester, 10);
      await irA(tester, find.text('Monto acordado'));
      expect(find.text('Precio acordado'), findsOneWidget);
      expect(find.text('Monto acordado'), findsOneWidget);
      expect(find.text('Bs 9.200'), findsOneWidget);
      expect(find.text('Periodo'), findsOneWidget);
    });

    testWidgets('«Pasar a En trabajo» es secundaria y se oculta al usarla', (
      tester,
    ) async {
      await abrir(tester, 10);
      final pasar = find.byKey(const ValueKey('pasar-en-trabajo'));
      await irA(tester, pasar);
      expect(pasar, findsOneWidget);
      await tester.tap(pasar);
      await esperar(tester);
      expect(pasar, findsNothing);
      await irA(tester, find.byKey(const ValueKey('aviso-en-trabajo')));
      expect(find.byKey(const ValueKey('aviso-en-trabajo')), findsOneWidget);
    });

    testWidgets('destaca las observaciones y dice obstáculos y lotes', (
      tester,
    ) async {
      await abrir(tester, 10);
      await irA(tester, find.byKey(const ValueKey('observaciones-cliente')));
      expect(find.text('Observaciones del cliente'), findsOneWidget);
      await irA(tester, find.text('Algunos'));
      expect(find.text('Obstáculos'), findsOneWidget);
      expect(find.text('Lotes'), findsOneWidget);
    });
  });

  group('Trabajo terminado', () {
    Future<void> confirmar(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('trabajo-terminado')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Se cierra el chat'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('confirmar-terminado')));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    testWidgets('lo marca el operador y abre la calificación', (tester) async {
      await abrir(tester, 10);
      await confirmar(tester);
      expect(
        (await entorno.contratosDemo.trabajoPorSolicitud(10))!.estado,
        EstadoContrato.finalizado,
      );
      expect(find.byType(CalificarClientePantalla), findsOneWidget);
    });

    testWidgets('«Volver» no termina', (tester) async {
      await abrir(tester, 10);
      await tester.tap(find.byKey(const ValueKey('trabajo-terminado')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(
        (await entorno.contratosDemo.trabajoPorSolicitud(10))!.estado,
        EstadoContrato.enCurso,
      );
    });

    testWidgets('sin conexión avisa y sigue en marcha', (tester) async {
      await abrir(tester, 10);
      entorno.contratosDemo.sinRed = true;
      await confirmar(tester);
      await irA(tester, find.byKey(const ValueKey('aviso-terminar')));
      expect(find.byKey(const ValueKey('aviso-terminar')), findsOneWidget);
      expect(find.byKey(const ValueKey('trabajo-terminado')), findsOneWidget);
    });

    testWidgets('terminado, los mensajes quedan como historial', (
      tester,
    ) async {
      await abrir(tester, 8, sinCalificar: true);
      expect(find.text('Ver mensajes'), findsOneWidget);
    });
  });

  // El motivo, la consecuencia, el error, el sin red y el conflicto de la hoja
  // los cubren las pruebas de `test/nucleo/trabajo/`; aquí solo se prueba que
  // el contrato la abre y refleja el resultado.
  group('Rescindir trabajo', () {
    testWidgets('abre la hoja con la consecuencia y ofrece calificar', (
      tester,
    ) async {
      await abrir(tester, 10);
      await abrirDialogo(tester);
      expect(
        find.byKey(const ValueKey('tarjeta-consecuencia')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        '  El cliente no habilitó el acceso al lote.  ',
      );
      await tester.pump();
      final confirmar = find.byKey(const ValueKey('confirmar-rescindir'));
      await tester.ensureVisible(confirmar);
      await tester.tap(confirmar);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cerrar-rescision')));
      await tester.pumpAndSettle();
      await alInicio(tester);
      expect(find.text('Trabajo rescindido'), findsOneWidget);
      expect(find.byKey(const ValueKey('rescindir-contrato')), findsNothing);
      expect(find.byKey(const ValueKey('calificar-cliente')), findsOneWidget);
    });

    testWidgets('«Volver» cierra la hoja sin rescindir', (tester) async {
      await abrir(tester, 10);
      await abrirDialogo(tester);
      await tester.tap(find.byKey(const ValueKey('volver-rescindir')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('motivo-rescision')), findsNothing);
      expect(find.byKey(const ValueKey('rescindir-contrato')), findsOneWidget);
    });
  });

  group('Calificar al cliente', () {
    CalificarClienteDemo demo() =>
        entorno.dependencias.contratos.calificarCliente as CalificarClienteDemo;

    Future<void> abrirPantalla(WidgetTester tester) async {
      // Terminado y calificable: la calificación reemplaza al trabajo.
      await abrir(tester, 8);
      expect(find.byType(CalificarClientePantalla), findsOneWidget);
    }

    Future<void> enviar(WidgetTester tester) async {
      final boton = find.byKey(const ValueKey('enviar-calificacion'));
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    testWidgets('un contrato finalizado y calificable abre la calificación '
        'en lugar del trabajo', (tester) async {
      await abrir(tester, 8);
      expect(find.byType(CalificarClientePantalla), findsOneWidget);
      expect(find.byType(ContratoPantalla, skipOffstage: false), findsNothing);
    });

    testWidgets('un contrato finalizado sin calificar no ofrece rescindir', (
      tester,
    ) async {
      await abrir(tester, 8, sinCalificar: true);
      expect(find.byType(CalificarClientePantalla), findsNothing);
      expect(find.text('Trabajo terminado'), findsOneWidget);
      expect(find.byKey(const ValueKey('calificar-cliente')), findsNothing);
      expect(find.byKey(const ValueKey('rescindir-contrato')), findsNothing);
      expect(find.byKey(const ValueKey('pasar-en-trabajo')), findsNothing);
    });

    testWidgets('si el servidor no lo permite, no ofrece calificar', (
      tester,
    ) async {
      // El contrato 10 sigue en curso: no se califica.
      await abrir(tester, 10);
      expect(find.byKey(const ValueKey('calificar-cliente')), findsNothing);
    });

    testWidgets('las etiquetas y el plazo vienen del servidor', (tester) async {
      await abrirPantalla(tester);
      for (final codigo in CalificarClienteDemo.catalogo) {
        expect(
          find.byKey(ValueKey('etiqueta-$codigo')),
          findsOneWidget,
          reason: codigo,
        );
      }
      expect(find.textContaining('Tienes hasta el'), findsOneWidget);
    });

    testWidgets('enviar queda apagado hasta elegir una estrella', (
      tester,
    ) async {
      await abrirPantalla(tester);
      final enviar = find.byKey(const ValueKey('enviar-calificacion'));
      expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNull);
      await tester.tap(find.bySemanticsLabel('3 estrellas'));
      await tester.pump();
      expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNotNull);
    });

    testWidgets('con estrellas, etiquetas y comentario califica', (
      tester,
    ) async {
      await abrirPantalla(tester);
      await tester.tap(find.bySemanticsLabel('4 estrellas'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('etiqueta-puntualidad')));
      await tester.enterText(
        find.byKey(const ValueKey('comentario-calificacion')),
        'Todo claro',
      );
      await enviar(tester);
      final dada = demo().dadas[8]!;
      expect(dada.estrellas, 4);
      expect(dada.etiquetas, ['puntualidad']);
      expect(dada.comentario, 'Todo claro');
      expect(
        find.text('Gracias. Tu calificación quedó registrada.'),
        findsOneWidget,
      );
      // Ya calificado, no se puede enviar otra vez.
      expect(find.byKey(const ValueKey('enviar-calificacion')), findsNothing);
    });

    testWidgets('sin red avisa y deja reintentar', (tester) async {
      await abrirPantalla(tester);
      demo().sinRed = true;
      await tester.tap(find.bySemanticsLabel('5 estrellas'));
      await tester.pump();
      await enviar(tester);
      expect(find.byKey(const ValueKey('error-calificacion')), findsOneWidget);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      demo().sinRed = false;
      await enviar(tester);
      expect(demo().dadas, hasLength(1));
    });
  });

  group('Reclamo desde el trabajo', () {
    testWidgets('un trabajo terminado ofrece reclamar con los motivos del '
        'proveedor', (tester) async {
      await abrir(tester, 8, sinCalificar: true);
      final entrada = find.byKey(const ValueKey('reclamo-entrada'));
      await irA(tester, entrada);
      expect(find.text('Hacer un reclamo'), findsOneWidget);
      await tester.tap(entrada);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.byType(ReclamoPantalla), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reclamo-motivo-cobro_pendiente')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reclamo-motivo-mala_aplicacion')),
        findsNothing,
      );
    });

    testWidgets('un trabajo en marcha no ofrece reclamar', (tester) async {
      await abrir(tester, 10);
      expect(find.byKey(const ValueKey('reclamo-entrada')), findsNothing);
    });
  });

  group('Oferta rápida', () {
    Future<void> abrirDetalle(WidgetTester tester) async {
      final solicitud = entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 1,
      );
      await montar(
        tester,
        SolicitudAbiertaPantalla(solicitud: solicitud, reloj: relojFijo),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
    }

    testWidgets('el pie solo lleva las dos acciones: la nota va en la hoja', (
      tester,
    ) async {
      await abrirDetalle(tester);
      final antes = entorno.almacenNegociacion.ofertas.length;
      expect(
        find.byKey(const ValueKey('campo-justificacion-precio')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('campo-justificacion-precio')),
        findsOneWidget,
      );
      expect(entorno.almacenNegociacion.ofertas, hasLength(antes));
    });

    testWidgets('lleva la nota opcional «¿Por qué este precio?» y la envía', (
      tester,
    ) async {
      await abrirDetalle(tester);
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      final campo = find.byKey(const ValueKey('campo-justificacion-precio'));
      expect(campo, findsOneWidget);
      await tester.enterText(campo, 'Incluye el traslado del equipo');
      await tester.tap(find.byKey(const ValueKey('hoja-aceptar-enviar')));
      await esperar(tester);
      final oferta = entorno.almacenNegociacion.ofertas.first;
      expect(oferta.solicitudId, 1);
      expect(oferta.justificacionPrecio, 'Incluye el traslado del equipo');
    });

    testWidgets('sin nota, la oferta rápida sale igual', (tester) async {
      await abrirDetalle(tester);
      await tester.tap(find.byKey(const ValueKey('detalle-aceptar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hoja-aceptar-enviar')));
      await esperar(tester);
      final oferta = entorno.almacenNegociacion.ofertas.first;
      expect(oferta.solicitudId, 1);
      expect(oferta.justificacionPrecio, isNull);
    });
  });
}
