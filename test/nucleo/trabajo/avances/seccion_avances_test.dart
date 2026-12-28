// «Fotos del avance» (ADR 0066): qué ve y qué puede cada parte, y que subir
// con mala señal no pierda ni duplique la foto.

import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/trabajo/avances/avances.dart';
import 'package:agroya/nucleo/trabajo/avances/avances_demo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../marketplace/dobles_foto.dart';
import '../ayudas_trabajo.dart' show asentar, cargarFuentesTrabajo;
import 'ayudas_avances.dart';

/// Anota el identificador, el comentario y los bytes de cada intento.
class _Anotado extends AvancesDemo {
  _Anotado() : super(parte: ParteTrabajo.proveedor);

  final intentos = <(String, String?, Uint8List)>[];

  /// El servidor guarda la foto, pero la respuesta se pierde.
  bool pierdeRespuesta = false;

  @override
  Future<Avance> subir(
    int solicitudId, {
    required String uuid,
    required Uint8List bytes,
    String? comentario,
    void Function(double avance)? alAvanzar,
  }) async {
    intentos.add((uuid, comentario, bytes));
    final r = await super.subir(
      solicitudId,
      uuid: uuid,
      bytes: bytes,
      comentario: comentario,
    );
    if (pierdeRespuesta) {
      pierdeRespuesta = false;
      throw const SinConexion();
    }
    return r;
  }
}

Finder _clave(String clave) => find.byKey(ValueKey(clave));

