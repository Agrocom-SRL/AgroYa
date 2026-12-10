// Re-aceptación de los documentos legales (ADR 0042): el mapeo de
// `legal_pendiente`, `LegalRed` contra los ejemplos de `agroya-web`
// (`cuenta-aceptaciones*.json`), el cubit (pendiente, acepta, al día; 422,
// refresca), la compuerta y los goldens de la pantalla en claro y oscuro.
//
// Regenerar: bin/tests-goldens --actualizar test/nucleo/legal/reaceptacion_legal_test.dart
// Los goldens solo se comparan en macOS.

import 'dart:convert';
import 'dart:io';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/compuerta_legal.dart';
import 'package:agroya/nucleo/legal/presentation/reaceptacion_legal_cubit.dart';
import 'package:agroya/nucleo/legal/presentation/reaceptacion_legal_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Object? _respuesta(String nombre) =>
    (_ejemplo(nombre)['respuesta'] as Map)['cuerpo'];

/// `legal_pendiente` tal como lo documenta el contrato (esquema
/// `LegalPendiente`): versiones y direcciones del propio YAML.
const _sesionPendiente = {
  'legal_pendiente': {
    'terminos': {
      'version': '2026-6',
      'url': 'https://drones.agrocom.com.bo/terminos',
    },
    'privacidad': {
      'version': '2026-7',
      'url': 'https://drones.agrocom.com.bo/privacidad',
    },
  },
};

const _soloTerminos = LegalPendiente(
  terminos: DocumentoLegal(version: '2026-6', url: 'https://x.test/terminos'),
);
const _ambos = LegalPendiente(
  terminos: DocumentoLegal(version: '2026-6', url: 'https://x.test/terminos'),
  privacidad: DocumentoLegal(
    version: '2026-7',
    url: 'https://x.test/privacidad',
  ),
);

class _Repo implements ReaceptacionLegalRepositorio {
  _Repo(this.lecturas);

  /// Una respuesta por llamada a [pendiente]; la última se repite.
  final List<Object?> lecturas;
  Object? resultadoAceptar;
  int aceptadas = 0;
  int _i = 0;

  @override
  Future<LegalPendiente?> pendiente() async {
    final v = lecturas[_i < lecturas.length - 1 ? _i++ : _i];
    if (v is Exception) throw v;
    return v as LegalPendiente?;
  }

  @override
  Future<void> aceptar(LegalPendiente pendiente) async {
    aceptadas++;
    final r = resultadoAceptar;
    if (r is Exception) throw r;
  }
}

