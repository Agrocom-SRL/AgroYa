// La alarma y el banner del cliente cuando la oferta no se pudo leer: usan los
// `datos` estructurados del aviso, con respaldo al texto del servidor.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_host.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

const _texto =
    'Mamani Agroservicios ofrece Bs 117 por hectárea en tu solicitud de Maíz.';

Map<String, dynamic> _json(Object? datos) => {
  'id': 1,
  'tipo': 'solicitud_adjudicada',
  'titulo': _texto,
  'recurso_tipo': 'solicitud',
  'recurso_id': 40,
  'leida': false,
  'creada_en': '2026-12-08T10:00:00+00:00',
  'datos': datos,
};

AlertaCliente _alerta(Object? datos, {bool completa = true}) =>
    AlertaCliente(Aviso.deJson(_json(datos))!, pantallaCompleta: completa);

Future<void> _montar(WidgetTester tester, Widget hijo) async {
  tester.view.physicalSize = const Size(720, 1600);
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
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: Scaffold(body: hijo),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('DatosAviso.deJson', () {
    test('completo', () {
      final a = Aviso.deJson(
        _json({
          'precio_por_hectarea': '117.0000',
          'hectareas': '25.5000',
          'proveedor': 'Mamani',
          'cultivo': 'Maíz',
        }),
      )!;
      expect(a.datos!.precioPorHectarea.toString(), '117');
      expect(a.datos!.hectareas.toString(), '25.5');
      expect(a.datos!.proveedor, 'Mamani');
      expect(a.datos!.cultivo, 'Maíz');
      expect(a.comoLeida().datos, isNotNull);
    });

    test('parcial', () {
      final d = Aviso.deJson(_json({'cultivo': 'Soya'}))!.datos!;
      expect(d.cultivo, 'Soya');
      expect(d.precioPorHectarea, isNull);
      expect(d.proveedor, isNull);
    });

    test('nulo, vacío o de tipo inesperado', () {
      expect(Aviso.deJson(_json(null))!.datos, isNull);
      expect(Aviso.deJson(_json(<String, dynamic>{}))!.datos, isNull);
      expect(Aviso.deJson(_json('texto'))!.datos, isNull);
    });

    test('valores mal formados quedan nulos sin romper', () {
      final d = Aviso.deJson(
        _json({
          'precio_por_hectarea': 'abc',
          'hectareas': 12,
          'proveedor': '  ',
          'cultivo': 'Maíz',
        }),
      )!.datos!;
      expect(d.precioPorHectarea, isNull);
      expect(d.hectareas, isNull);
      expect(d.proveedor, isNull);
      expect(d.cultivo, 'Maíz');
    });
  });

  testWidgets('alarma sin oferta usa la cifra de datos, sin «#»', (
    tester,
  ) async {
    await _montar(
      tester,
      AlarmaOfertaPantalla(
        alerta: _alerta({'precio_por_hectarea': '117.0000', 'cultivo': 'Maíz'}),
        alResponder: (_) {},
      ),
    );
    expect(find.byKey(const ValueKey('alarma-precio')), findsOneWidget);
    expect(find.textContaining('117'), findsWidgets);
    expect(find.text('Maíz'), findsOneWidget);
    expect(find.textContaining('#'), findsNothing);
  });

  testWidgets('alarma con datos nulos cae al texto del servidor', (
    tester,
  ) async {
    await _montar(
      tester,
      AlarmaOfertaPantalla(alerta: _alerta(null), alResponder: (_) {}),
    );
    expect(find.byKey(const ValueKey('alarma-precio')), findsNothing);
    expect(find.text(_texto), findsOneWidget);
  });

  testWidgets('banner sin oferta arma el detalle con los datos', (
    tester,
  ) async {
    await _montar(
      tester,
      BannerOfertaCliente(
        alerta: _alerta({
          'precio_por_hectarea': '117.0000',
          'proveedor': 'Mamani Agroservicios',
        }, completa: false),
        alVer: () {},
        alCerrar: () {},
      ),
    );
    expect(find.text('Mamani Agroservicios ofrece Bs 117/ha'), findsOneWidget);
    expect(find.textContaining('117'), findsWidgets);
  });
}
