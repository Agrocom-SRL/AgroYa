// Goldens de la pantalla de calificar al cliente (flavor operador, modo
// campo): el formulario con una calificación a medias, «ya calificaste», el
// plazo vencido y el estado sin red. A 360 (también con el texto al 200 %) y a
// 412; un desborde falla antes de comparar. Solo macOS (el render de texto
// difiere en Linux).
//
// Se regeneran con
// `flutter test --update-goldens test/operador/calificar_cliente/goldens_calificar_cliente_test.dart`.

import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/soporte/soporte_pantallas_test.dart'
    show asentarSoporte, cargarFuentesSoporte, saltarGoldenSoporte;
import 'calificar_cliente_pantalla_test.dart' show abrirCalificar, demoDePrueba;

class _Variante {
  const _Variante(this.tamano, this.escala);

  final Size tamano;
  final double escala;

  String get sufijo =>
      'operador_claro_${tamano.width.toInt()}x${tamano.height.toInt()}'
      '_x$escala';
}

const _matriz = [
  _Variante(Size(360, 640), 1),
  _Variante(Size(360, 640), 2),
  _Variante(Size(412, 915), 1),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesSoporte);

  void matriz(
    String nombre,
    CalificarClienteRepositorio Function() repo, {
    Future<void> Function(WidgetTester)? preparar,
  }) {
    for (final v in _matriz) {
      testWidgets('$nombre · ${v.sufijo}', skip: saltarGoldenSoporte, (
        tester,
      ) async {
        await abrirCalificar(
          tester,
          repo(),
          tamano: v.tamano,
          escala: v.escala,
        );
        await preparar?.call(tester);
        await asentarSoporte(tester, veces: 4);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${nombre}_${v.sufijo}.png'),
        );
      });
    }
  }

  matriz(
    'formulario',
    demoDePrueba,
    preparar: (tester) async {
      await tester.tap(find.bySemanticsLabel('4 estrellas'));
      await tester.pump();
      for (final c in ['puntualidad', 'acceso_lote']) {
        final etiqueta = find.byKey(Key('etiqueta-cliente-$c'));
        // Con el texto muy ampliado la lista aún no construyó la etiqueta.
        await tester.dragUntilVisible(
          etiqueta,
          find.byType(ListView),
          const Offset(0, -120),
        );
        await tester.tap(etiqueta, warnIfMissed: false);
        await asentarSoporte(tester, veces: 2);
      }
    },
  );

  matriz('ya_calificaste', () {
    final demo = demoDePrueba();
    demo.dadas[8] = CalificacionDada(
      estrellas: 4,
      etiquetas: const ['puntualidad', 'acceso_lote'],
      comentario: 'Lote bien señalizado y buen trato.',
      creadaEn: DateTime(2026, 12, 7),
    );
    return demo;
  });

  matriz('plazo_vencido', () => demoDePrueba()..plazoVencido = true);

  matriz('sin_red', () => demoDePrueba()..sinRed = true);
}
