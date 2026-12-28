// Foto de perfil: elegir, cambiar y quitar, con sus estados de carga, éxito,
// error y sin red; el avatar con iniciales de respaldo y los goldens.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/foto_perfil_repositorio.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/foto_perfil_cubit.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/foto_perfil_widgets.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/avatar_foto.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/permisos_servicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';
import 'ayudas.dart';

/// Falla las veces que se pida y luego se comporta como la demo.
class _Inestable extends FotoPerfilDemo {
  _Inestable(this.fallos, [this.error = const SinConexion()]);

  int fallos;
  final Object error;
  var subidas = 0;

  @override
  Future<String> subir(List<int> bytes) async {
    subidas++;
    if (fallos > 0) {
      fallos--;
      throw error;
    }
    return super.subir(bytes);
  }

  @override
  Future<void> quitar() async {
    if (fallos > 0) {
      fallos--;
      throw error;
    }
    return super.quitar();
  }
}

List<RepositoryProvider<Object>> _repos(
  FotoPerfilRepositorio foto, [
  SelectorImagenFalso? selector,
]) => [
  RepositoryProvider<FotoPerfilRepositorio>.value(value: foto),
  RepositoryProvider<PreparadorFoto>.value(
    value: preparadorDePrueba(selector ?? SelectorImagenFalso()),
  ),
];

Widget _encabezado({String url = ''}) => FotoPerfilProveedor(
  urlInicial: url,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: const [
      Row(
        children: [
          AvatarFotoPerfil(iniciales: 'HA', nombre: 'Hugo Antelo'),
          SizedBox(width: 14),
          Expanded(child: Text('Hugo Antelo')),
        ],
      ),
      AccionesFotoPerfil(),
    ],
  ),
);

Future<void> _abrirHoja(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('foto-perfil-avatar')));
  await asentar(tester);
}

/// Agrega una foto y abre la hoja de opciones con ella puesta.
Future<void> _hojaConFoto(WidgetTester tester) async {
  await _abrirHoja(tester);
  await tester.tap(find.byKey(const Key('foto-perfil-galeria')));
  await asentar(tester);
  await _abrirHoja(tester);
}

/// Responde a cada lectura de la foto con lo siguiente de [respuestas]: una
/// dirección, `null` o un error.
class _Lecturas extends FotoPerfilDemo {
  _Lecturas(this.respuestas);

  final List<Object?> respuestas;
  var lecturas = 0;

  @override
  Future<String?> actual() async {
    final r = respuestas[lecturas++];
    if (r is Exception || r is Error || r is FallaMarketplace) throw r!;
    return r as String?;
  }
}

FotoPerfilCubit _cubit(FotoPerfilRepositorio repo, {String? url}) =>
    FotoPerfilCubit(
      repo,
      preparadorDePrueba(),
      AppLocalizationsEs(),
      urlInicial: url,
    );

