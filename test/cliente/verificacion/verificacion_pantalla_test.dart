// La pantalla de verificación de identidad del cliente: estado y siguiente
// paso del servidor, las dos tarjetas (selfie y documento), captura solo con
// cámara, permiso explicado antes, vista previa, rechazo con motivo, «en
// revisión», «verificada por la oficina», sin red, el 422 por selfie vieja y
// los accesos desde el perfil y desde el aviso de cuenta sin aprobar.

import 'dart:typed_data';

import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/verificacion/data/verificacion_demo.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_cubit.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';

const _selfie = Key('verificacion-selfie-accion');
const _documento = Key('verificacion-documento_identidad-accion');

const _sinFotos = VerificacionIdentidad(
  estado: EstadoVerificacion.pendiente,
  siguientePaso: SiguientePasoVerificacion.subirDocumentos,
  documentosFaltantes: [
    TipoFotoVerificacion.selfie,
    TipoFotoVerificacion.documentoIdentidad,
  ],
);

class _SinArchivos implements SelectorArchivos {
  @override
  Future<List<ArchivoPorSubir>> elegirVarios({bool varios = true}) async =>
      const [];
}

/// Un repositorio que graba lo subido y falla cuando se le pide.
class _Repo extends VerificacionDemo {
  _Repo({super.inicial, this.fallaAlVer, this.fallaAlSubir});

  Object? fallaAlVer;
  Object? fallaAlSubir;
  final subidas = <CapturaVerificacion>[];
  var bytesSubidos = <int>[];

  @override
  Future<VerificacionIdentidad> ver() {
    final f = fallaAlVer;
    if (f != null) return Future.error(f);
    return super.ver();
  }

  Future<VerificacionIdentidad> _anota(
    CapturaVerificacion c,
    Future<VerificacionIdentidad> Function(CapturaVerificacion) subir,
  ) {
    subidas.add(c);
    bytesSubidos = [...c.bytes];
    final f = fallaAlSubir;
    if (f != null) return Future.error(f);
    return subir(c);
  }

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion c) =>
      _anota(c, super.subirSelfie);

  @override
  Future<VerificacionIdentidad> subirDocumento(CapturaVerificacion c) =>
      _anota(c, super.subirDocumento);
}

/// Nunca responde: la pantalla se queda cargando.
class _RepoQueNoResponde extends VerificacionDemo {
  @override
  Future<VerificacionIdentidad> ver() => Future.any([]);
}

Future<void> _montar(
  WidgetTester tester,
  VerificacionRepositorio repo, {
  GestorPermisosEnMemoria? permisos,
  SelectorImagenFalso? selector,
  Size tamano = const Size(412, 915),
  bool asentar = true,
  bool desdeInicio = false,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VerificacionRepositorio>.value(value: repo),
        RepositoryProvider<SelectorArchivos>.value(value: _SinArchivos()),
        RepositoryProvider<PreparadorFoto>.value(
          value: preparadorDePrueba(selector),
        ),
        RepositoryProvider<GestorPermisos>.value(
          value:
              permisos ??
              GestorPermisosEnMemoria(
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
        home: desdeInicio
            ? Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      key: const Key('ir-a-verificar'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const VerificacionPantalla(),
                        ),
                      ),
                      child: const Text('Inicio de prueba'),
                    ),
                  ),
                ),
              )
            : const VerificacionPantalla(),
      ),
    ),
  );
  if (asentar) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> _tocar(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    // La lista es perezosa: con el texto grande la tarjeta aún no se armó.
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

VerificacionIdentidad _con({
  EstadoVerificacion estado = EstadoVerificacion.pendiente,
  SiguientePasoVerificacion paso = SiguientePasoVerificacion.subirDocumentos,
  String? motivo,
  List<TipoFotoVerificacion> faltantes = const [],
  bool oficina = false,
  List<FotoVerificacion> fotos = const [],
}) => VerificacionIdentidad(
  estado: estado,
  siguientePaso: paso,
  motivoRechazo: motivo,
  documentosFaltantes: faltantes,
  verificadaPorOficina: oficina,
  fotos: fotos,
);

/// Un repositorio cuyo servidor responde `inicio` al subir la última foto.
class _RepoQueTermina extends _Repo {
  _RepoQueTermina() : super(inicial: _sinFotos);

  @override
  Future<VerificacionIdentidad> ver() async => _sinFotos;

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion c) async =>
      const VerificacionIdentidad(
        estado: EstadoVerificacion.pendiente,
        siguientePaso: SiguientePasoVerificacion.inicio,
      );
}

