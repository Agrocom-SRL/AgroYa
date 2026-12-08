// La pantalla del reclamo de un trabajo, en las dos apps: abrirlo (motivos de
// cada lado, validaciones, plazo vencido y sin red), verlo (estado,
// conversación y decisión de soporte), escribir y retirarlo. Todo es en
// línea y no se confunde con los tickets de soporte.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_demo.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../soporte/soporte_pantallas_test.dart'
    show abrirSoporte, ahoraSoporte, asentarSoporte, cargarFuentesSoporte;

/// El reclamo de un trabajo, con conversación y decisión de soporte.
Reclamo reclamoConHilo({
  LadoReclamo lado = LadoReclamo.cliente,
  EstadoReclamo estado = EstadoReclamo.enRevision,
  bool conResolucion = false,
}) => Reclamo(
  id: 9,
  solicitudId: 31,
  abiertaPor: lado,
  motivo: lado == LadoReclamo.cliente
      ? MotivoReclamo.coberturaIncompleta
      : MotivoReclamo.cobroPendiente,
  detalle: 'Quedaron franjas sin cubrir en el lado norte del lote.',
  montoEnReclamo: Decimal.parse('3000.00'),
  estado: estado,
  ronda: 1,
  creadaEn: ahoraSoporte.subtract(const Duration(days: 1)),
  respondeAntesDe: ahoraSoporte.add(const Duration(hours: 30)),
  mensajes: [
    MensajeReclamo(
      id: 1,
      autor: AutorReclamo.soporte,
      tipo: TipoMensajeReclamo.informacion,
      texto: '¿Puedes decirnos a qué hora terminó el vuelo?',
      creadoEn: ahoraSoporte.subtract(const Duration(hours: 20)),
    ),
    MensajeReclamo(
      id: 2,
      autor: AutorReclamo.proveedor,
      tipo: TipoMensajeReclamo.mensaje,
      texto: 'Terminé a las 15:40 y el cliente estaba presente.',
      creadoEn: ahoraSoporte.subtract(const Duration(hours: 10)),
    ),
  ],
  resoluciones: [
    if (conResolucion)
      ResolucionReclamo(
        ronda: 1,
        resultado: ResultadoReclamo.parcial,
        montoReembolso: Decimal.parse('1200.00'),
        motivo: 'Se repite la franja norte sin costo.',
        derivadaASeguro: false,
        resueltaEn: ahoraSoporte.subtract(const Duration(hours: 2)),
      ),
  ],
);

ReclamosDemo demoDePrueba({
  LadoReclamo lado = LadoReclamo.cliente,
  Iterable<Reclamo> reclamos = const [],
}) => ReclamosDemo(
  lado: lado,
  latencia: Duration.zero,
  reloj: () => ahoraSoporte,
  reclamos: reclamos,
);

/// Abre la pantalla del reclamo del trabajo 31 como la abre el trabajo.
Future<void> abrirReclamo(
  WidgetTester tester,
  ReclamosRepositorio repo, {
  LadoReclamo lado = LadoReclamo.cliente,
  Flavor flavor = Flavor.cliente,
  Size tamano = const Size(412, 915),
  double escala = 1,
}) => abrirSoporte(
  tester,
  ReclamoPantalla(solicitudId: 31, lado: lado),
  flavor: flavor,
  tamano: tamano,
  escala: escala,
  extra: [RepositoryProvider<ReclamosRepositorio>.value(value: repo)],
);

Finder _clave(String clave) => find.byKey(Key(clave));

/// Lee lo que quedó guardado en la demo (fuera del reloj falso de la prueba).
Future<Reclamo?> _guardado(WidgetTester tester, ReclamosDemo demo) async {
  final r = await tester.runAsync<Reclamo?>(() => demo.delTrabajo(31));
  return r;
}

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.tap(objetivo, warnIfMissed: false);
  await asentarSoporte(tester);
}

