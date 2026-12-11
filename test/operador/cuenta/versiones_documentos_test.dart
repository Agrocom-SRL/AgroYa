// Documentos con versiones (ADR 0043): subida independiente por archivo con
// fallo de uno, validación de tamaño y formato, anular, y el reemplazo
// pendiente con la versión vigente visible.

import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/versiones_documentos_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/versiones_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/versiones_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _conGoldens = Platform.isMacOS;

ArchivoPorSubir _a(String nombre, [int bytes = 10]) =>
    ArchivoPorSubir(nombre: nombre, bytes: Uint8List(bytes));

VersionDocumento _v(
  int id, {
  EstadoVersion estado = EstadoVersion.aprobado,
  bool vigente = true,
  bool anular = false,
  bool reemplazo = false,
}) => VersionDocumento(
  id: id,
  estado: estado,
  esVigente: vigente,
  esReemplazo: reemplazo,
  bytes: 2 * 1024 * 1024,
  tipoArchivo: TipoArchivo.imagen,
  puedeReemplazar: true,
  puedeAnular: anular,
);

RequisitoDocumento _req(
  TipoDocumentoProveedor tipo, {
  VersionDocumento? vigente,
  VersionDocumento? pendiente,
  VersionDocumento? actual,
}) => RequisitoDocumento(
  tipo: tipo,
  pagina: 1,
  obligatorio: true,
  puedeSubir: true,
  vigente: vigente,
  reemplazoPendiente: pendiente,
  versionActual: actual ?? vigente,
);

class _Selector implements SelectorArchivos {
  _Selector(this.archivos);
  final List<ArchivoPorSubir> archivos;
  @override
  Future<List<ArchivoPorSubir>> elegirVarios({bool varios = true}) async =>
      archivos;
}

Future<VersionesCubit> _cubit(VersionesDocumentosDemo repo) async {
  final l10n = await AppLocalizations.delegate.load(const Locale('es'));
  final c = VersionesCubit(repo, CuentaProveedorDemo(), l10n);
  await c.cargar();
  return c;
}