void main() {
  testWidgets('siguiente_paso inicio del servidor sale al Inicio', (
    tester,
  ) async {
    final repo = _RepoQueTermina();
    await _montar(tester, repo, desdeInicio: true);
    await tester.tap(find.byKey(const Key('ir-a-verificar')));
    await tester.pumpAndSettle();
    expect(find.byType(VerificacionPantalla), findsOneWidget);
    final cubit = BlocProvider.of<VerificacionCubit>(
      tester.element(find.byType(PaginaPerfilCampo)),
    );
    await cubit.enviar(
      CapturaVerificacion(
        tipo: TipoFotoVerificacion.selfie,
        bytes: Uint8List.fromList([1]),
        capturadaEn: DateTime(2026, 12, 10),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VerificacionPantalla), findsNothing);
    expect(find.byKey(const Key('ir-a-verificar')), findsOneWidget);
  });

  testWidgets('sin fotos: resumen, dos tarjetas con «Falta» y sus acciones', (
    tester,
  ) async {
    await _montar(tester, _Repo(inicial: _sinFotos));
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.text('Verificación de identidad'), findsOneWidget);
    expect(find.text('Falta verificar tu identidad'), findsOneWidget);
    expect(find.byType(TarjetaDocumentoMarketplace), findsNWidgets(2));
    expect(find.text('Selfie'), findsOneWidget);
    expect(find.text('Documento de identidad'), findsOneWidget);
    expect(find.text('Falta'), findsNWidgets(2));
    expect(find.text('Tomar selfie'), findsOneWidget);
    expect(find.text('Fotografiar documento'), findsOneWidget);
    expect(find.textContaining('Carnet, licencia de conducir'), findsOneWidget);
    expect(find.byKey(const Key('verificacion-aviso-oficina')), findsNothing);
    // Nada de galería ni de «archivo»: solo cámara.
    expect(find.textContaining('Elegir de la galería'), findsNothing);
  });

  testWidgets('cargando: esqueleto, sin ruedita', (tester) async {
    await _montar(tester, _RepoQueNoResponde(), asentar: false);
    expect(find.byType(EsqueletoCampo), findsWidgets);
    expect(find.byType(TarjetaDocumentoMarketplace), findsNothing);
  });

  testWidgets('sin red: lo dice y reintentar vuelve a cargar', (tester) async {
    final repo = _Repo(inicial: _sinFotos, fallaAlVer: const SinConexion());
    await _montar(tester, repo);
    expect(find.byType(EstadoErrorMarketplace), findsOneWidget);
    expect(
      find.text('Sin conexión. Necesitamos señal para revisar tu cuenta.'),
      findsOneWidget,
    );
    repo.fallaAlVer = null;
    await tester.tap(find.byKey(const ValueKey('estado-reintentar')));
    await tester.pumpAndSettle();
    expect(find.byType(TarjetaDocumentoMarketplace), findsNWidgets(2));
  });

  testWidgets('un error que no es de red (403) no dice «sin conexión»', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(
        inicial: _sinFotos,
        fallaAlVer: const OperacionRechazada('No', codigo: 403),
      ),
    );
    expect(find.byType(EstadoErrorMarketplace), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsNothing);
    expect(find.text('Vuelve a intentarlo en un momento.'), findsOneWidget);
  });

  testWidgets('la selfie sale de la cámara frontal, sin galería, y pasa por '
      'la vista previa', (tester) async {
    final repo = _Repo(inicial: _sinFotos);
    final selector = SelectorImagenFalso();
    await _montar(tester, repo, selector: selector);
    await _tocar(tester, find.byKey(_selfie));
    expect(find.text('Revisa tu foto'), findsOneWidget);
    expect(selector.selfies, 1);
    expect(selector.galeria, 0);
    expect(repo.subidas, isEmpty);
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidas, hasLength(1));
    expect(repo.subidas.single.tipo, TipoFotoVerificacion.selfie);
    expect(repo.bytesSubidos, isNotEmpty);
    // La copia en memoria ya se soltó.
    expect(repo.subidas.single.borrada, isTrue);
    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('Volver a tomar la selfie'), findsOneWidget);
  });

  testWidgets('el documento va directo a la cámara trasera, sin galería', (
    tester,
  ) async {
    final repo = _Repo(inicial: _sinFotos);
    final selector = SelectorImagenFalso();
    await _montar(tester, repo, selector: selector);
    await _tocar(tester, find.byKey(_documento));
    expect(selector.llamadas, 1);
    expect(selector.selfies, 0);
    expect(selector.galeria, 0);
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidas.single.tipo, TipoFotoVerificacion.documentoIdentidad);
    expect(repo.subidas.single.borrada, isTrue);
  });

  testWidgets('«Repetir» vuelve a abrir la cámara y no envía nada', (
    tester,
  ) async {
    final repo = _Repo(inicial: _sinFotos);
    final selector = SelectorImagenFalso();
    await _montar(tester, repo, selector: selector);
    await _tocar(tester, find.byKey(_selfie));
    await _tocar(tester, find.byKey(const Key('documento-repetir')));
    expect(selector.selfies, 2);
    expect(repo.subidas, isEmpty);
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidas, hasLength(1));
  });

  testWidgets('si la persona cancela la cámara no se envía nada', (
    tester,
  ) async {
    final repo = _Repo(inicial: _sinFotos);
    await _montar(tester, repo, selector: SelectorImagenFalso(cancela: true));
    await _tocar(tester, find.byKey(_selfie));
    expect(find.text('Revisa tu foto'), findsNothing);
    expect(repo.subidas, isEmpty);
  });

  testWidgets('el permiso de cámara se explica antes del aviso del sistema', (
    tester,
  ) async {
    final repo = _Repo(inicial: _sinFotos);
    final selector = SelectorImagenFalso();
    final permisos = GestorPermisosEnMemoria();
    await _montar(tester, repo, selector: selector, permisos: permisos);
    await _tocar(tester, find.byKey(_selfie));
    // Primero la explicación: todavía no se pidió nada ni se abrió la cámara.
    expect(find.text('Usar la cámara'), findsOneWidget);
    expect(permisos.pedidos, isEmpty);
    expect(selector.llamadas, 0);
    await _tocar(tester, find.byKey(const Key('permiso-continuar')));
    expect(permisos.pedidos, [PermisoApp.camara]);
    expect(selector.selfies, 1);
  });

  testWidgets('«Ahora no» en la explicación no abre la cámara', (tester) async {
    final selector = SelectorImagenFalso();
    final permisos = GestorPermisosEnMemoria();
    await _montar(
      tester,
      _Repo(inicial: _sinFotos),
      selector: selector,
      permisos: permisos,
    );
    await _tocar(tester, find.byKey(_selfie));
    await _tocar(tester, find.byKey(const Key('permiso-ahora-no')));
    expect(permisos.pedidos, isEmpty);
    expect(selector.llamadas, 0);
  });

  testWidgets('con la cámara bloqueada la selfie no cae a la galería y guía '
      'a los ajustes', (tester) async {
    final selector = SelectorImagenFalso();
    final permisos = GestorPermisosEnMemoria(
      estados: {PermisoApp.camara: EstadoPermiso.denegadoParaSiempre},
    );
    await _montar(
      tester,
      _Repo(inicial: _sinFotos),
      selector: selector,
      permisos: permisos,
    );
    await _tocar(tester, find.byKey(_selfie));
    expect(
      find.textContaining('Sin la cámara no podemos tomar tu selfie'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('permiso-abrir-ajustes')), findsOneWidget);
    expect(selector.llamadas, 0);
  });

  testWidgets('sin cámara en el dispositivo lo avisa y no hay galería', (
    tester,
  ) async {
    final selector = SelectorImagenFalso()..sinCamara = true;
    await _montar(tester, _Repo(inicial: _sinFotos), selector: selector);
    await _tocar(tester, find.byKey(_selfie));
    expect(
      find.text('La cámara no está disponible en este dispositivo'),
      findsOneWidget,
    );
    expect(selector.galeria, 0);
  });

  testWidgets('422 por selfie vieja: muestra el motivo y deja volver a '
      'tomarla; la copia se borró', (tester) async {
    final repo = _Repo(
      inicial: _sinFotos,
      fallaAlSubir: const OperacionRechazada(
        'La selfie no es reciente.',
        codigo: 422,
        errores: {'capturada_en': 'Toma la selfie ahora mismo.'},
      ),
    );
    await _montar(tester, repo);
    await _tocar(tester, find.byKey(_selfie));
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(find.text('No se envió'), findsOneWidget);
    expect(find.text('Toma la selfie ahora mismo.'), findsOneWidget);
    expect(repo.subidas.single.borrada, isTrue);
    // Se puede volver a tomar.
    expect(find.text('Volver a tomar la selfie'), findsOneWidget);
    repo.fallaAlSubir = null;
    await _tocar(tester, find.byKey(_selfie));
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('Toma la selfie ahora mismo.'), findsNothing);
  });

  testWidgets('el envío sin red dice que la foto no se guardó', (tester) async {
    final repo = _Repo(inicial: _sinFotos, fallaAlSubir: const SinConexion());
    await _montar(tester, repo);
    await _tocar(tester, find.byKey(_documento));
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(find.text('No se envió'), findsOneWidget);
    expect(find.textContaining('no se envió ni se guardó'), findsOneWidget);
    expect(repo.subidas.single.borrada, isTrue);
  });

  testWidgets('rechazada: dice el motivo de la foto y de la cuenta, y se puede '
      'tomar de nuevo', (tester) async {
    final repo = _Repo(
      inicial: _con(
        estado: EstadoVerificacion.rechazado,
        paso: SiguientePasoVerificacion.corregir,
        motivo: 'La selfie no es tuya',
        faltantes: const [TipoFotoVerificacion.selfie],
        fotos: [
          FotoVerificacion(
            id: 2,
            tipo: TipoFotoVerificacion.selfie,
            estado: EstadoFotoVerificacion.rechazado,
            motivoRechazo: 'Sales con lentes oscuros',
            subidoEn: DateTime(2026, 12, 8),
          ),
          const FotoVerificacion(
            id: 1,
            tipo: TipoFotoVerificacion.documentoIdentidad,
            estado: EstadoFotoVerificacion.aprobado,
          ),
        ],
      ),
    );
    await _montar(tester, repo);
    expect(find.text('Corrige lo que observamos'), findsOneWidget);
    expect(find.text('Motivo: La selfie no es tuya'), findsOneWidget);
    expect(find.text('Rechazado'), findsOneWidget);
    expect(find.text('Motivo: Sales con lentes oscuros'), findsOneWidget);
    expect(find.text('Volver a tomar la selfie'), findsOneWidget);
    // El documento aprobado no se pisa: sin acción.
    expect(find.text('Aprobado'), findsOneWidget);
    expect(find.byKey(_documento), findsNothing);
  });

  testWidgets('en revisión: lo dice y deja cambiar la foto que nadie revisó', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(
        inicial: _con(
          paso: SiguientePasoVerificacion.enRevision,
          fotos: const [
            FotoVerificacion(
              id: 2,
              tipo: TipoFotoVerificacion.selfie,
              estado: EstadoFotoVerificacion.enRevision,
            ),
            FotoVerificacion(
              id: 1,
              tipo: TipoFotoVerificacion.documentoIdentidad,
              estado: EstadoFotoVerificacion.enRevision,
            ),
          ],
        ),
      ),
    );
    expect(find.text('Estamos revisando tus fotos'), findsOneWidget);
    expect(find.text('En revisión'), findsNWidgets(2));
    expect(find.byKey(_selfie), findsOneWidget);
  });

  testWidgets('verificada por la oficina: pide completar lo que falta', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(
        inicial: _con(
          estado: EstadoVerificacion.aprobado,
          paso: SiguientePasoVerificacion.listo,
          oficina: true,
          faltantes: const [
            TipoFotoVerificacion.selfie,
            TipoFotoVerificacion.documentoIdentidad,
          ],
        ),
      ),
    );
    expect(find.text('Tu identidad está verificada'), findsOneWidget);
    expect(find.byKey(const Key('verificacion-aviso-oficina')), findsOneWidget);
    expect(
      find.textContaining('La oficina comprobó tu identidad'),
      findsOneWidget,
    );
    expect(find.byKey(_selfie), findsOneWidget);
    expect(find.byKey(_documento), findsOneWidget);
  });

  testWidgets('listo sin pendientes: sin acciones ni aviso', (tester) async {
    await _montar(
      tester,
      _Repo(
        inicial: _con(
          estado: EstadoVerificacion.aprobado,
          paso: SiguientePasoVerificacion.listo,
          fotos: const [
            FotoVerificacion(
              id: 2,
              tipo: TipoFotoVerificacion.selfie,
              estado: EstadoFotoVerificacion.aprobado,
            ),
            FotoVerificacion(
              id: 1,
              tipo: TipoFotoVerificacion.documentoIdentidad,
              estado: EstadoFotoVerificacion.aprobado,
            ),
          ],
        ),
      ),
    );
    expect(find.byKey(_selfie), findsNothing);
    expect(find.byKey(_documento), findsNothing);
    expect(find.byKey(const Key('verificacion-aviso-oficina')), findsNothing);
  });

  for (final (estado, paso, titulo) in [
    (
      EstadoVerificacion.suspendido,
      SiguientePasoVerificacion.suspendido,
      'Tu cuenta está suspendida',
    ),
    (
      EstadoVerificacion.baja,
      SiguientePasoVerificacion.baja,
      'Tu cuenta fue dada de baja',
    ),
  ]) {
    testWidgets('$titulo: sin acciones para subir fotos', (tester) async {
      await _montar(
        tester,
        _Repo(
          inicial: _con(
            estado: estado,
            paso: paso,
            faltantes: const [TipoFotoVerificacion.selfie],
          ),
        ),
      );
      expect(find.text(titulo), findsOneWidget);
      expect(find.byKey(_selfie), findsNothing);
      expect(find.byKey(_documento), findsNothing);
    });
  }

  testWidgets('texto al 200 % en 360x640 no desborda', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _montar(
      tester,
      _Repo(inicial: _sinFotos),
      tamano: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    await _tocar(tester, find.byKey(_selfie));
    expect(find.text('Revisa tu foto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('las acciones miden al menos 56', (tester) async {
    await _montar(tester, _Repo(inicial: _sinFotos));
    for (final k in [_selfie, _documento]) {
      await tester.ensureVisible(find.byKey(k));
      expect(
        tester.getSize(find.byKey(k)).height,
        greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
      );
    }
  });

  group('acceso desde los avisos', () {
    Future<void> montarBoton(WidgetTester tester, {bool conRepo = true}) async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            if (conRepo)
              RepositoryProvider<VerificacionRepositorio>.value(
                value: VerificacionDemo(inicial: _sinFotos),
              ),
            RepositoryProvider<SelectorArchivos>.value(value: _SinArchivos()),
            RepositoryProvider<PreparadorFoto>.value(
              value: preparadorDePrueba(),
            ),
            RepositoryProvider<GestorPermisos>.value(
              value: GestorPermisosEnMemoria(),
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
            home: const Scaffold(body: BotonVerificarIdentidad()),
          ),
        ),
      );
    }

    testWidgets('«Verificar mi identidad» abre la verificación', (
      tester,
    ) async {
      await montarBoton(tester);
      await tester.tap(find.byKey(const Key('verificar-identidad')));
      await tester.pumpAndSettle();
      expect(find.byType(VerificacionPantalla), findsOneWidget);
    });

    testWidgets('sin el repositorio no se ofrece', (tester) async {
      await montarBoton(tester, conRepo: false);
      expect(find.byKey(const Key('verificar-identidad')), findsNothing);
    });

    test('solo una cuenta pendiente o rechazada ofrece verificar', () {
      expect(EstadoCuentaCliente.pendiente.puedeVerificar, isTrue);
      expect(EstadoCuentaCliente.rechazado.puedeVerificar, isTrue);
      expect(EstadoCuentaCliente.aprobado.puedeVerificar, isFalse);
      expect(EstadoCuentaCliente.suspendido.puedeVerificar, isFalse);
    });
  });

  test('la foto se suelta con borrar()', () {
    final c = CapturaVerificacion(
      tipo: TipoFotoVerificacion.selfie,
      bytes: Uint8List.fromList([1, 2]),
      capturadaEn: DateTime.utc(2026),
    );
    expect(c.borrada, isFalse);
    c.borrar();
    expect(c.borrada, isTrue);
    expect(c.bytes, isEmpty);
  });
}
