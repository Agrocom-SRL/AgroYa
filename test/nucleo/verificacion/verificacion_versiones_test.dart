// Documentos con versiones en la verificación del cliente (ADR 0043):
// `requisitos` del servidor, subida
// independiente de la selfie y del documento (el fallo de una no toca a la
// otra), anular y reemplazo pendiente con la vigente a la vista.

import 'dart:typed_data';

import 'package:agroya/nucleo/verificacion/data/mapeo_verificacion.dart';
import 'package:agroya/nucleo/verificacion/data/verificacion_demo.dart';
import 'package:agroya/nucleo/verificacion/domain/verificacion.dart';
import 'package:agroya/nucleo/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_cubit.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';

Map<String, dynamic> _version(
  int id, {
  String estado = 'pendiente_verificacion',
  bool vigente = false,
  bool reemplazo = false,
  bool anular = false,
  String tipoArchivo = 'imagen',
}) => {
  'id': id,
  'version': estado,
  'es_vigente': vigente,
  'es_reemplazo': reemplazo,
  'bytes': 2 * 1024 * 1024,
  'tipo_archivo': tipoArchivo,
  'acciones': {'puede_reemplazar': false, 'puede_anular': anular},
};

Map<String, dynamic> _cuerpo({
  List<Map<String, dynamic>> requisitos = const [],
}) => {
  'verificacion': {
    'estado': 'aprobado',
    'motivo_rechazo': null,
    'siguiente_paso': 'listo',
    'documentos_faltantes': <String>[],
    'verificada_por_oficina': false,
    'requisitos': requisitos,
    'documentos': <Map<String, dynamic>>[],
  },
};

/// Documento aprobado con un reemplazo en PDF esperando verificación.
VerificacionIdentidad _conReemplazo() => verificacionDesdeJson(
  _cuerpo(
    requisitos: [
      {
        'tipo': 'documento_identidad',
        'puede_subir': true,
        'vigente': _version(10, estado: 'aprobado', vigente: true),
        'reemplazo_pendiente': _version(
          11,
          reemplazo: true,
          anular: true,
          tipoArchivo: 'pdf',
        ),
        'reemplazo_rechazado': null,
        'version_actual': _version(10, estado: 'aprobado', vigente: true),
      },
      {
        'tipo': 'selfie',
        'puede_subir': true,
        'vigente': _version(20, estado: 'aprobado', vigente: true),
        'reemplazo_pendiente': null,
        'reemplazo_rechazado': null,
        'version_actual': _version(20, estado: 'aprobado', vigente: true),
      },
    ],
  ),
);

class _Repo extends VerificacionDemo {
  _Repo({super.inicial, this.fallaSelfie});

  final Object? fallaSelfie;
  final anuladas = <int>[];
  Object? fallaAnular;
  CapturaVerificacion? documentoRecibido;

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion c) {
    final f = fallaSelfie;
    if (f != null) throw f;
    return super.subirSelfie(c);
  }

  @override
  Future<VerificacionIdentidad> subirDocumento(CapturaVerificacion c) {
    documentoRecibido = c;
    return super.subirDocumento(c);
  }

  @override
  Future<VerificacionIdentidad> anular(int versionId) async {
    final f = fallaAnular;
    if (f != null) throw f;
    anuladas.add(versionId);
    return verificacionDesdeJson(
      _cuerpo(
        requisitos: [
          {
            'tipo': 'documento_identidad',
            'puede_subir': true,
            'vigente': _version(10, estado: 'aprobado', vigente: true),
            'reemplazo_pendiente': null,
            'reemplazo_rechazado': null,
            'version_actual': _version(10, estado: 'aprobado', vigente: true),
          },
        ],
      ),
    );
  }
}

VerificacionCubit _cubit(VerificacionRepositorio repo) => VerificacionCubit(
  repo,
  preparadorDePrueba(),
  reloj: () => DateTime.utc(2026, 12, 10, 12),
);

CapturaVerificacion _captura(TipoFotoVerificacion tipo) => CapturaVerificacion(
  tipo: tipo,
  bytes: Uint8List.fromList([1, 2, 3]),
  capturadaEn: DateTime.utc(2026, 12, 10, 12),
);