Future<void> _montar(
  WidgetTester tester,
  VersionesDocumentosDemo repo, {
  List<ArchivoPorSubir> elegidos = const [],
}) async {
  tester.view.physicalSize = const Size(412, 915) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VersionesDocumentosRepositorio>.value(value: repo),
        RepositoryProvider<CuentaProveedorRepositorio>.value(
          value: CuentaProveedorDemo(),
        ),
        RepositoryProvider<SelectorArchivos>.value(value: _Selector(elegidos)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.operador,
        ),
        home: const VersionesPantalla(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('VersionesCubit', () {
    test('cada archivo sube por separado: el fallo de uno no frena a los '
        'demas y queda para reintentar', () async {
      final repo = VersionesDocumentosDemo(
        requisitos: [_req(TipoDocumentoProveedor.selfie)],
      )..fallan.add('b.jpg');
      final c = await _cubit(repo);
      await c.subirArchivos(TipoDocumentoProveedor.selfie, [
        _a('a.jpg'),
        _a('b.jpg'),
        _a('c.pdf'),
      ]);
      expect(
        repo.subidos.map((s) => s.$2),
        unorderedEquals(['a.jpg', 'c.pdf']),
      );
      expect(c.state.cola, hasLength(1));
      final fallida = c.state.cola.single;
      expect(fallida.nombre, 'b.jpg');
      expect(fallida.etapa, EtapaSubida.error);
      expect(fallida.puedeReintentar, isTrue);

      await c.reintentar(fallida.clave);
      expect(repo.subidos.map((s) => s.$2), contains('b.jpg'));
      expect(c.state.cola, isEmpty);
      await c.close();
    });

    test('un archivo muy pesado o de otro formato no llega al servidor y '
        'dice por que', () async {
      final repo = VersionesDocumentosDemo(
        requisitos: [_req(TipoDocumentoProveedor.selfie)],
      );
      final c = await _cubit(repo);
      await c.subirArchivos(TipoDocumentoProveedor.selfie, [
        _a('grande.jpg', 50 * 1024 * 1024 + 1),
        _a('virus.exe'),
        _a('ok.png'),
      ]);
      expect(repo.subidos.map((s) => s.$2), ['ok.png']);
      final cola = {for (final s in c.state.cola) s.nombre: s};
      expect(cola['grande.jpg']!.etapa, EtapaSubida.rechazadoLocal);
      expect(cola['grande.jpg']!.mensaje, contains('50 MB'));
      expect(cola['virus.exe']!.mensaje, contains('formato'));
      expect(cola['grande.jpg']!.puedeReintentar, isFalse);
      await c.close();
    });

    test('con vigente, subir deja un reemplazo pendiente y la vigente sigue; '
        'anularlo la deja sola', () async {
      final repo = VersionesDocumentosDemo(
        requisitos: [_req(TipoDocumentoProveedor.selfie, vigente: _v(1))],
      );
      final c = await _cubit(repo);
      await c.subirArchivos(TipoDocumentoProveedor.selfie, [_a('nueva.jpg')]);
      var r = c.state.requisitos.single;
      expect(r.vigente!.id, 1);
      expect(r.reemplazoPendiente, isNotNull);
      await c.anular(r.reemplazoPendiente!.id);
      r = c.state.requisitos.single;
      expect(r.reemplazoPendiente, isNull);
      expect(r.vigente!.id, 1);
      expect(repo.anulados, hasLength(1));
      await c.close();
    });
  });

  group('VersionesPantalla', () {
    testWidgets('muestra la vigente y el reemplazo pendiente a la vez, con '
        'el aviso de que la vigente sigue valiendo', (tester) async {
      final repo = VersionesDocumentosDemo(
        requisitos: [
          _req(
            TipoDocumentoProveedor.cedulaAnverso,
            vigente: _v(1),
            pendiente: _v(
              2,
              estado: EstadoVersion.pendienteVerificacion,
              vigente: false,
              anular: true,
              reemplazo: true,
            ),
          ),
        ],
      );
      await _montar(tester, repo);
      expect(find.text('Vigente'), findsOneWidget);
      expect(find.text('Pendiente de verificación'), findsOneWidget);
      expect(find.textContaining('sigue siendo válido'), findsOneWidget);
      // Solo el reemplazo se puede anular (lo dice el servidor).
      expect(find.byKey(const Key('anular-2')), findsOneWidget);
      expect(find.byKey(const Key('anular-1')), findsNothing);
      expect(find.text('Subir un reemplazo'), findsOneWidget);
    });

    testWidgets('golden: vigente con reemplazo pendiente', (tester) async {
      final repo = VersionesDocumentosDemo(
        requisitos: [
          _req(
            TipoDocumentoProveedor.cedulaAnverso,
            vigente: _v(1),
            pendiente: _v(
              2,
              estado: EstadoVersion.pendienteVerificacion,
              vigente: false,
              anular: true,
              reemplazo: true,
            ),
          ),
          _req(TipoDocumentoProveedor.selfie),
        ],
      );
      await _montar(tester, repo);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/versiones_reemplazo_pendiente.png'),
      );
    }, skip: !_conGoldens);

    testWidgets('elegir varios archivos: uno falla y se reintenta con '
        '«Vuelve a intentarlo» sin tocar el resto', (tester) async {
      final repo = VersionesDocumentosDemo(
        requisitos: [_req(TipoDocumentoProveedor.selfie)],
      )..fallan.add('b.jpg');
      await _montar(tester, repo, elegidos: [_a('a.jpg'), _a('b.jpg')]);
      expect(find.text('Sin subir'), findsOneWidget);
      await tester.tap(find.byKey(const Key('subir-selfie')));
      await tester.pumpAndSettle();
      expect(repo.subidos.map((s) => s.$2), ['a.jpg']);
      expect(find.text('b.jpg'), findsOneWidget);
      expect(find.text('Vuelve a intentarlo'), findsOneWidget);
      await tester.tap(find.text('Vuelve a intentarlo'));
      await tester.pumpAndSettle();
      expect(repo.subidos.map((s) => s.$2), containsAll(['a.jpg', 'b.jpg']));
      expect(find.text('Vuelve a intentarlo'), findsNothing);
    });
  });
}
