import 'dart:convert';

import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un motor de mapa que solo anota lo que le piden.
class _MotorFalso implements MotorMapaCampo {
  final encuadres = <List<GeoPunto>>[];
  final movimientos = <(GeoPunto, double)>[];
  ValueChanged<double>? aviso;

  @override
  set alCambiarZoom(ValueChanged<double>? aviso) => this.aviso = aviso;

  @override
  Future<void> encuadrar(
    List<GeoPunto> puntos, {
    required EdgeInsets relleno,
    required double zoomMaximo,
    bool animado = false,
  }) async => encuadres.add(puntos);

  @override
  void moverA(GeoPunto centro, double zoom, {required bool animado}) =>
      movimientos.add((centro, zoom));

  @override
  void zoomA(double zoom, {required bool animado}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('camaraParaEncuadrar', () {
    const tamano = Size(400, 800);

    test('sin puntos o sin tamaño no hay cámara', () {
      expect(
        camaraParaEncuadrar(
          puntos: const [],
          tamano: tamano,
          relleno: EdgeInsets.zero,
          zoomMaximo: 16,
        ),
        isNull,
      );
      expect(
        camaraParaEncuadrar(
          puntos: const [GeoPunto(-17, -63)],
          tamano: Size.zero,
          relleno: EdgeInsets.zero,
          zoomMaximo: 16,
        ),
        isNull,
      );
    });

    test('un solo punto queda al centro con el zoom máximo', () {
      final c = camaraParaEncuadrar(
        puntos: const [GeoPunto(-17.5, -63.1)],
        tamano: tamano,
        relleno: const EdgeInsets.all(40),
        zoomMaximo: 13,
      )!;
      expect(c.zoom, 13);
      expect(c.centro.latitude, closeTo(-17.5, 1e-6));
      expect(c.centro.longitude, closeTo(-63.1, 1e-6));
    });

    test('varios puntos quedan dentro y al centro de la zona libre', () {
      const puntos = [GeoPunto(-17, -63), GeoPunto(-18, -62)];
      final c = camaraParaEncuadrar(
        puntos: puntos,
        tamano: tamano,
        relleno: const EdgeInsets.all(40),
        zoomMaximo: 16,
      )!;
      expect(c.zoom, lessThan(16));
      expect(c.zoom, greaterThanOrEqualTo(AmbitoMapaCampo.zoomMinimo));
      expect(c.centro.longitude, closeTo(-62.5, 1e-6));
      expect(c.centro.latitude, inInclusiveRange(-18, -17));
    });

    test('un relleno desigual corre el centro hacia la zona libre', () {
      const puntos = [GeoPunto(-17, -63), GeoPunto(-18, -62)];
      final parejo = camaraParaEncuadrar(
        puntos: puntos,
        tamano: tamano,
        relleno: const EdgeInsets.all(40),
        zoomMaximo: 16,
      )!;
      final conHoja = camaraParaEncuadrar(
        puntos: puntos,
        tamano: tamano,
        relleno: const EdgeInsets.fromLTRB(40, 40, 40, 400),
        zoomMaximo: 16,
      )!;
      // Con la hoja abajo, la cámara mira más al sur para que los puntos
      // queden arriba.
      expect(conHoja.centro.latitude, lessThan(parejo.centro.latitude));
    });
  });

  test('proyectar y desproyectar vuelven al mismo punto', () {
    const escala = 256 * 4096.0;
    final p = desproyectarMercator(
      proyectarMercator(-17.78, -63.18, escala),
      escala,
    );
    expect(p.latitude, closeTo(-17.78, 1e-9));
    expect(p.longitude, closeTo(-63.18, 1e-9));
  });

  group('estiloMapaGoogle', () {
    final paletas = [PaletaCampo.claroCliente, PaletaCampo.oscuro];

    test('es JSON válido en claro y oscuro, con y sin detalle', () {
      for (final paleta in paletas) {
        for (final detalle in [true, false]) {
          final reglas =
              jsonDecode(estiloMapaGoogle(paleta, detalle: detalle)) as List;
          expect(reglas, isNotEmpty);
        }
      }
    });

    test('con detalle quedan los nombres; sin detalle se apagan', () {
      final paleta = PaletaCampo.claroCliente;
      bool apagaNombres(String estilo) => (jsonDecode(estilo) as List).any(
        (r) =>
            (r as Map)['featureType'] == null &&
            r['elementType'] == 'labels' &&
            jsonEncode(r['stylers']).contains('off'),
      );
      expect(apagaNombres(estiloMapaGoogle(paleta)), isTrue);
      expect(apagaNombres(estiloMapaGoogle(paleta, detalle: true)), isFalse);
    });
  });

  group('pines', () {
    test('la punta del pin queda dentro del mapa de bits, abajo', () {
      const pin = PinLugarGoogle(
        color: Colors.green,
        sombra: Colors.black,
        lado: 44,
      );
      expect(pin.ancla.dx, 0.5);
      expect(pin.ancla.dy, inExclusiveRange(0.5, 1));
    });

    test('dos pines distintos no comparten mapa de bits', () {
      const a = PinLugarGoogle(
        color: Colors.green,
        sombra: Colors.black,
        lado: 44,
      );
      const b = PinLugarGoogle(
        color: Colors.grey,
        sombra: Colors.black,
        lado: 34,
      );
      expect(a.clave, isNot(b.clave));
    });

    testWidgets('el pin y el círculo se pintan como mapa de bits', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await const PinLugarGoogle(
          color: Colors.green,
          sombra: Colors.black,
          lado: 40,
        ).pintar(2);
        await const CirculoIconoGoogle(
          icono: Icons.flight_rounded,
          relleno: Colors.green,
          tinta: Colors.white,
          sombra: Colors.black,
        ).pintar(2);
      });
    });
  });

  group('ConfiguracionMapa', () {
    tearDown(() {
      ConfiguracionMapa.conGoogle = false;
      ConfiguracionMapa.teselas = true;
    });

    test('bajo flutter test no hay Google Maps', () {
      expect(googleMapsDisponible(), isFalse);
    });

    test('usa Google solo con teselas y con Google disponible', () {
      ConfiguracionMapa.conGoogle = true;
      ConfiguracionMapa.teselas = true;
      expect(ConfiguracionMapa.usaGoogle(), isTrue);
      expect(ConfiguracionMapa.usaGoogle(false), isFalse);
      ConfiguracionMapa.teselas = false;
      expect(ConfiguracionMapa.usaGoogle(), isFalse);
      expect(ConfiguracionMapa.usaGoogle(true), isTrue);
      ConfiguracionMapa.conGoogle = false;
      expect(ConfiguracionMapa.usaGoogle(true), isFalse);
    });

    Future<void> responder(Object? Function() respuesta) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ConfiguracionMapa.canalNativo, (llamada) {
            expect(llamada.method, 'tieneClaveGoogle');
            return Future.sync(respuesta);
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ConfiguracionMapa.canalNativo, null),
      );
    }

    test('sin clave en el build, los mapas usan el respaldo', () async {
      ConfiguracionMapa.conGoogle = true;
      await responder(() => false);
      await ConfiguracionMapa.detectarClaveGoogle();
      expect(ConfiguracionMapa.conGoogle, isFalse);
    });

    test('con clave, sigue con Google Maps', () async {
      ConfiguracionMapa.conGoogle = true;
      await responder(() => true);
      await ConfiguracionMapa.detectarClaveGoogle();
      expect(ConfiguracionMapa.conGoogle, isTrue);
    });

    test('si el lado nativo falla, no cambia nada', () async {
      ConfiguracionMapa.conGoogle = true;
      await responder(() => throw PlatformException(code: 'x'));
      await ConfiguracionMapa.detectarClaveGoogle();
      expect(ConfiguracionMapa.conGoogle, isTrue);
      // Sin canal registrado.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ConfiguracionMapa.canalNativo, null);
      await ConfiguracionMapa.detectarClaveGoogle();
      expect(ConfiguracionMapa.conGoogle, isTrue);
    });

    test('sin Google en la plataforma no pregunta', () async {
      ConfiguracionMapa.conGoogle = false;
      var preguntas = 0;
      await responder(() {
        preguntas++;
        return true;
      });
      await ConfiguracionMapa.detectarClaveGoogle();
      expect(preguntas, 0);
      expect(ConfiguracionMapa.conGoogle, isFalse);
    });
  });

  testWidgets('el ámbito encuadra con el motor de Google conectado', (
    tester,
  ) async {
    late MapaControladoCampo ambito;
    await tester.pumpWidget(
      AmbitoMapaCampo(
        child: Builder(
          builder: (context) {
            ambito = AmbitoMapaCampo.de(context)!;
            return const SizedBox();
          },
        ),
      ),
    );
    // Sin mapa montado ni motor, recentrar no hace nada (ni falla).
    ambito.encuadrar(const [GeoPunto(-17, -63)]);

    final motor = _MotorFalso();
    ambito.vincularMotor(motor);
    const puntos = [GeoPunto(-17, -63), GeoPunto(-18, -62)];
    ambito
      ..encuadrar(puntos)
      ..encuadrar(const [])
      ..irA(const GeoPunto(-17, -63), 30);
    expect(motor.encuadres, [puntos]);
    expect(motor.movimientos.single.$2, AmbitoMapaCampo.zoomMaximo);

    ambito.desvincularMotor(motor);
    ambito.encuadrar(puntos);
    expect(motor.encuadres, hasLength(1));
  });
}
