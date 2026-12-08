// Goldens de las pantallas de soporte (ADR 0057): «Ayuda y soporte», «Escribir
// a soporte» (formulario y éxito), «Mis tickets» (con tickets, vacía y sin
// red) y el detalle del ticket (respondido y cerrado). Claro en teléfono chico
// y grande, y el chico con el texto al 200 %; un desborde falla antes de
// comparar. Dos de ellas, además, en el flavor operador. Solo macOS (el render
// de texto difiere en Linux).
//
// Se regeneran con
// `flutter test --update-goldens test/nucleo/soporte/goldens_soporte_test.dart`.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ayuda_soporte_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/lista_tickets_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/nuevo_ticket_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'soporte_pantallas_test.dart'
    show
        abrirSoporte,
        ahoraSoporte,
        asentarSoporte,
        cargarFuentesSoporte,
        saltarGoldenSoporte,
        soporteDePrueba;

/// Un PNG de verdad (campo verde con un sol), para que el golden dibuje la
/// captura.
Future<Uint8List> _imagenDePrueba() async {
  final grabador = ui.PictureRecorder();
  final lienzo = Canvas(grabador);
  lienzo.drawRect(
    const Rect.fromLTWH(0, 0, 96, 96),
    Paint()..color = const Color(0xFF5E9B63),
  );
  lienzo.drawCircle(
    const Offset(66, 30),
    14,
    Paint()..color = const Color(0xFFF5B83D),
  );
  final imagen = await grabador.endRecording().toImage(96, 96);
  final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

late Uint8List _captura1;

/// Entrega una imagen de verdad como captura, para que el golden la dibuje.
class _ConFotos extends SoporteDemo {
  _ConFotos({super.tickets, super.app}) : super(reloj: () => ahoraSoporte);

  @override
  Future<Uint8List> captura(String ruta) async => _captura1;
}

/// Todo falla como si no hubiera red.
class _SinRed extends SoporteDemo {
  _SinRed() : super(reloj: () => ahoraSoporte);

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async =>
      throw const SinConexion();
}

CapturaTicket _captura(int id) => CapturaTicket(
  id: id,
  mime: 'image/jpeg',
  peso: 90000,
  urlMiniatura: '/demo/$id',
  urlMedia: '/demo/$id',
);

/// Un ticket con conversación, capturas y respuesta de soporte.
TicketSoporte _conversacion({EstadoTicket estado = EstadoTicket.respondido}) =>
    TicketSoporte(
      id: 3,
      categoria: CategoriaTicket.problemaTecnico,
      asunto: 'No me carga el mapa',
      detalle:
          'Desde ayer el mapa se queda en blanco al abrir la pantalla de '
          'solicitudes. Adjunto una captura.',
      estado: estado,
      app: 'cliente',
      versionApp: '2.0.1',
      creadoEn: ahoraSoporte.subtract(const Duration(days: 2)),
      actualizadoEn: ahoraSoporte.subtract(const Duration(hours: 3)),
      cerradoEn: estado == EstadoTicket.cerrado
          ? ahoraSoporte.subtract(const Duration(days: 1))
          : null,
      cerradoPor: estado == EstadoTicket.cerrado ? 'cliente' : null,
      reabribleHasta: estado == EstadoTicket.cerrado
          ? ahoraSoporte.add(const Duration(days: 13))
          : null,
      capturas: [_captura(1), _captura(2)],
      mensajes: [
        MensajeTicket(
          id: 1,
          autor: AutorTicket.soporte,
          texto:
              'Hola. ¿Puedes actualizar la app y decirnos si el mapa sigue '
              'en blanco?',
          creadoEn: ahoraSoporte.subtract(const Duration(hours: 3)),
        ),
        MensajeTicket(
          id: 2,
          autor: AutorTicket.cliente,
          texto: 'Ya actualicé y funciona. Gracias.',
          creadoEn: ahoraSoporte.subtract(const Duration(hours: 2)),
        ),
      ],
    );

class _Variante {
  const _Variante(this.tamano, this.escala);

  final Size tamano;
  final double escala;

  String get sufijo =>
      'claro_${tamano.width.toInt()}x${tamano.height.toInt()}_x$escala';
}

const _matriz = [
  _Variante(Size(360, 640), 1),
  _Variante(Size(360, 640), 2),
  _Variante(Size(412, 915), 1),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await cargarFuentesSoporte();
    _captura1 = await _imagenDePrueba();
  });

  Future<void> comparar(WidgetTester tester, String nombre) async {
    // Las capturas se decodifican fuera del reloj falso de la prueba.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await asentarSoporte(tester, veces: 4);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  void matriz(
    String nombre,
    Widget Function() pantalla, {
    SoporteRepositorio? Function()? soporte,
    Future<void> Function(WidgetTester tester)? preparar,
  }) {
    for (final v in _matriz) {
      testWidgets('$nombre · ${v.sufijo}', skip: saltarGoldenSoporte, (
        tester,
      ) async {
        await abrirSoporte(
          tester,
          pantalla(),
          soporte: soporte?.call(),
          tamano: v.tamano,
          escala: v.escala,
        );
        await preparar?.call(tester);
        await comparar(tester, '${nombre}_${v.sufijo}');
      });
    }
  }

  matriz('ayuda', () => const AyudaSoportePantalla());

  matriz('nuevo_ticket', () => const NuevoTicketPantalla());

  matriz(
    'nuevo_ticket_enviado',
    () => NuevoTicketPantalla(versionApp: () async => '2.0.1'),
    preparar: (tester) async {
      await tester.tap(find.byKey(const Key('soporte-categoria-consulta')));
      await asentarSoporte(tester);
      final detalle = find.byKey(const Key('soporte-detalle'));
      await tester.dragUntilVisible(
        detalle,
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Cómo cambio.');
      await tester.dragUntilVisible(
        find.byKey(const Key('soporte-asunto')),
        find.byType(ListView),
        const Offset(0, 100),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'Una duda');
      await tester.pump();
      await tester.tap(find.byKey(const Key('soporte-enviar')));
      await asentarSoporte(tester);
    },
  );

  matriz(
    'lista_tickets',
    () => ListaTicketsPantalla(reloj: () => ahoraSoporte),
  );

  matriz(
    'lista_tickets_vacia',
    () => const ListaTicketsPantalla(),
    soporte: () => soporteDePrueba(tickets: const []),
  );

  matriz(
    'lista_tickets_sin_red',
    () => const ListaTicketsPantalla(),
    soporte: _SinRed.new,
  );

  matriz(
    'ticket_detalle',
    () => TicketDetallePantalla(ticketId: 3, reloj: () => ahoraSoporte),
    soporte: () => _ConFotos(tickets: [_conversacion()]),
  );

  matriz(
    'ticket_detalle_cerrado',
    () => TicketDetallePantalla(ticketId: 3, reloj: () => ahoraSoporte),
    soporte: () =>
        _ConFotos(tickets: [_conversacion(estado: EstadoTicket.cerrado)]),
  );

  // El flavor operador: mismo contenido, tema de campo y objetivos de 56.
  for (final (nombre, pantalla, soporte)
      in <(String, Widget Function(), SoporteRepositorio? Function())>[
        ('ayuda', () => const AyudaSoportePantalla(), () => null),
        (
          'ticket_detalle',
          () => TicketDetallePantalla(ticketId: 3, reloj: () => ahoraSoporte),
          () => _ConFotos(tickets: [_conversacion()], app: 'operador'),
        ),
      ]) {
    testWidgets('$nombre · operador', skip: saltarGoldenSoporte, (
      tester,
    ) async {
      await abrirSoporte(
        tester,
        pantalla(),
        soporte: soporte(),
        flavor: Flavor.operador,
      );
      await comparar(tester, '${nombre}_operador_claro_412x915_x1.0');
    });
  }
}
