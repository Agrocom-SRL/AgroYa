// El contrato adjudicado del operador: sin rastro de ejecución,
// con «Pasar a En trabajo», «Rescindir contrato» y «Calificar al cliente»
// (llamadas en línea, con sus estados de error y sin red), y la oferta
// rápida con su nota «¿Por qué este precio?».

import 'package:agrocom_field/nucleo/marketplace/dominio/falla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/domain/acciones_contrato.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/presentation/contrato_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _ContratoFalso implements AccionesContratoRepositorio {
  Object? falla;
  final rescindidos = <(int, String)>[];
  final calificados = <(int, int, Set<EtiquetaCliente>, String?)>[];

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    if (falla != null) throw falla!;
    rescindidos.add((solicitudId, motivo));
  }

  @override
  Future<void> calificarCliente(
    int solicitudId, {
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  }) async {
    if (falla != null) throw falla!;
    calificados.add((solicitudId, estrellas, etiquetas, comentario));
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

  group('Contrato en ejecución', () {
    testWidgets('no deja ningún rastro de avance ni de ejecución', (
      tester,
    ) async {
      await abrir(tester, 10);
      expect(find.text('Contrato en ejecución'), findsOneWidget);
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

  group('Rescindir contrato', () {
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
      expect(find.text('Contrato rescindido'), findsOneWidget);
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
      expect(find.text('Contrato rescindido'), findsOneWidget);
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
      expect(find.text('Contrato rescindido'), findsNothing);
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
    Future<void> abrirHoja(WidgetTester tester) async {
      await abrir(tester, 8);
      await tester.tap(find.byKey(const ValueKey('calificar-cliente')));
      await tester.pumpAndSettle();
    }

    testWidgets('un contrato finalizado ofrece calificar y no rescindir', (
      tester,
    ) async {
      await abrir(tester, 8);
      expect(find.text('Contrato finalizado'), findsOneWidget);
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

    testWidgets('enviar queda apagado hasta elegir una estrella', (
      tester,
    ) async {
      await abrirHoja(tester);
      final enviar = find.byKey(const ValueKey('enviar-calificacion-cliente'));
      expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNull);
      await tester.tap(find.bySemanticsLabel('3 estrellas'));
      await tester.pump();
      expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNotNull);
    });

    testWidgets('con estrellas, etiquetas y comentario califica', (
      tester,
    ) async {
      await abrirHoja(tester);
      await tester.tap(find.bySemanticsLabel('4 estrellas'));
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('etiqueta-cliente-puntualidad')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('comentario-cliente')),
        'Todo claro',
      );
      await tester.tap(
        find.byKey(const ValueKey('enviar-calificacion-cliente')),
      );
      await tester.pumpAndSettle();
      expect(contrato.calificados, hasLength(1));
      final (id, estrellas, etiquetas, comentario) =
          contrato.calificados.single;
      expect(id, 8);
      expect(estrellas, 4);
      expect(etiquetas, {EtiquetaCliente.puntualidad});
      expect(comentario, 'Todo claro');
      expect(
        find.text('Gracias. Tu calificación quedó registrada.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('calificar-cliente')), findsNothing);
    });

    testWidgets('sin red avisa y deja reintentar', (tester) async {
      contrato.falla = const SinConexion();
      await abrirHoja(tester);
      await tester.tap(find.bySemanticsLabel('5 estrellas'));
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('enviar-calificacion-cliente')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('error-calificacion')), findsOneWidget);
      expect(find.textContaining('No hay conexión'), findsOneWidget);
      contrato.falla = null;
      await tester.tap(
        find.byKey(const ValueKey('enviar-calificacion-cliente')),
      );
      await tester.pumpAndSettle();
      expect(contrato.calificados, hasLength(1));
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
