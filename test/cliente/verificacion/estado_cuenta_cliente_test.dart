// Mapeo de los requisitos del cliente (ADR 0098 de la API), el envío de
// `tipo` por cada lado de la cédula y la tarjeta «Estado de la cuenta», con
// sus goldens en claro y oscuro a 360x640 y 412x915.

import 'package:agroya/cliente/verificacion/data/mapeo_verificacion.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:agroya/cliente/verificacion/presentation/tarjeta_estado_cuenta.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_operador/ayudas.dart'
    show cargarFuentes, conGoldens;

Map<String, Object?> _requisitoSinSubir(String tipo) => {
  'tipo': tipo,
  'pagina': null,
  'obligatorio': true,
  'estado': 'sin_subir',
  'vigente': null,
  'reemplazo_pendiente': null,
  'reemplazo_rechazado': null,
  'version_actual': null,
  'puede_subir': true,
};

void main() {
  setUpAll(cargarFuentes);

  group('mapeo de requisitos', () {
    test('cliente nuevo: selfie y cédula por los dos lados sin subir', () {
      final v = verificacionDesdeJson({
        'verificacion': {
          'estado': 'pendiente',
          'siguiente_paso': 'subir_documentos',
          'documentos_faltantes': [
            'selfie',
            'cedula_anverso',
            'cedula_reverso',
          ],
          'requisitos': [
            _requisitoSinSubir('selfie'),
            _requisitoSinSubir('cedula_anverso'),
            _requisitoSinSubir('cedula_reverso'),
          ],
          'documentos': <Object?>[],
        },
      });
      expect(v.documentosFaltantes, TipoFotoVerificacion.pedidas);
      expect(v.tiposAMostrar, TipoFotoVerificacion.pedidas);
      for (final t in TipoFotoVerificacion.pedidas) {
        expect(v.requisito(t)!.puedeSubir, isTrue);
        expect(v.requisito(t)!.versionActual, isNull);
      }
    });

    test('cliente aprobado con su documento anterior: sin cédulas', () {
      final v = verificacionDesdeJson({
        'verificacion': {
          'estado': 'aprobado',
          'siguiente_paso': 'listo',
          'documentos_faltantes': <String>[],
          'requisitos': [
            {..._requisitoSinSubir('selfie'), 'estado': 'aprobado'},
            {
              ..._requisitoSinSubir('documento_identidad'),
              'obligatorio': false,
              'estado': 'aprobado',
              'puede_subir': false,
            },
          ],
        },
      });
      expect(v.tiposAMostrar, [
        TipoFotoVerificacion.selfie,
        TipoFotoVerificacion.documentoIdentidad,
      ]);
      expect(v.requisito(TipoFotoVerificacion.cedulaAnverso), isNull);
      expect(TarjetaEstadoCuenta.seMuestra(v), isFalse);
    });

    test('sin requisitos se piden las tres fotos', () {
      final v = verificacionDesdeJson({
        'verificacion': {'estado': 'pendiente'},
      });
      expect(v.tiposAMostrar, TipoFotoVerificacion.pedidas);
    });
  });

  Future<void> montar(
    WidgetTester tester,
    VerificacionIdentidad v, {
    required Size tamano,
    required ModoVisualCampo modo,
    VoidCallback? alAbrir,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.cliente),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                child: TarjetaEstadoCuenta(
                  verificacion: v,
                  alAbrir: alAbrir ?? () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const porSubir = VerificacionIdentidad(
    estado: EstadoVerificacion.pendiente,
    siguientePaso: SiguientePasoVerificacion.subirDocumentos,
    documentosFaltantes: TipoFotoVerificacion.pedidas,
  );
  const rechazada = VerificacionIdentidad(
    estado: EstadoVerificacion.rechazado,
    siguientePaso: SiguientePasoVerificacion.corregir,
    motivoRechazo: 'La selfie no coincide con tu cédula',
    documentosFaltantes: [TipoFotoVerificacion.selfie],
  );
  const enRevision = VerificacionIdentidad(
    estado: EstadoVerificacion.pendiente,
    siguientePaso: SiguientePasoVerificacion.enRevision,
  );
  const listo = VerificacionIdentidad(
    estado: EstadoVerificacion.aprobado,
    siguientePaso: SiguientePasoVerificacion.listo,
  );

  group('tarjeta Estado de la cuenta', () {
    testWidgets('lista lo que falta y abre la verificación', (tester) async {
      var abierta = 0;
      await montar(
        tester,
        porSubir,
        tamano: const Size(360, 640),
        modo: ModoVisualCampo.claro,
        alAbrir: () => abierta++,
      );
      expect(find.text('Estado de la cuenta'), findsOneWidget);
      expect(find.text('Selfie'), findsOneWidget);
      expect(find.text('Cédula, anverso'), findsOneWidget);
      expect(find.text('Cédula, reverso'), findsOneWidget);
      await tester.tap(find.byKey(const Key('estado-cuenta-abrir')));
      expect(abierta, 1);
    });

    testWidgets('rechazada: muestra el motivo', (tester) async {
      await montar(
        tester,
        rechazada,
        tamano: const Size(360, 640),
        modo: ModoVisualCampo.claro,
      );
      expect(find.byKey(const Key('estado-cuenta-motivo')), findsOneWidget);
    });

    testWidgets('en revisión: sin lista de faltantes', (tester) async {
      await montar(
        tester,
        enRevision,
        tamano: const Size(360, 640),
        modo: ModoVisualCampo.claro,
      );
      expect(find.text('Te falta enviar'), findsNothing);
      expect(find.byKey(const Key('estado-cuenta-cliente')), findsOneWidget);
    });

    testWidgets('con todo listo no ocupa lugar', (tester) async {
      await montar(
        tester,
        listo,
        tamano: const Size(360, 640),
        modo: ModoVisualCampo.claro,
      );
      expect(find.byKey(const Key('estado-cuenta-cliente')), findsNothing);
    });

    final estados = {
      'por_subir': porSubir,
      'rechazada': rechazada,
      'en_revision': enRevision,
    };
    for (final MapEntry(key: nombre, value: v) in estados.entries) {
      for (final modo in ModoVisualCampo.values) {
        for (final t in const [Size(360, 640), Size(412, 915)]) {
          final id =
              'estado_cuenta_${nombre}_${modo.name}_${t.width.toInt()}x${t.height.toInt()}';
          testWidgets(id, (tester) async {
            await montar(tester, v, tamano: t, modo: modo);
            expect(tester.takeException(), isNull);
            if (conGoldens) {
              await expectLater(
                find.byType(RepaintBoundary).first,
                matchesGoldenFile('goldens/$id.png'),
              );
            }
          });
        }
      }
    }
  });
}