void main() {
  group('MapeoLegal.pendiente', () {
    test('lee los dos documentos pendientes', () {
      expect(MapeoLegal.pendiente(_sesionPendiente), isNotNull);
      final p = MapeoLegal.pendiente(_sesionPendiente)!;
      expect(p.terminos!.version, '2026-6');
      expect(p.privacidad!.url, 'https://drones.agrocom.com.bo/privacidad');
    });

    test('con un solo documento pendiente trae solo ese', () {
      final p = MapeoLegal.pendiente({
        'legal_pendiente': {
          'privacidad': {'version': '2026-7', 'url': 'https://x.test/p'},
        },
      })!;
      expect(p.terminos, isNull);
      expect(p.privacidad!.version, '2026-7');
    });

    test('null, ausente o vacío significa al día', () {
      expect(MapeoLegal.pendiente({'legal_pendiente': null}), isNull);
      expect(MapeoLegal.pendiente({'usuario': {}}), isNull);
      expect(
        MapeoLegal.pendiente({'legal_pendiente': <String, Object>{}}),
        isNull,
      );
      expect(MapeoLegal.pendiente('basura'), isNull);
    });
  });

  group('LegalRed', () {
    test('lee legal_pendiente de la sesión', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        cuerpo: _sesionPendiente,
      );
      final p = await LegalRed(red.api).pendiente();
      expect(p, isNotNull);
    });

    test('al día devuelve null', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        cuerpo: const {'legal_pendiente': null},
      );
      expect(await LegalRed(red.api).pendiente(), isNull);
    });

    test('acepta con el cuerpo y la respuesta del ejemplo', () async {
      final ejemplo = _ejemplo('cuenta-aceptaciones');
      final cuerpo = (ejemplo['peticion'] as Map)['cuerpo'] as Map;
      final red = EntornoRed();
      red.servidor.responder(
        'POST',
        '/api/cuenta/aceptaciones',
        cuerpo: _respuesta('cuenta-aceptaciones'),
      );
      await LegalRed(red.api).aceptar(_ambos);
      final p = red.servidor.de('POST', '/api/cuenta/aceptaciones').single;
      expect(p.cuerpo, {
        'terminos_version': cuerpo['terminos_version'],
        'privacidad_version': cuerpo['privacidad_version'],
      });
    });

    test(
      'con un documento pendiente completa el otro con el vigente',
      () async {
        final red = EntornoRed();
        red.servidor
          ..responder(
            'GET',
            '/api/legal/vigentes',
            cuerpo: _respuesta('legal-vigentes'),
          )
          ..responder(
            'POST',
            '/api/cuenta/aceptaciones',
            cuerpo: const {'legal_pendiente': null},
          );
        await LegalRed(red.api).aceptar(_soloTerminos);
        final p = red.servidor.de('POST', '/api/cuenta/aceptaciones').single;
        expect(p.cuerpo, {
          'terminos_version': '2026-6',
          'privacidad_version': '2026-2',
        });
      },
    );

    test('422 trae las versiones vigentes', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'POST',
        '/api/cuenta/aceptaciones',
        codigo: 422,
        cuerpo: _respuesta('cuenta-aceptaciones-version-desactualizada'),
      );
      await expectLater(
        LegalRed(red.api).aceptar(_ambos),
        throwsA(
          isA<VersionLegalDesactualizada>().having(
            (e) => e.vigentes.terminos.version,
            'terminos',
            '2026-6',
          ),
        ),
      );
    });

    test('403 cuenta_en_eliminacion y sin red', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'POST',
        '/api/cuenta/aceptaciones',
        codigo: 403,
        cuerpo: const {'codigo': 'cuenta_en_eliminacion'},
      );
      await expectLater(
        LegalRed(red.api).aceptar(_ambos),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.cuentaEnEliminacion,
          ),
        ),
      );
      red.servidor.sinRed = true;
      await expectLater(
        LegalRed(red.api).aceptar(_ambos),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.sinConexion,
          ),
        ),
      );
    });
  });

  group('ReaceptacionLegalCubit', () {
    blocTest<ReaceptacionLegalCubit, EstadoReaceptacion>(
      'pendiente, acepta y queda al día',
      build: () => ReaceptacionLegalCubit(_Repo([_ambos])),
      act: (c) async {
        await c.verificar();
        await c.aceptar();
      },
      expect: () => [
        const EstadoReaceptacion(),
        const EstadoReaceptacion(
          fase: FaseReaceptacion.pendiente,
          pendiente: _ambos,
        ),
        const EstadoReaceptacion(
          fase: FaseReaceptacion.aceptando,
          pendiente: _ambos,
        ),
        const EstadoReaceptacion(fase: FaseReaceptacion.alDia),
      ],
    );

    blocTest<ReaceptacionLegalCubit, EstadoReaceptacion>(
      'sin nada pendiente deja pasar',
      build: () => ReaceptacionLegalCubit(_Repo([null])),
      act: (c) => c.verificar(),
      expect: () => [
        const EstadoReaceptacion(),
        const EstadoReaceptacion(fase: FaseReaceptacion.alDia),
      ],
    );

    blocTest<ReaceptacionLegalCubit, EstadoReaceptacion>(
      '422 refresca lo pendiente y avisa que cambió',
      build: () {
        final repo = _Repo([_soloTerminos, _ambos])
          ..resultadoAceptar = VersionLegalDesactualizada(
            LegalDemo.vigentesDemo,
          );
        return ReaceptacionLegalCubit(repo);
      },
      act: (c) async {
        await c.verificar();
        await c.aceptar();
      },
      skip: 3,
      expect: () => [
        const EstadoReaceptacion(
          fase: FaseReaceptacion.pendiente,
          pendiente: _ambos,
          cambiaron: true,
        ),
      ],
    );

    blocTest<ReaceptacionLegalCubit, EstadoReaceptacion>(
      'sin red al aceptar sigue pendiente con la falla',
      build: () {
        final repo = _Repo([_ambos])
          ..resultadoAceptar = const LegalExcepcion(
            MotivoFalloLegal.sinConexion,
          );
        return ReaceptacionLegalCubit(repo);
      },
      act: (c) async {
        await c.verificar();
        await c.aceptar();
      },
      skip: 3,
      expect: () => [
        const EstadoReaceptacion(
          fase: FaseReaceptacion.pendiente,
          pendiente: _ambos,
          falla: MotivoFalloLegal.sinConexion,
        ),
      ],
    );

    blocTest<ReaceptacionLegalCubit, EstadoReaceptacion>(
      'si no se puede verificar deja pasar',
      build: () => ReaceptacionLegalCubit(
        _Repo([const LegalExcepcion(MotivoFalloLegal.sinConexion)]),
      ),
      act: (c) => c.verificar(),
      skip: 1,
      expect: () => [const EstadoReaceptacion(fase: FaseReaceptacion.alDia)],
    );
  });

  group('CompuertaLegal', () {
    testWidgets('bloquea hasta aceptar y entonces muestra la app', (
      tester,
    ) async {
      final repo = _Repo([_ambos]);
      var salio = false;
      await _montar(
        tester,
        CompuertaLegal(
          repositorio: repo,
          alCerrarSesion: () => salio = true,
          child: const Text('DENTRO'),
        ),
        Size(412, 915),
      );
      expect(find.text('DENTRO'), findsNothing);
      expect(find.text('Actualizamos los términos'), findsWidgets);
      expect(find.byKey(const Key('reaceptacion-terminos')), findsOneWidget);
      expect(find.byKey(const Key('reaceptacion-privacidad')), findsOneWidget);

      await tester.tap(find.byKey(const Key('reaceptacion-aceptar')));
      await tester.pump();
      await tester.pump();
      expect(repo.aceptadas, 1);
      expect(find.text('DENTRO'), findsOneWidget);

      expect(salio, isFalse);
    });

    testWidgets('al día muestra la app y cerrar sesión sale', (tester) async {
      var salio = false;
      await _montar(
        tester,
        CompuertaLegal(
          repositorio: _Repo([null]),
          alCerrarSesion: () => salio = true,
          child: const Text('DENTRO'),
        ),
        Size(412, 915),
      );
      expect(find.text('DENTRO'), findsOneWidget);
      expect(salio, isFalse);
    });

    testWidgets('cerrar sesión desde la pantalla bloqueante', (tester) async {
      var salio = false;
      await _montar(
        tester,
        CompuertaLegal(
          repositorio: _Repo([_ambos]),
          alCerrarSesion: () => salio = true,
          child: const Text('DENTRO'),
        ),
        Size(412, 915),
      );
      await tester.tap(find.byKey(const Key('reaceptacion-cerrar-sesion')));
      expect(salio, isTrue);
    });
  });

  group('ReaceptacionLegalPantalla goldens', () {
    for (final (modo, nombre) in [
      (ModoVisualCampo.claro, 'claro'),
      (ModoVisualCampo.oscuro, 'oscuro'),
    ]) {
      testWidgets('golden $nombre 412x915', (tester) async {
        await _montar(
          tester,
          ReaceptacionLegalPantalla(
            estado: const EstadoReaceptacion(
              fase: FaseReaceptacion.pendiente,
              pendiente: _ambos,
              cambiaron: true,
              falla: MotivoFalloLegal.sinConexion,
            ),
            alAceptar: () {},
            alCerrarSesion: () {},
          ),
          const Size(412, 915),
          modo: modo,
        );
        expect(tester.takeException(), isNull);
        if (!Platform.isMacOS) return;
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/reaceptacion_legal_${nombre}_412x915.png'),
        );
      });
    }
  });
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla,
  Size tamano, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: pantalla,
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}