void main() {
  setUpAll(cargarFuentes);

  group('FotoPerfilCubit', () {
    test('cargar trae la foto actual; sin red deja las iniciales', () async {
      final c = _cubit(FotoPerfilDemo('/api/personas/1/foto'));
      await c.cargar();
      expect(c.state.url, '/api/personas/1/foto');
      expect(c.state.fase, FaseFotoPerfil.lista);

      final sinRed = _cubit(_Falla());
      await sinRed.cargar();
      expect(sinRed.state.tieneFoto, isFalse);
      expect(sinRed.state.fase, FaseFotoPerfil.lista);
    });

    test('elegir sube la foto comprimida y avisa el éxito', () async {
      final c = _cubit(FotoPerfilDemo());
      await c.cargar();
      await c.elegir(OrigenFoto.galeria);
      expect(c.state.tieneFoto, isTrue);
      expect(c.state.bytes, fotoDePrueba);
      expect(c.state.esError, isFalse);
      expect(c.state.mensaje, contains('actualizada'));
    });

    test('cancelar el selector no cambia nada', () async {
      final c = FotoPerfilCubit(
        FotoPerfilDemo(),
        preparadorDePrueba(SelectorImagenFalso(cancela: true)),
        AppLocalizationsEs(),
        urlInicial: '',
      );
      await c.elegir(OrigenFoto.camara);
      expect(c.state.tieneFoto, isFalse);
      expect(c.state.mensaje, isNull);
      expect(c.state.fase, FaseFotoPerfil.lista);
    });

    test(
      'un fallo sin red deja la foto anterior y reintenta lo mismo',
      () async {
        final repo = _Inestable(1);
        final c = _cubit(repo, url: '/foto-vieja');
        await c.elegir(OrigenFoto.galeria);
        expect(c.state.esError, isTrue);
        expect(c.state.sinRed, isTrue);
        expect(c.state.puedeReintentar, isTrue);
        expect(c.state.url, '/foto-vieja');

        await c.reintentar();
        expect(repo.subidas, 2);
        expect(c.state.esError, isFalse);
        expect(c.state.url, isNot('/foto-vieja'));
      },
    );

    test('sin acceso a la galería lo explica', () async {
      final c = FotoPerfilCubit(
        FotoPerfilDemo(),
        preparadorDePrueba(
          SelectorImagenImagePicker(
            elegir: (_, _) async =>
                throw PlatformException(code: 'photo_access_denied'),
          ),
        ),
        AppLocalizationsEs(),
        urlInicial: '',
      );
      await c.elegir(OrigenFoto.galeria);
      expect(c.state.esError, isTrue);
      expect(c.state.mensaje, contains('Sin acceso a tus fotos'));
      expect(c.state.fase, FaseFotoPerfil.lista);
    });

    test('un rechazo del servidor muestra su mensaje', () async {
      final c = _cubit(
        _Inestable(1, const OperacionRechazada('La foto no es una imagen.')),
      );
      await c.elegir(OrigenFoto.galeria);
      expect(c.state.mensaje, 'La foto no es una imagen.');
      expect(c.state.sinRed, isFalse);
    });

    test('quitar borra la foto; es idempotente en el repositorio', () async {
      final c = _cubit(FotoPerfilDemo('/foto'), url: '/foto');
      await c.quitar();
      expect(c.state.tieneFoto, isFalse);
      expect(c.state.mensaje, contains('iniciales'));
      await c.quitar();
      expect(c.state.esError, isFalse);
    });

    test('quitar sin red permite reintentar', () async {
      final repo = _Inestable(1);
      final c = _cubit(repo, url: '/foto');
      await c.quitar();
      expect(c.state.puedeReintentar, isTrue);
      await c.reintentar();
      expect(c.state.tieneFoto, isFalse);
    });
  });

  group('AvatarFoto', () {
    testWidgets('sin foto muestra las iniciales', (tester) async {
      await montar(
        tester,
        const AvatarFoto(iniciales: 'MQ', etiqueta: 'Marcelo Quiroga'),
      );
      expect(find.text('MQ'), findsOneWidget);
    });

    testWidgets('si la foto no carga, quedan las iniciales', (tester) async {
      await montar(
        tester,
        const AvatarFoto(
          iniciales: 'MQ',
          etiqueta: 'Marcelo Quiroga',
          url: 'assets/no-existe.jpg',
        ),
      );
      await asentar(tester);
      expect(find.text('MQ'), findsOneWidget);
    });
  });

  group('foto de perfil en pantalla', () {
    testWidgets('agregar desde la galería muestra la foto y el éxito', (
      tester,
    ) async {
      final selector = SelectorImagenFalso();
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo(), selector),
      );
      expect(find.text('Agregar foto'), findsOneWidget);
      expect(find.text('Quitar'), findsNothing);

      await tester.tap(find.byKey(const Key('foto-perfil-cambiar')));
      await asentar(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-galeria')));
      await asentar(tester);

      expect(selector.llamadas, 1);
      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(find.text('Quitar'), findsOneWidget);
      expect(find.byKey(const Key('foto-perfil-aviso')), findsOneWidget);
    });

    testWidgets('un error con reintento se resuelve con un toque', (
      tester,
    ) async {
      final repo = _Inestable(1);
      await montar(tester, _encabezado(), repositorios: _repos(repo));
      await tester.tap(find.byKey(const Key('foto-perfil-avatar')));
      await asentar(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-camara')));
      await asentar(tester);
      expect(find.textContaining('Sin conexión'), findsOneWidget);

      await tester.tap(find.byKey(const Key('foto-perfil-reintentar')));
      await asentar(tester);
      expect(find.byKey(const Key('foto-perfil-reintentar')), findsNothing);
      expect(find.text('Cambiar foto'), findsOneWidget);
    });

    testWidgets('negar la cámara lo explica y no sube nada', (tester) async {
      final anterior = PermisosServicio.instancia;
      PermisosServicio.instancia = PermisosServicioFalso(
        alSolicitar: EstadoPermiso.denegado,
      );
      addTearDown(() => PermisosServicio.instancia = anterior);
      final selector = SelectorImagenFalso();
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo(), selector),
      );
      await tester.tap(find.byKey(const Key('foto-perfil-avatar')));
      await asentar(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-camara')));
      await asentar(tester);
      expect(selector.llamadas, 0);
      expect(find.textContaining('Sin la cámara'), findsOneWidget);
      expect(find.byKey(const Key('foto-perfil-reintentar')), findsNothing);
    });

    testWidgets('quitar desde la hoja vuelve a las iniciales', (tester) async {
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo()),
      );
      await tester.tap(find.byKey(const Key('foto-perfil-avatar')));
      await asentar(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-galeria')));
      await asentar(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-quitar')));
      await asentar(tester);
      expect(find.text('Agregar foto'), findsOneWidget);
      expect(find.text('HA'), findsOneWidget);
    });

    testWidgets('sin foto la hoja no ofrece ver ni quitar', (tester) async {
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo()),
      );
      await _abrirHoja(tester);
      expect(find.byKey(const Key('foto-perfil-camara')), findsOneWidget);
      expect(find.byKey(const Key('foto-perfil-galeria')), findsOneWidget);
      expect(find.text('Ver foto'), findsNothing);
      expect(find.text('Quitar la foto'), findsNothing);
    });

    testWidgets('con foto, «Ver foto» va primero y la abre a pantalla '
        'completa', (tester) async {
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo()),
      );
      await _hojaConFoto(tester);
      expect(find.text('Quitar la foto'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('foto-perfil-ver'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('foto-perfil-camara'))).dy,
        ),
      );
      await tester.tap(find.byKey(const Key('foto-perfil-ver')));
      await asentar(tester);
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visor-fotos-cerrar')));
      await asentar(tester);
      expect(find.byType(VisorFotosCampo), findsNothing);
    });

    testWidgets('si la dirección venció, pide otra y muestra la foto', (
      tester,
    ) async {
      final repo = _Lecturas(['assets/imagenes/cultivo_generico.jpg']);
      await montar(
        tester,
        _encabezado(url: 'assets/vencida.jpg'),
        repositorios: _repos(repo),
      );
      await _abrirHoja(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-ver')));
      await asentar(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await asentar(tester);
      expect(repo.lecturas, 1);
      expect(find.byKey(const Key('foto-perfil-ampliada-fallo')), findsNothing);
      expect(
        find.descendant(
          of: find.byType(VisorFotosCampo),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sin red lo dice y «Reintentar» vuelve a pedirla', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      final repo = _Lecturas([const SinConexion(), 'assets/otra-rota.jpg']);
      await montar(
        tester,
        _encabezado(url: 'assets/vencida.jpg'),
        repositorios: _repos(repo),
      );
      await _abrirHoja(tester);
      await tester.tap(find.byKey(const Key('foto-perfil-ver')));
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await asentar(tester);
      }
      expect(
        find.text('Sin conexión. Conéctate para ver tu foto.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Reintentar')), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('foto-perfil-ampliada-reintentar')),
      );
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await asentar(tester);
      }
      expect(repo.lecturas, 2);
      expect(
        find.text('No pudimos cargar tu foto. Vuelve a intentarlo.'),
        findsOneWidget,
      );
      semantica.dispose();
    });

    for (final v in [
      matrizCliente.first,
      matrizCliente.last,
      matrizCampo.first,
    ]) {
      testWidgets('golden hoja con foto ${v.nombre}', (tester) async {
        await montar(
          tester,
          _encabezado(),
          variante: v,
          repositorios: _repos(FotoPerfilDemo()),
        );
        await _hojaConFoto(tester);
        await golden(tester, 'foto_perfil_hoja_${v.nombre}');
      }, skip: saltarGolden != null);

      testWidgets('golden ver foto sin red ${v.nombre}', (tester) async {
        await montar(
          tester,
          _encabezado(url: 'assets/vencida.jpg'),
          variante: v,
          repositorios: _repos(_Lecturas([const SinConexion()])),
        );
        await _abrirHoja(tester);
        await tester.tap(find.byKey(const Key('foto-perfil-ver')));
        for (var i = 0; i < 3; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await asentar(tester);
        }
        await golden(tester, 'foto_perfil_ver_sin_red_${v.nombre}');
      }, skip: saltarGolden != null);
    }

    testWidgets('los controles miden 56 dp o más y tienen etiqueta', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await montar(
        tester,
        _encabezado(),
        repositorios: _repos(FotoPerfilDemo()),
      );
      expect(
        tester.getSize(find.byKey(const Key('foto-perfil-cambiar'))).height,
        greaterThanOrEqualTo(56),
      );
      expect(
        find.bySemanticsLabel(RegExp('Sin foto de perfil')),
        findsOneWidget,
      );
      semantica.dispose();
    });

    for (final v in [...matrizCliente, ...matrizCampo]) {
      testWidgets('golden con foto ${v.nombre}', (tester) async {
        await montar(
          tester,
          _encabezado(),
          variante: v,
          repositorios: _repos(FotoPerfilDemo()),
        );
        await tester.tap(find.byKey(const Key('foto-perfil-cambiar')));
        await asentar(tester);
        await tester.tap(find.byKey(const Key('foto-perfil-galeria')));
        await asentar(tester);
        await golden(tester, 'foto_perfil_con_foto_${v.nombre}');
      }, skip: saltarGolden != null);
    }

    for (final v in [matrizCliente.first, matrizCampo.first]) {
      testWidgets('golden vacío y error ${v.nombre}', (tester) async {
        await montar(
          tester,
          _encabezado(),
          variante: v,
          repositorios: _repos(FotoPerfilDemo()),
        );
        await golden(tester, 'foto_perfil_vacio_${v.nombre}');
      }, skip: saltarGolden != null);
      testWidgets('golden error sin red ${v.nombre}', (tester) async {
        await montar(
          tester,
          _encabezado(),
          variante: v,
          repositorios: _repos(_Inestable(1)),
        );
        await tester.tap(find.byKey(const Key('foto-perfil-cambiar')));
        await asentar(tester);
        await tester.tap(find.byKey(const Key('foto-perfil-galeria')));
        await asentar(tester);
        await golden(tester, 'foto_perfil_sin_red_${v.nombre}');
      }, skip: saltarGolden != null);
    }
  });
}

class _Falla extends FotoPerfilDemo {
  @override
  Future<String?> actual() async => throw const SinConexion();
}
