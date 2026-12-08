// La pantalla de calificar al cliente (operador): las estrellas con su palabra,
// las etiquetas y el plazo que entrega el servidor, el comentario opcional,
// los estados de envío, error y sin red, «ya calificaste» y el plazo vencido.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/soporte/soporte_pantallas_test.dart'
    show abrirSoporte, ahoraSoporte, asentarSoporte, cargarFuentesSoporte;

CalificarClienteDemo demoDePrueba() =>
    CalificarClienteDemo(latencia: Duration.zero, reloj: () => ahoraSoporte);

/// Abre la pantalla como la abre el contrato (operador, modo campo).
Future<void> abrirCalificar(
  WidgetTester tester,
  CalificarClienteRepositorio repo, {
  VoidCallback? alCalificar,
  Size tamano = const Size(412, 915),
  double escala = 1,
}) => abrirSoporte(
  tester,
  CalificarClientePantalla(solicitudId: 8, alCalificar: alCalificar),
  flavor: Flavor.operador,
  tamano: tamano,
  escala: escala,
  extra: [RepositoryProvider<CalificarClienteRepositorio>.value(value: repo)],
);

Finder _clave(String clave) => find.byKey(Key(clave));

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.tap(objetivo, warnIfMissed: false);
  await asentarSoporte(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesSoporte);

  testWidgets('el plazo y las etiquetas son los del servidor', (tester) async {
    await abrirCalificar(tester, demoDePrueba());
    expect(find.text('¿Cómo fue trabajar con Marcelo Vaca?'), findsOneWidget);
    // Vence en 7 días desde el «ahora» de la demo: 15 dic 2026.
    expect(
      find.text('Tienes hasta el 15 dic 2026 para calificar.'),
      findsOneWidget,
    );
    for (final c in CalificarClienteDemo.catalogo) {
      expect(_clave('etiqueta-cliente-$c'), findsOneWidget, reason: c);
    }
    expect(find.text('Orden en el lote'), findsOneWidget);
    expect(find.text('Claridad del pedido'), findsOneWidget);
  });

  testWidgets('una etiqueta nueva del servidor se muestra legible', (
    tester,
  ) async {
    await abrirCalificar(tester, _ConCatalogo(['trato_amable']));
    expect(find.text('Trato amable'), findsOneWidget);
  });

  testWidgets('las estrellas dicen su palabra y habilitan el envío', (
    tester,
  ) async {
    await abrirCalificar(tester, demoDePrueba());
    final enviar = _clave('enviar-calificacion-cliente');
    expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNull);
    expect(find.text('Toca una estrella'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('4 estrellas'));
    await tester.pump();
    expect(find.text('Muy bueno'), findsOneWidget);
    expect(tester.widget<BotonPrimarioCampo>(enviar).onPressed, isNotNull);
  });

  testWidgets('califica con etiquetas y comentario y deja «ya calificaste»', (
    tester,
  ) async {
    final demo = demoDePrueba();
    var avisos = 0;
    await abrirCalificar(tester, demo, alCalificar: () => avisos++);
    await tester.tap(find.bySemanticsLabel('5 estrellas'));
    await tester.pump();
    await _tocar(tester, _clave('etiqueta-cliente-comunicacion'));
    await tester.enterText(_clave('comentario-cliente'), 'Todo muy claro');
    await _tocar(tester, _clave('enviar-calificacion-cliente'));
    final dada = demo.dadas[8]!;
    expect(dada.estrellas, 5);
    expect(dada.etiquetas, ['comunicacion']);
    expect(dada.comentario, 'Todo muy claro');
    expect(avisos, 1);
    expect(
      find.text('Gracias. Tu calificación quedó registrada.'),
      findsOneWidget,
    );
    expect(_clave('enviar-calificacion-cliente'), findsNothing);
    expect(find.text('Todo muy claro'), findsOneWidget);
  });

  testWidgets('sin red avisa, conserva lo escrito y deja reintentar', (
    tester,
  ) async {
    final demo = demoDePrueba();
    await abrirCalificar(tester, demo);
    await tester.tap(find.bySemanticsLabel('3 estrellas'));
    await tester.pump();
    await tester.enterText(_clave('comentario-cliente'), 'Llegó tarde');
    demo.sinRed = true;
    await _tocar(tester, _clave('enviar-calificacion-cliente'));
    expect(_clave('error-calificacion'), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(find.text('Llegó tarde'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    demo.sinRed = false;
    await _tocar(tester, _clave('enviar-calificacion-cliente'));
    expect(demo.dadas[8]!.estrellas, 3);
  });

  testWidgets('si ya calificaste, muestra tu calificación sin formulario', (
    tester,
  ) async {
    final demo = demoDePrueba();
    demo.dadas[8] = const CalificacionDada(
      estrellas: 4,
      etiquetas: ['puntualidad'],
      comentario: 'Buen cliente',
    );
    await abrirCalificar(tester, demo);
    expect(
      find.text(
        'Ya calificaste a este cliente. Tu calificación no se puede cambiar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Buen cliente'), findsOneWidget);
    expect(find.text('Puntualidad'), findsOneWidget);
    expect(_clave('enviar-calificacion-cliente'), findsNothing);
  });

  testWidgets('con el plazo vencido lo dice y no deja calificar', (
    tester,
  ) async {
    final demo = demoDePrueba()..plazoVencido = true;
    await abrirCalificar(tester, demo);
    expect(_clave('calificar-cliente-no-puede'), findsOneWidget);
    expect(find.textContaining('El plazo para calificar'), findsOneWidget);
    expect(_clave('enviar-calificacion-cliente'), findsNothing);
  });

  testWidgets('sin red al cargar ofrece reintentar', (tester) async {
    final demo = demoDePrueba()..sinRed = true;
    await abrirCalificar(tester, demo);
    expect(
      find.text('Sin conexión. Conéctate para calificar al cliente.'),
      findsOneWidget,
    );
    demo.sinRed = false;
    await tester.tap(find.text('Reintentar ahora'));
    await asentarSoporte(tester);
    expect(_clave('enviar-calificacion-cliente'), findsOneWidget);
  });
}

/// Un servidor que entrega otro catálogo de etiquetas.
class _ConCatalogo extends CalificarClienteDemo {
  _ConCatalogo(this.codigos) : super(latencia: Duration.zero);

  final List<String> codigos;

  @override
  Future<EstadoCalificacionCliente> estado(int solicitudId) async {
    final base = await super.estado(solicitudId);
    return EstadoCalificacionCliente(
      puedeCalificar: base.puedeCalificar,
      plazoDias: base.plazoDias,
      etiquetas: codigos,
      venceEn: base.venceEn,
      nombreCliente: base.nombreCliente,
    );
  }
}
