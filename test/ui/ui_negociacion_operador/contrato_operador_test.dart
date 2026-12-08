// El contrato adjudicado del operador: sin rastro de ejecución,
// con «Pasar a En trabajo», «Rescindir trabajo» y «Calificar al cliente»
// (llamadas en línea, con sus estados de error y sin red), y la oferta
// rápida con su nota «¿Por qué este precio?».

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _ContratoFalso implements AccionesContratoRepositorio {
  Object? falla;
  final rescindidos = <(int, String)>[];

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    if (falla != null) throw falla!;
    rescindidos.add((solicitudId, motivo));
  }
}

void main() {
  setUpAll(cargarFuentes);

  late _ContratoFalso contrato;
  late EntornoNegociacion entorno;
  setUp(() {
    contrato = _ContratoFalso();
    entorno = EntornoNegociacion(contrato: contrato);
  });

  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> abrir(WidgetTester tester, int id) async {
    final elegido = (await entorno.contratosDemo.listar()).firstWhere(
      (c) => c.id == id,
    );
    await montar(
      tester,
      ContratoPantalla(contrato: elegido),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
    );
    await esperar(tester);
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

    testWidgets('«Pasar a En trabajo» es la principal y se oculta al usarla', (
      tester,
    ) async {
      await abrir(tester, 10);
      final pasar = find.byKey(const ValueKey('pasar-en-trabajo'));
      expect(pasar, findsOneWidget);
      await tester.tap(pasar);
      await esperar(tester);
      expect(pasar, findsNothing);
      await irA(tester, find.byKey(const ValueKey('aviso-en-trabajo')));
      expect(find.byKey(const ValueKey('aviso-en-trabajo')), findsOneWidget);
    });
  });

  group('Rescindir trabajo', () {
    testWidgets('el diálogo avisa que baja la calificación y exige motivo', (
      tester,
    ) async {
      await abrir(tester, 10);
      await abrirDialogo(tester);
      expect(
        find.text(
          'Rescindir baja tu calificación. El cliente podrá calificarte.',
        ),
        findsOneWidget,
      );
      // Sin motivo, o con uno corto, no llama al servidor.
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(find.text('Escribe al menos 10 caracteres.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        'muy corto',
      );
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(contrato.rescindidos, isEmpty);
      expect(find.text('Escribe al menos 10 caracteres.'), findsOneWidget);
    });

    testWidgets('con motivo válido rescinde y ofrece calificar al cliente', (
      tester,
    ) async {
      await abrir(tester, 10);
      await abrirDialogo(tester);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        '  El cliente no habilitó el acceso al lote.  ',
      );
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(contrato.rescindidos, [
        (10, 'El cliente no habilitó el acceso al lote.'),
      ]);
      expect(find.byKey(const ValueKey('motivo-rescision')), findsNothing);
      await alInicio(tester);
      expect(find.text('Trabajo rescindido'), findsOneWidget);
      expect(find.byKey(const ValueKey('rescindir-contrato')), findsNothing);
      expect(find.byKey(const ValueKey('pasar-en-trabajo')), findsNothing);
      expect(find.byKey(const ValueKey('calificar-cliente')), findsOneWidget);
    });

    testWidgets('un 409 muestra el mensaje y deja reintentar', (tester) async {
      contrato.falla = const OperacionRechazada(
        'Esto cambió mientras lo mirabas.',
        codigo: 409,
        motivo: 'estado_no_permite_rescindir',
      );
      await abrir(tester, 10);
      await abrirDialogo(tester);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        'Motivo suficientemente largo',
      );
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('error-rescision')), findsOneWidget);
      expect(find.textContaining('ya no se puede rescindir'), findsOneWidget);
      // El diálogo sigue abierto y el motivo escrito se conserva.
      expect(find.text('Motivo suficientemente largo'), findsOneWidget);
      contrato.falla = null;
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(contrato.rescindidos, hasLength(1));
      await alInicio(tester);
      expect(find.text('Trabajo rescindido'), findsOneWidget);
    });

    testWidgets('sin red lo dice y no se pierde el motivo', (tester) async {
      contrato.falla = const SinConexion();
      await abrir(tester, 10);
      await abrirDialogo(tester);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        'Motivo suficientemente largo',
      );
      await tester.tap(find.byKey(const ValueKey('confirmar-rescision')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No hay conexión'), findsOneWidget);
      expect(find.text('Motivo suficientemente largo'), findsOneWidget);
      expect(find.text('Trabajo rescindido'), findsNothing);
    });

    testWidgets('«Volver» cierra sin rescindir', (tester) async {
      await abrir(tester, 10);
      await abrirDialogo(tester);
      await tester.tap(find.byKey(const ValueKey('volver-rescision')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('motivo-rescision')), findsNothing);
      expect(contrato.rescindidos, isEmpty);
    });
  });

  group('Calificar al cliente', () {
    CalificarClienteDemo demo() =>
        entorno.dependencias.contratos.calificarCliente as CalificarClienteDemo;

    Future<void> abrirPantalla(WidgetTester tester) async {
      await abrir(tester, 8);
      await tester.tap(find.byKey(const ValueKey('calificar-cliente')));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    Future<void> enviar(WidgetTester tester) async {
      final boton = find.byKey(const ValueKey('enviar-calificacion-cliente'));
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    testWidgets('un contrato finalizado ofrece calificar y no rescindir', (
      tester,
    ) async {
      await abrir(tester, 8);
      expect(find.text('Trabajo finalizado'), findsOneWidget);
      expect(find.byKey(const ValueKey('calificar-cliente')), findsOneWidget);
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
          find.byKey(ValueKey('etiqueta-cliente-$codigo')),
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
      final enviar = find.byKey(const ValueKey('enviar-calificacion-cliente'));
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
      await tester.tap(
        find.byKey(const ValueKey('etiqueta-cliente-puntualidad')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('comentario-cliente')),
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
      // Al volver, el contrato ya no ofrece calificar.
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calificar-cliente')), findsNothing);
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
      await abrir(tester, 8);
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
        SolicitudDetallePantalla(solicitud: solicitud, reloj: relojFijo),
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
