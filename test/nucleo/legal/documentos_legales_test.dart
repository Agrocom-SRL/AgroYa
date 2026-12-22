// Documentos legales leídos de la API (ADR 0099 punto 7 de agroya-web):
// parseo del esquema `DocumentoLegal`, cache sin conexión y la pantalla común.
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/documento_legal_pantalla.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

const _cuerpo = {
  'clave': 'terminos',
  'version': '2026-11',
  'vigente_desde': '2026-12-21',
  'contenido': {
    'titulo': 'Términos y condiciones del servicio',
    'introduccion': ['Primer párrafo.', '', 'Segundo párrafo.'],
    'secciones': [
      {
        'titulo': 'Uso de la app',
        'parrafos': ['Usas la app para pedir servicios.'],
        'items': ['Punto uno', 'Punto dos'],
      },
      {'titulo': '  '},
      'no es una sección',
    ],
  },
};

class _RepoFijo implements DocumentosLegalesRepositorio {
  _RepoFijo(this.resultado);

  Future<TextoLegal> Function() resultado;

  @override
  Future<TextoLegal> documento(String clave) => resultado();
}

void main() {
  group('MapeoLegal.texto', () {
    test('lee título, versión, introducción y secciones', () {
      final t = MapeoLegal.texto(_cuerpo)!;
      expect(t.clave, 'terminos');
      expect(t.version, '2026-11');
      expect(t.vigenteDesde, '2026-12-21');
      expect(t.titulo, 'Términos y condiciones del servicio');
      expect(t.introduccion, ['Primer párrafo.', 'Segundo párrafo.']);
      expect(t.secciones, hasLength(1));
      expect(t.secciones.single.titulo, 'Uso de la app');
      expect(t.secciones.single.items, ['Punto uno', 'Punto dos']);
      expect(t.desdeCache, isFalse);
    });

    test('acepta la introducción como un solo texto', () {
      final t = MapeoLegal.texto({
        ..._cuerpo,
        'contenido': {'titulo': 'T', 'introduccion': 'Solo uno'},
      })!;
      expect(t.introduccion, ['Solo uno']);
      expect(t.secciones, isEmpty);
    });

    test('sin clave, versión, contenido o título es nulo', () {
      expect(MapeoLegal.texto(null), isNull);
      expect(MapeoLegal.texto({..._cuerpo, 'version': ''}), isNull);
      expect(MapeoLegal.texto({..._cuerpo, 'contenido': 'x'}), isNull);
      expect(
        MapeoLegal.texto({
          ..._cuerpo,
          'contenido': {'secciones': <Object>[]},
        }),
        isNull,
      );
    });

    test('el listado omite lo que no se puede leer', () {
      final mapa = MapeoLegal.documentos({
        'terminos': _cuerpo,
        'soporte': {'clave': 'soporte'},
      });
      expect(mapa.keys, ['terminos']);
    });
  });

  group('LegalRed.documento', () {
    test('pide el documento sin sesión y lo guarda', () async {
      final red = EntornoRed(token: null);
      final cache = CacheDocumentosLegalesMemoria();
      red.servidor.responder(
        'GET',
        '/api/legal/documentos/terminos',
        cuerpo: _cuerpo,
      );
      final t = await LegalRed(red.api, cache: cache).documento('terminos');
      expect(t.version, '2026-11');
      final peticion = red.servidor
          .de('GET', '/api/legal/documentos/terminos')
          .single;
      expect(peticion.token, isNull);
      expect(await cache.leer('terminos'), isNotNull);
    });

    test('sin red muestra lo último guardado', () async {
      final red = EntornoRed(token: null)..servidor.sinRed = true;
      final cache = CacheDocumentosLegalesMemoria();
      await cache.guardar('terminos', _cuerpo);
      final t = await LegalRed(red.api, cache: cache).documento('terminos');
      expect(t.desdeCache, isTrue);
      expect(t.titulo, 'Términos y condiciones del servicio');
    });

    test('sin red y sin nada guardado avisa que falta conexión', () async {
      final red = EntornoRed(token: null)..servidor.sinRed = true;
      await expectLater(
        LegalRed(
          red.api,
          cache: CacheDocumentosLegalesMemoria(),
        ).documento('terminos'),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.sinConexion,
          ),
        ),
      );
    });

    test('un 404 sin nada guardado es desconocido', () async {
      final red = EntornoRed(token: null);
      red.servidor.responder(
        'GET',
        '/api/legal/documentos/soporte',
        codigo: 404,
      );
      await expectLater(
        LegalRed(
          red.api,
          cache: CacheDocumentosLegalesMemoria(),
        ).documento('soporte'),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.desconocido,
          ),
        ),
      );
    });
  });

  group('DocumentoLegalPantalla', () {
    Future<void> montar(WidgetTester tester, _RepoFijo repo) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: DocumentoLegalPantalla(
            clave: 'terminos',
            titulo: 'Términos',
            repositorio: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('muestra título, versión, introducción y secciones', (
      tester,
    ) async {
      await montar(tester, _RepoFijo(() async => MapeoLegal.texto(_cuerpo)!));
      expect(find.text('Términos y condiciones del servicio'), findsWidgets);
      expect(find.textContaining('2026-11'), findsOneWidget);
      expect(find.text('Primer párrafo.'), findsOneWidget);
      expect(find.text('Uso de la app'), findsOneWidget);
      expect(find.text('Punto dos'), findsOneWidget);
      expect(find.byKey(const Key('documento-legal-cache')), findsNothing);
    });

    testWidgets('lo guardado se muestra con el aviso de sin conexión', (
      tester,
    ) async {
      await montar(
        tester,
        _RepoFijo(() async => MapeoLegal.texto(_cuerpo)!.comoCache()),
      );
      expect(find.byKey(const Key('documento-legal-cache')), findsOneWidget);
    });

    testWidgets('sin conexión dice qué hacer y reintenta', (tester) async {
      final repo = _RepoFijo(
        () async => throw const LegalExcepcion(MotivoFalloLegal.sinConexion),
      );
      await montar(tester, repo);
      expect(find.textContaining('Conéctate a internet'), findsOneWidget);
      repo.resultado = () async => MapeoLegal.texto(_cuerpo)!;
      await tester.tap(find.byKey(const Key('documento-legal-reintentar')));
      await tester.pumpAndSettle();
      expect(find.text('Uso de la app'), findsOneWidget);
    });
  });
}
