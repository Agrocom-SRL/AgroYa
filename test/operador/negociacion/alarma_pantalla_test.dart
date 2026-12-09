// La alarma de solicitudes nuevas del operador, en el claro y el oscuro de
// campo, a 360 x 640 y 412 x 915, con la fuente real. Los goldens solo corren
// en macOS; el resto de las comprobaciones corre en cualquier plataforma.

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/alarma_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _conGoldens = Platform.isMacOS;

const _chico = Size(360, 640);
const _grande = Size(412, 915);

SolicitudAbierta _solicitud(
  int id, {
  bool urgente = true,
  bool conFoto = false,
  int? dias,
}) => SolicitudAbierta(
  id: id,
  hectareas: Decimal.parse('120'),
  precioHaPropuesto: Decimal.parse('85'),
  ofertasVigentes: 0,
  lugar: 'Ñuflo de Chávez, Santa Cruz',
  cultivo: 'Soya',
  urgente: urgente,
  tipoAplicacion: 'Fungicida',
  diasRestantes: dias,
  fotoPortadaUrl: conFoto ? 'https://ejemplo.test/f.jpg' : null,
  ventanaDesde: DateTime(2026, 12, 15),
  ventanaHasta: DateTime(2026, 12, 20),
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
    WidgetTester tester,
    AlertaVivo alerta, {
    required ModoVisualCampo modo,
    Size tamano = _grande,
    double escala = 1.0,
    bool esperar = true,
    ValueChanged<RespuestaAlarma>? alResponder,
    ImageProvider Function(String url)? proveedorDeFoto,
  }) async {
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
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: AlarmaPantalla(
          alerta: alerta,
          alResponder: alResponder ?? (_) {},
          proveedorDeFoto: proveedorDeFoto,
        ),
      ),
    );
    if (esperar) {
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/imagenes/cultivo_soya.jpg'),
          tester.element(find.byType(AlarmaPantalla)),
        ),
      );
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> golden(WidgetTester tester, String nombre) async {
    if (!_conGoldens) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  final tamanos = {'360x640': _chico, '412x915': _grande};

  for (final tamano in tamanos.entries) {
    for (final escala in [1.0, 2.0]) {
      final x = escala == 1 ? 'x1' : 'x2';
      testWidgets('alerta urgente, ${tamano.key} $x', (tester) async {
        await montar(
          tester,
          AlertaSolicitudes([_solicitud(1, dias: 2)]),
          modo: ModoVisualCampo.oscuro,
          tamano: tamano.value,
          escala: escala,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Nueva solicitud'), findsOneWidget);
        expect(find.text('Urgente · faltan 2 días'), findsOneWidget);
        expect(find.textContaining('120'), findsWidgets);
        expect(find.text('Soya · Fungicida'), findsOneWidget);
        expect(find.text('Ñuflo de Chávez, Santa Cruz'), findsOneWidget);
        expect(find.text('Ver solicitud'), findsOneWidget);
        expect(find.text('Ahora no'), findsOneWidget);
        await golden(tester, 'alarma_urgente_${tamano.key}_$x');
      });

      testWidgets('alerta sin urgencia, ${tamano.key} $x', (tester) async {
        await montar(
          tester,
          AlertaSolicitudes([_solicitud(1, urgente: false)]),
          modo: ModoVisualCampo.oscuro,
          tamano: tamano.value,
          escala: escala,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('alarma-urgente')), findsNothing);
        await golden(tester, 'alarma_${tamano.key}_$x');
      });
    }
  }

  testWidgets('con foto de portada la pide; sin foto, el cultivo', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1, conFoto: true)]),
      modo: ModoVisualCampo.oscuro,
      esperar: false,
    );
    expect(find.byKey(const ValueKey('alarma-foto-terreno')), findsOneWidget);
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.oscuro,
    );
    expect(find.byKey(const ValueKey('alarma-foto-terreno')), findsNothing);
  });

  testWidgets('si la foto falla o tarda, se ve el cultivo y no negro', (
    tester,
  ) async {
    final cultivo = find.image(
      const AssetImage('assets/imagenes/cultivo_soya.jpg'),
    );
    for (final ImageProvider proveedor in [_FotoQueFalla(), _FotoQueTarda()]) {
      await montar(
        tester,
        AlertaSolicitudes([_solicitud(1, conFoto: true)]),
        modo: ModoVisualCampo.oscuro,
        proveedorDeFoto: (_) => proveedor,
      );
      expect(tester.takeException(), isNull);
      expect(cultivo, findsOneWidget);
      expect(find.byKey(const ValueKey('alarma-foto-terreno')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('alarma-foto-terreno')),
          matching: find.byType(RawImage),
        ),
        findsNothing,
      );
    }
  });

  testWidgets('la foto que carga queda sobre el cultivo', (tester) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1, conFoto: true)]),
      modo: ModoVisualCampo.oscuro,
      proveedorDeFoto: (_) => MemoryImage(_pngDeUnPixel),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('alarma-foto-terreno')),
        matching: find.byType(RawImage),
      ),
      findsOneWidget,
    );
  });

  testWidgets('la insignia usa los días del servidor', (tester) async {
    final casos = {
      3: 'Urgente · faltan 3 días',
      1: 'Urgente · falta 1 día',
      0: 'Urgente · último día',
      null: 'Urgente',
    };
    for (final caso in casos.entries) {
      await montar(
        tester,
        AlertaSolicitudes([_solicitud(1, dias: caso.key)]),
        modo: ModoVisualCampo.oscuro,
      );
      expect(find.text(caso.value), findsOneWidget, reason: '${caso.key}');
    }
  });

  testWidgets('con texto grande avisa que hay más y los botones no tapan', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1, dias: 2)]),
      modo: ModoVisualCampo.oscuro,
      tamano: _chico,
      escala: 2,
    );
    double opacidad() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byKey(const ValueKey('alarma-hay-mas')),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    expect(opacidad(), 1);
    final zona = tester.getRect(find.byType(SingleChildScrollView));
    expect(
      zona.bottom,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(BotonPrimarioCampo)).dy + 0.5,
      ),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(opacidad(), 0);
    expect(find.text('Ñuflo de Chávez, Santa Cruz'), findsOneWidget);
  });

  testWidgets('varias solicitudes dicen cuántas y llevan a la lista', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1), _solicitud(2, urgente: false)]),
      modo: ModoVisualCampo.oscuro,
      tamano: _chico,
    );
    expect(find.text('2 solicitudes nuevas'), findsOneWidget);
    expect(find.text('Ver solicitudes'), findsOneWidget);
    await golden(tester, 'alarma_varias_360x640_x2');
  });

  testWidgets('sin la urgencia del servidor no hay insignia', (tester) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1, urgente: false)]),
      modo: ModoVisualCampo.oscuro,
    );
    expect(find.text('Urgente'), findsNothing);
  });

  testWidgets('los botones miden al menos 56 y responden', (tester) async {
    final respuestas = <RespuestaAlarma>[];
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.oscuro,
      alResponder: respuestas.add,
    );
    expect(
      tester.getSize(find.byType(BotonPrimarioCampo)).height,
      greaterThanOrEqualTo(56),
    );
    expect(
      tester.getSize(find.widgetWithText(TextButton, 'Ahora no')).height,
      greaterThanOrEqualTo(56),
    );
    await tester.tap(find.text('Ver solicitud'));
    await tester.tap(find.text('Ahora no'));
    expect(respuestas, [RespuestaAlarma.ver, RespuestaAlarma.ahoraNo]);
  });

  testWidgets('con el texto al 200 % no desborda a 360 de ancho', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.oscuro,
      tamano: _chico,
      escala: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Ver solicitud'), findsOneWidget);
  });

  testWidgets('la alarma se anuncia a los lectores de pantalla', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.oscuro,
    );
    expect(
      find.bySemanticsLabel('Alarma de solicitudes nuevas'),
      findsOneWidget,
    );
    semantica.dispose();
  });
}

class _FotoQueFalla extends ImageProvider<_FotoQueFalla> {
  @override
  Future<_FotoQueFalla> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FotoQueFalla key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future.error(Exception('sin red')));
}

class _FotoQueTarda extends ImageProvider<_FotoQueTarda> {
  @override
  Future<_FotoQueTarda> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FotoQueTarda key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}

final _pngDeUnPixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);
