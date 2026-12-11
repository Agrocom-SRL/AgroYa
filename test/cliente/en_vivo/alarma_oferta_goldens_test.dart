// La alarma de «un operador aceptó tu solicitud» y el banner de oferta nueva
// del cliente, en el claro del cliente a 360 x 640 y 412 x 915, con la fuente
// real. Los goldens solo corren en macOS; el resto corre en cualquier
// plataforma.

import 'dart:io' show Platform;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_host.dart';
import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/cifra_campo.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

final bool _conGoldens = Platform.isMacOS;

const _chico = Size(360, 640);
const _grande = Size(412, 915);

OfertaRecibida _oferta(String precio, {int numero = 1, bool acepta = true}) =>
    OfertaRecibida(
      id: '9',
      solicitudId: '40',
      numero: numero,
      autor: AutorOferta.proveedor,
      precioHa: Decimal.parse(precio),
      montoEstimado: Decimal.parse('12000'),
      estado: EstadoOferta.vigente,
      aceptaPropuesta: acepta,
      proveedor: const ProveedorOfertante(
        id: 'p1',
        nombre: 'Mamani Agroservicios',
        calificacion: 4.5,
        calificaciones: 3,
        tasaCancelacion: 0,
      ),
    );

AlertaCliente _alerta({
  String precio = '100.0000',
  bool completa = true,
  int numero = 1,
}) => AlertaCliente(
  Aviso(
    id: 1,
    tipo: 'oferta_recibida',
    titulo:
        '«Mamani Agroservicios» ofrece 100.0000 por hectárea en la solicitud #40.',
    recursoTipo: 'solicitud',
    recursoId: 40,
    leida: false,
    creadaEn: DateTime(2026, 12, 8, 10),
  ),
  pantallaCompleta: completa,
  oferta: _oferta(precio, numero: numero, acepta: completa),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  Future<void> montar(
    WidgetTester tester, {
    Size tamano = _grande,
    double escala = 1.0,
    ValueChanged<RespuestaAlarmaCliente>? alResponder,
    AlertaCliente? alerta,
    Widget Function(AlertaCliente)? vista,
  }) async {
    final a = alerta ?? _alerta();
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: vista != null
            ? vista(a)
            : AlarmaOfertaPantalla(
                alerta: a,
                alResponder: alResponder ?? (_) {},
              ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final tamano in {'360x640': _chico, '412x915': _grande}.entries) {
    testWidgets('alarma de oferta aceptada, claro a ${tamano.key}', (
      tester,
    ) async {
      await montar(tester, tamano: tamano.value);
      expect(
        find.text('Mamani Agroservicios aceptó tu precio'),
        findsOneWidget,
      );
      expect(find.textContaining('#40'), findsNothing);
      expect(find.text('Ver oferta'), findsOneWidget);
      expect(find.text('Ahora no'), findsOneWidget);
      if (!_conGoldens) return;
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/alarma_oferta_claro_${tamano.key}_x2.png'),
      );
    });
  }

  testWidgets('alarma al 200 % a 360x640, claro', (tester) async {
    await montar(tester, tamano: _chico, escala: 2);
    expect(tester.takeException(), isNull);
    if (!_conGoldens) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/alarma_oferta_claro_360x640_texto2_x2.png'),
    );
  });

  testWidgets('con el texto al 200 % no se desborda y se puede responder', (
    tester,
  ) async {
    final respuestas = <RespuestaAlarmaCliente>[];
    await montar(
      tester,
      tamano: _chico,
      escala: 2,
      alResponder: respuestas.add,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Ver oferta'));
    await tester.tap(find.text('Ver oferta'));
    await tester.tap(find.text('Ahora no'));
    expect(respuestas, [
      RespuestaAlarmaCliente.ver,
      RespuestaAlarmaCliente.ahoraNo,
    ]);
  });

  testWidgets('los botones miden al menos 48 y llevan etiqueta', (
    tester,
  ) async {
    await montar(tester);
    final semantics = tester.ensureSemantics();
    for (final texto in ['Ver oferta', 'Ahora no']) {
      final tam = tester.getSize(
        find.ancestor(
          of: find.text(texto),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(tam.height, greaterThanOrEqualTo(48), reason: texto);
    }
    expect(
      find.bySemanticsLabel('Alarma: un operador aceptó tu solicitud'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('la alarma muestra el precio sin ceros de relleno', (
    tester,
  ) async {
    await montar(tester, alerta: _alerta(precio: '117.0000'));
    final cifra = tester.widget<CifraCampo>(
      find.byKey(const ValueKey('alarma-precio')),
    );
    expect(cifra.prefijo, 'Bs');
    expect(cifra.valor, '117');
    expect(cifra.unidad, '/ha');
    expect(find.textContaining('0000'), findsNothing);

    await montar(tester, alerta: _alerta(precio: '117.5000'));
    final cifra2 = tester.widget<CifraCampo>(
      find.byKey(const ValueKey('alarma-precio')),
    );
    expect(cifra2.valor, '117,50');
  });

  Widget banner(AlertaCliente a) => Scaffold(
    body: Stack(
      children: [
        const Center(child: Text('inicio')),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: BannerOfertaCliente(
              key: const ValueKey('el-banner'),
              alerta: a,
              alVer: () {},
              alCerrar: () {},
            ),
          ),
        ),
      ],
    ),
  );

  for (final tamano in {'360x640': _chico, '412x915': _grande}.entries) {
    for (final escala in [1.0, 2.0]) {
      testWidgets('banner de oferta nueva, claro a ${tamano.key} x$escala', (
        tester,
      ) async {
        await montar(
          tester,
          tamano: tamano.value,
          escala: escala,
          alerta: _alerta(precio: '117.0000', completa: false),
          vista: banner,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Nueva oferta'), findsOneWidget);
        expect(
          find.text('Mamani Agroservicios ofrece Bs 117/ha'),
          findsOneWidget,
        );
        expect(find.textContaining('117.0000'), findsNothing);
        if (!_conGoldens) return;
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/banner_oferta_claro_${tamano.key}_x${escala.toInt()}.png',
          ),
        );
      });
    }
  }

  testWidgets('el banner formatea 117.5000 y marca contraoferta', (
    tester,
  ) async {
    await montar(
      tester,
      alerta: _alerta(precio: '117.5000', completa: false, numero: 2),
      vista: banner,
    );
    expect(find.text('Contraoferta'), findsOneWidget);
    expect(
      find.text('Mamani Agroservicios ofrece Bs 117,50/ha'),
      findsOneWidget,
    );
  });

  testWidgets('el banner respeta el área segura y el Ver mide 48', (
    tester,
  ) async {
    await montar(tester, alerta: _alerta(completa: false), vista: banner);
    tester.view.padding = const FakeViewPadding(top: 100);
    addTearDown(tester.view.resetPadding);
    await tester.pump();
    final caja = tester.getTopLeft(find.byKey(const ValueKey('el-banner')));
    expect(caja.dy, greaterThanOrEqualTo(50));
    final ver = tester.getSize(
      find.ancestor(
        of: find.text('Ver'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(ver.height, greaterThanOrEqualTo(48));
  });
}