void main() {
  group('requisitos del servidor', () {
    test('lee la vigente, el reemplazo pendiente y sus acciones', () {
      final v = _conReemplazo();
      final doc = v.requisito(TipoFotoVerificacion.documentoIdentidad)!;
      expect(doc.puedeSubir, isTrue);
      expect(doc.vigente!.id, 10);
      expect(doc.vigente!.esVigente, isTrue);
      expect(doc.reemplazoPendiente!.id, 11);
      expect(doc.reemplazoPendiente!.tipoArchivo, TipoArchivo.pdf);
      expect(doc.reemplazoPendiente!.puedeAnular, isTrue);
      expect(
        v.requisito(TipoFotoVerificacion.selfie)!.reemplazoPendiente,
        isNull,
      );
    });

    test('sin `requisitos` la verificación queda como antes', () {
      final v = verificacionDesdeJson({
        'verificacion': {'estado': 'pendiente', 'siguiente_paso': 'inicio'},
      });
      expect(v.requisitos, isEmpty);
      expect(v.siguientePaso, SiguientePasoVerificacion.inicio);
    });
  });

  group('subida independiente', () {
    test(
      'si falla la selfie, el documento sube y el fallo de la selfie sigue',
      () async {
        final repo = _Repo(fallaSelfie: const SinConexion());
        final cubit = _cubit(repo);
        await cubit.cargar();
        await cubit.enviar(_captura(TipoFotoVerificacion.selfie));
        expect(cubit.state.fallo!.tipo, TipoFotoVerificacion.selfie);
        expect(cubit.state.fallo!.sinRed, isTrue);

        await cubit.enviar(_captura(TipoFotoVerificacion.documentoIdentidad));
        expect(
          cubit.state.verificacion!.ultima(
            TipoFotoVerificacion.documentoIdentidad,
          ),
          isNotNull,
        );
        expect(cubit.state.fallo!.tipo, TipoFotoVerificacion.selfie);
      },
    );
  });

  group('anular', () {
    test('anula y deja la verificación que devuelve el servidor', () async {
      final repo = _Repo(inicial: _conReemplazo());
      final cubit = _cubit(repo);
      await cubit.cargar();
      await cubit.anular(11, TipoFotoVerificacion.documentoIdentidad);
      expect(repo.anuladas, [11]);
      final doc = cubit.state.verificacion!.requisito(
        TipoFotoVerificacion.documentoIdentidad,
      )!;
      expect(doc.reemplazoPendiente, isNull);
      expect(doc.vigente!.id, 10);
    });

    test('si el servidor no deja, queda su mensaje', () async {
      final repo = _Repo(inicial: _conReemplazo())
        ..fallaAnular = const OperacionRechazada(
          'La foto ya no se puede anular.',
        );
      final cubit = _cubit(repo);
      await cubit.cargar();
      await cubit.anular(11, TipoFotoVerificacion.documentoIdentidad);
      expect(
        cubit.state.falloAnular!.mensaje,
        'La foto ya no se puede anular.',
      );
      expect(
        cubit.state.verificacion!
            .requisito(TipoFotoVerificacion.documentoIdentidad)!
            .reemplazoPendiente,
        isNotNull,
      );
    });
  });

  group('pantalla', () {
    Future<void> montar(WidgetTester tester, _Repo repo) async {
      tester.view.physicalSize = const Size(824, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<VerificacionRepositorio>.value(value: repo),
            RepositoryProvider<PreparadorFoto>.value(
              value: preparadorDePrueba(),
            ),
            RepositoryProvider<GestorPermisos>.value(
              value: GestorPermisosEnMemoria(
                estados: {PermisoApp.camara: EstadoPermiso.concedido},
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('es'),
            theme: AgrocomThemeCampo.construir(
              modo: ModoVisualCampo.claro,
              flavor: Flavor.cliente,
            ),
            home: const VerificacionPantalla(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'con un reemplazo pendiente se ven la vigente y la pendiente, y se anula',
      (tester) async {
        final repo = _Repo(inicial: _conReemplazo());
        await montar(tester, repo);
        // Las versiones viven en la pantalla de la foto.
        await tester.tap(
          find.byKey(const Key('documento-documento_identidad')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('vigente-documento_identidad')), findsOne);
        expect(
          find.byKey(const Key('pendiente-documento_identidad')),
          findsOne,
        );
        expect(find.text('Pendiente de verificación'), findsOne);
        expect(find.textContaining('sigue siendo válido'), findsOne);
        // El documento anterior solo se muestra: aunque diga `puede_subir`,
        // el servidor rechaza `tipo=documento_identidad` (ADR 0063).
        expect(
          find.byKey(const Key('verificacion-documento_identidad-accion')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('verificacion-documento_identidad-archivo')),
          findsNothing,
        );
        // Solo el reemplazo se anula; la vigente no.
        expect(find.byKey(const Key('anular-11')), findsOne);
        expect(find.byKey(const Key('anular-10')), findsNothing);

        await tester.ensureVisible(find.byKey(const Key('anular-11')));
        await tester.tap(find.byKey(const Key('anular-11')));
        await tester.pumpAndSettle();
        expect(repo.anuladas, [11]);
        expect(
          find.byKey(const Key('pendiente-documento_identidad')),
          findsNothing,
        );
      },
    );
  });
}