Future<void> _escribir(WidgetTester tester, String clave, String texto) async {
  final campo = find.descendant(
    of: _clave(clave),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(campo);
  await tester.enterText(campo, texto);
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesSoporte);

  group('Abrir el reclamo', () {
    testWidgets('el cliente ve sus ocho motivos y el aviso del plazo', (
      tester,
    ) async {
      await abrirReclamo(tester, demoDePrueba());
      expect(find.text('Reclamo'), findsWidgets);
      for (final m in MotivoReclamo.de(LadoReclamo.cliente)) {
        expect(_clave('reclamo-motivo-${m.valor}'), findsOneWidget);
      }
      expect(_clave('reclamo-motivo-cobro_pendiente'), findsNothing);
      expect(_clave('reclamo-plazo'), findsOneWidget);
      expect(_clave('reclamo-no-es-soporte'), findsOneWidget);
      // El plazo lo dice el servidor al enviar: la app no cuenta horas.
      expect(find.textContaining('72'), findsNothing);
    });

    testWidgets('el proveedor ve solo sus tres motivos', (tester) async {
      await abrirReclamo(
        tester,
        demoDePrueba(lado: LadoReclamo.proveedor),
        lado: LadoReclamo.proveedor,
        flavor: Flavor.operador,
      );
      for (final m in MotivoReclamo.de(LadoReclamo.proveedor)) {
        expect(_clave('reclamo-motivo-${m.valor}'), findsOneWidget);
      }
      expect(_clave('reclamo-motivo-mala_aplicacion'), findsNothing);
    });

    testWidgets('sin motivo y sin detalle no envía y lo dice', (tester) async {
      final demo = demoDePrueba();
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-enviar'));
      expect(_clave('reclamo-falta-motivo'), findsOneWidget);
      expect(
        find.text('Cuéntanos qué pasó para poder revisarlo.'),
        findsOneWidget,
      );
      expect(await _guardado(tester, demo), isNull);
    });

    testWidgets('con motivo y detalle lo envía y muestra su estado', (
      tester,
    ) async {
      final demo = demoDePrueba();
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-motivo-mala_aplicacion'));
      await _escribir(tester, 'reclamo-detalle', 'Dos franjas sin cubrir.');
      await _tocar(tester, _clave('reclamo-enviar'));
      final guardado = await _guardado(tester, demo);
      expect(guardado!.motivo, MotivoReclamo.malaAplicacion);
      expect(guardado.detalle, 'Dos franjas sin cubrir.');
      expect(_clave('reclamo-enviado'), findsOneWidget);
      expect(find.text('Mala aplicación'), findsOneWidget);
      expect(find.text('Abierto'), findsOneWidget);
      expect(_clave('reclamo-responde-antes'), findsOneWidget);
      expect(_clave('reclamo-enviar'), findsNothing);
    });

    testWidgets('un plazo vencido muestra lo que dice el servidor', (
      tester,
    ) async {
      final demo = demoDePrueba()
        ..rechazarAlAbrir = 'Pasó el plazo para reclamar este trabajo.';
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-motivo-mala_aplicacion'));
      await _escribir(tester, 'reclamo-detalle', 'Dos franjas sin cubrir.');
      await _tocar(tester, _clave('reclamo-enviar'));
      expect(_clave('reclamo-error'), findsOneWidget);
      expect(
        find.text('Pasó el plazo para reclamar este trabajo.'),
        findsOneWidget,
      );
      // Se queda el formulario, con lo escrito.
      expect(find.text('Dos franjas sin cubrir.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('sin red no envía, lo dice y deja reintentar', (tester) async {
      final demo = demoDePrueba();
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-motivo-equipo_ausente'));
      await _escribir(tester, 'reclamo-detalle', 'No llegó el dron.');
      demo.sinRed = true;
      await _tocar(tester, _clave('reclamo-enviar'));
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      demo.sinRed = false;
      await _tocar(tester, _clave('reclamo-enviar'));
      expect(
        (await _guardado(tester, demo))!.motivo,
        MotivoReclamo.equipoAusente,
      );
      expect(_clave('reclamo-enviado'), findsOneWidget);
    });
  });

  group('Ver el reclamo', () {
    testWidgets('muestra estado, conversación y quién escribió cada cosa', (
      tester,
    ) async {
      await abrirReclamo(tester, demoDePrueba(reclamos: [reclamoConHilo()]));
      expect(find.text('Cobertura incompleta'), findsOneWidget);
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.textContaining('Bs 3.000'), findsOneWidget);
      expect(_clave('reclamo-detalle-original'), findsOneWidget);
      expect(find.textContaining('Soporte de AgroYa'), findsOneWidget);
      expect(find.textContaining('La otra parte'), findsWidgets);
      expect(
        find.text('Terminé a las 15:40 y el cliente estaba presente.'),
        findsOneWidget,
      );
      expect(_clave('reclamo-resolucion'), findsNothing);
    });

    testWidgets('con decisión de soporte, la muestra con su reembolso', (
      tester,
    ) async {
      await abrirReclamo(
        tester,
        demoDePrueba(
          reclamos: [
            reclamoConHilo(estado: EstadoReclamo.resuelta, conResolucion: true),
          ],
        ),
      );
      await tester.ensureVisible(_clave('reclamo-resolucion'));
      expect(find.text('Decisión de soporte'), findsOneWidget);
      expect(find.text('Resuelto en parte'), findsOneWidget);
      expect(find.textContaining('Reembolso: Bs 1.200'), findsOneWidget);
      expect(find.text('Se repite la franja norte sin costo.'), findsOneWidget);
      expect(find.textContaining('fuera de la app'), findsOneWidget);
      // Resuelto: ya no admite mensajes ni retiro.
      expect(_clave('reclamo-cerrado'), findsOneWidget);
      expect(_clave('reclamo-escribir'), findsNothing);
      expect(_clave('reclamo-retirar'), findsNothing);
    });

    testWidgets('escribir agrega el mensaje a la conversación', (tester) async {
      await abrirReclamo(tester, demoDePrueba(reclamos: [reclamoConHilo()]));
      await _escribir(tester, 'reclamo-mensaje-campo', 'Adjunto la hora.');
      await _tocar(tester, _clave('reclamo-escribir'));
      await tester.ensureVisible(find.text('Adjunto la hora.'));
      expect(find.text('Adjunto la hora.'), findsOneWidget);
    });

    testWidgets('un mensaje vacío no se envía', (tester) async {
      final demo = demoDePrueba(reclamos: [reclamoConHilo()]);
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-escribir'));
      expect(find.text('Escribe algo para enviar.'), findsOneWidget);
      expect((await _guardado(tester, demo))!.mensajes, hasLength(2));
    });

    testWidgets('quien lo abrió puede retirarlo, con confirmación', (
      tester,
    ) async {
      final demo = demoDePrueba(reclamos: [reclamoConHilo()]);
      await abrirReclamo(tester, demo);
      await _tocar(tester, _clave('reclamo-retirar'));
      expect(find.text('¿Retirar el reclamo?'), findsOneWidget);
      await _tocar(tester, _clave('reclamo-confirmar-retirar'));
      expect((await _guardado(tester, demo))!.estado, EstadoReclamo.retirada);
      expect(find.text('Retirado'), findsOneWidget);
      expect(_clave('reclamo-cerrado'), findsOneWidget);
    });

    testWidgets('quien no lo abrió no ve «Retirar reclamo»', (tester) async {
      await abrirReclamo(
        tester,
        demoDePrueba(lado: LadoReclamo.proveedor, reclamos: [reclamoConHilo()]),
        lado: LadoReclamo.proveedor,
        flavor: Flavor.operador,
      );
      expect(_clave('reclamo-retirar'), findsNothing);
      expect(_clave('reclamo-escribir'), findsOneWidget);
    });

    testWidgets('sin red al cargar ofrece reintentar', (tester) async {
      final demo = demoDePrueba(reclamos: [reclamoConHilo()])..sinRed = true;
      await abrirReclamo(tester, demo);
      expect(
        find.text('Sin conexión. Conéctate para ver o hacer un reclamo.'),
        findsOneWidget,
      );
      demo.sinRed = false;
      await tester.tap(find.text('Reintentar ahora'));
      await asentarSoporte(tester);
      expect(find.text('Cobertura incompleta'), findsOneWidget);
    });
  });
}