void main() {
  setUpAll(cargarFuentesTrabajo);

  group('operador', () {
    Future<void> elegir(WidgetTester tester) async {
      await tocar(tester, 'avances-agregar');
      await tocar(tester, 'avance-foto-galeria');
      expect(_clave('avance-vista-previa'), findsOneWidget);
    }

    testWidgets('elige, comenta y sube; la foto queda en la lista', (
      tester,
    ) async {
      final repo = _Anotado();
      await montarAvances(tester, repo, parte: ParteTrabajo.proveedor);
      expect(_clave('avances-vacio'), findsOneWidget);
      expect(
        find.text('Evita que se vean personas o viviendas.'),
        findsOneWidget,
      );

      await elegir(tester);
      expect(repo.intentos, isEmpty, reason: 'primero la vista previa');
      await tester.enterText(_clave('avance-comentario'), 'Lote norte listo');
      await tocar(tester, 'avance-subir');

      expect(_clave('avance-vista-previa'), findsNothing);
      expect(find.text('Lote norte listo'), findsOneWidget);
      expect(find.text('1 de 20'), findsOneWidget);
    });

    testWidgets('sin señal la foto sigue ahí y reintentar no la duplica', (
      tester,
    ) async {
      final repo = _Anotado()..pierdeRespuesta = true;
      await montarAvances(tester, repo, parte: ParteTrabajo.proveedor);
      await elegir(tester);
      await tester.enterText(_clave('avance-comentario'), 'Lote norte listo');
      await tocar(tester, 'avance-subir');

      expect(_clave('avance-aviso'), findsOneWidget);
      expect(_clave('avance-vista-previa'), findsOneWidget);
      expect(find.text('Lote norte listo'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tocar(tester, 'avance-subir');
      expect(_clave('avance-vista-previa'), findsNothing);
      expect(repo.intentos, hasLength(2));
      expect(repo.intentos[1], repo.intentos[0]);
      expect(find.text('1 de 20'), findsOneWidget);
    });

    testWidgets('salir sin subirla pide confirmación', (tester) async {
      await montarAvances(tester, _Anotado(), parte: ParteTrabajo.proveedor);
      await elegir(tester);
      await tester.binding.handlePopRoute();
      await asentar(tester);
      expect(find.text('¿Salir sin subir la foto?'), findsOneWidget);
      await tester.tap(find.text('Seguir aquí'));
      await asentar(tester);
      expect(_clave('avance-vista-previa'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await asentar(tester);
      await tocar(tester, 'avance-salir');
      expect(_clave('avance-vista-previa'), findsNothing);
    });

    testWidgets('sin cámara lo dice en la sección', (tester) async {
      await montarAvances(
        tester,
        _Anotado(),
        parte: ParteTrabajo.proveedor,
        selector: SelectorImagenFalso()..sinCamara = true,
      );
      await tocar(tester, 'avances-agregar');
      await tocar(tester, 'avance-foto-camara');
      expect(_clave('avances-aviso'), findsOneWidget);
    });

    testWidgets('quitar pide confirmación', (tester) async {
      await montarAvances(
        tester,
        repoOperador(),
        parte: ParteTrabajo.proveedor,
      );
      await tocar(tester, 'avance-quitar-2');
      await tester.tap(find.text('Volver'));
      await asentar(tester);
      expect(_clave('avance-2'), findsOneWidget);

      await tocar(tester, 'avance-quitar-2');
      await tocar(tester, 'avance-quitar-confirmar');
      expect(_clave('avance-2'), findsNothing);
      expect(_clave('avance-1'), findsOneWidget);
    });

    testWidgets('si quitar falla, la foto sigue y se dice', (tester) async {
      final repo = repoOperador();
      await montarAvances(tester, repo, parte: ParteTrabajo.proveedor);
      await tocar(tester, 'avance-quitar-2');
      repo.falla = const SinConexion();
      await tocar(tester, 'avance-quitar-confirmar');
      expect(_clave('avance-2'), findsOneWidget);
      expect(_clave('avances-aviso'), findsOneWidget);
    });

    testWidgets('en el máximo lo dice y no ofrece agregar', (tester) async {
      await montarAvances(
        tester,
        repoOperador(fotos: 3, maximo: 3),
        parte: ParteTrabajo.proveedor,
      );
      expect(_clave('avances-agregar'), findsNothing);
      expect(_clave('avances-maximo'), findsOneWidget);
    });

    testWidgets('terminado: las ve, sin agregar ni quitar', (tester) async {
      await montarAvances(
        tester,
        AvancesDemo(
          parte: ParteTrabajo.proveedor,
          fotos: fotosDePrueba(2),
          enMarcha: (_) async => false,
        ),
        parte: ParteTrabajo.proveedor,
        enMarcha: false,
      );
      expect(_clave('avance-2'), findsOneWidget);
      expect(_clave('avances-agregar'), findsNothing);
      expect(_clave('avances-maximo'), findsNothing);
      expect(_clave('avance-quitar-2'), findsNothing);
    });
  });

  group('cliente', () {
    testWidgets('sin fotos explica que el operador las subirá', (tester) async {
      await montarAvances(tester, AvancesDemo(), parte: ParteTrabajo.cliente);
      expect(
        find.text('El operador subirá aquí fotos mientras trabaja.'),
        findsOneWidget,
      );
      expect(_clave('avances-agregar'), findsNothing);
    });

    testWidgets('las ve con fecha y comentario, sin subir ni quitar, y las '
        'abre en grande', (tester) async {
      await montarAvances(
        tester,
        AvancesDemo(fotos: fotosDePrueba(5)),
        parte: ParteTrabajo.cliente,
      );
      expect(find.text('23 nov, 07:05'), findsOneWidget);
      expect(
        find.text('Terminamos el lote norte, falta el sur.'),
        findsOneWidget,
      );
      expect(find.text('Quitar'), findsNothing);
      expect(_clave('avances-agregar'), findsNothing);
      expect(_clave('avance-1'), findsNothing);
      await tocar(tester, 'avances-ver-todas');
      expect(_clave('avance-1'), findsOneWidget);

      await tocar(tester, 'avance-ver-1');
      expect(find.byTooltip('Cerrar las fotos'), findsOneWidget);
    });

    testWidgets('una foto nueva aparece sola con el evento', (tester) async {
      final bus = BusDeCambios();
      addTearDown(bus.cerrar);
      // El operador sube a este mismo trabajo desde su teléfono.
      final repo = _Anotado();
      await montarAvances(tester, repo, parte: ParteTrabajo.cliente, bus: bus);
      expect(_clave('avances-vacio'), findsOneWidget);
      await repo.subir(16, uuid: 'a', bytes: fotoDePrueba, comentario: 'Listo');
      bus.publicarCambio(
        16,
        fuente: FuenteDeCambio.socket,
        tipoDeAviso: 'avance_registrado',
      );
      await tester.pump(const Duration(seconds: 1));
      await asentar(tester);
      expect(find.text('Listo'), findsOneWidget);
    });

    testWidgets('terminado y sin fotos no hay sección', (tester) async {
      await montarAvances(
        tester,
        AvancesDemo(),
        parte: ParteTrabajo.cliente,
        enMarcha: false,
      );
      expect(find.text('Fotos del avance'), findsNothing);
      expect(find.byType(TarjetaPaginaCampo), findsNothing);
    });

    testWidgets('si no cargan, lo dice y deja reintentar', (tester) async {
      await montarAvances(
        tester,
        AvancesDemo(fotos: fotosDePrueba(1))..falla = const SinConexion(),
        parte: ParteTrabajo.cliente,
      );
      expect(_clave('avances-error'), findsOneWidget);
      await tocar(tester, 'avances-reintentar');
      expect(_clave('avance-1'), findsOneWidget);
    });

    testWidgets('un trabajo que no es de la cuenta no muestra la sección', (
      tester,
    ) async {
      await montarAvances(
        tester,
        AvancesDemo()
          ..falla = const OperacionRechazada('No encontrado.', codigo: 404),
        parte: ParteTrabajo.cliente,
      );
      expect(find.text('Fotos del avance'), findsNothing);
    });
  });

  testWidgets('con texto al 200 % a 360 no se corta nada', (tester) async {
    await montarAvances(
      tester,
      repoOperador(fotos: 5),
      parte: ParteTrabajo.proveedor,
      escala: 2,
    );
    await tocar(tester, 'avances-agregar');
    await tocar(tester, 'avance-foto-galeria');
    expect(tester.takeException(), isNull);
  });
}
