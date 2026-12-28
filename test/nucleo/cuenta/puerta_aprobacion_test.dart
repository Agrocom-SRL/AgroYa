// La página común del estado de la cuenta y su puerta (ADR 0060, fase 2):
// una sola fuente (`EstadoCuentaCubit` sobre `mis-datos`), «Qué falta» según
// el servidor y la raíz mientras falte algo para operar, en las dos apps.
// Con goldens del cliente en claro y oscuro a 360x640 y 412x915 (los del
// operador están en `test/ui/ui_perfil_operador`).

import 'dart:async';

import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/contenido_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion, EstadoFotoDron, FotoDelDron;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../operador/dron/dobles_drones.dart';
import '../../ui/ui_negociacion_operador/ayudas.dart'
    show cargarFuentes, conGoldens;

/// Devuelve [valor] y cuenta las lecturas; [falla] la hace fallar.
class _Repo implements EstadoCuentaRepositorio {
  _Repo(this.valor);

  EstadoCuenta valor;
  Object? falla;
  int lecturas = 0;

  @override
  Future<EstadoCuenta> cargar() async {
    lecturas++;
    final f = falla;
    if (f != null) throw f;
    return valor;
  }
}

/// Un repositorio que todavía no responde.
class _RepoLento implements EstadoCuentaRepositorio {
  @override
  Future<EstadoCuenta> cargar() => Completer<EstadoCuenta>().future;
}

const _hijo = 'INICIO-DE-LA-APP';

EstadoCuenta _pendiente({
  List<String> faltantes = const ['cedula_anverso'],
  List<String>? porSubir,
  String? siguientePaso,
}) => EstadoCuenta(
  aprobacion: EstadoAprobacion.pendiente,
  documentosFaltantes: faltantes,
  documentosPorSubir: porSubir,
  siguientePaso: siguientePaso,
  puedeOfertar: false,
  puedePublicar: false,
);

/// Lo que la app aporta: anota los requisitos abiertos y los reenvíos.
class _App {
  final abiertos = <String>[];
  var reenvios = 0;
  Object? fallaReenvio;

  ContenidoEstadoCuenta contenido({bool conReenvio = true}) =>
      ContenidoEstadoCuenta(
        abrirRequisito: (_, r) async => abiertos.add(r),
        abrirDron: (_, d) async => abiertos.add('dron:${d.id}'),
        reenviarARevision: conReenvio
            ? (_) async {
                reenvios++;
                final f = fallaReenvio;
                if (f != null) throw f;
              }
            : null,
      );
}

Future<EstadoCuentaCubit> _montar(
  WidgetTester tester,
  EstadoCuentaRepositorio repo, {
  ContenidoEstadoCuenta? contenido,
  double escala = 1,
  bool asentar = true,
  Stream<void>? alActualizar,
  Widget Function(EstadoCuentaCubit cubit)? pantalla,
  Flavor flavor = Flavor.operador,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = const Size(360, 720),
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final cubit = EstadoCuentaCubit(repo, alActualizar: alActualizar)..cargar();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ConfiguracionDeApp>.value(
          value: ConfiguracionDeApp(
            rol: configuracionCliente.rol,
            portada: configuracionCliente.portada,
            onboarding: configuracionCliente.onboarding,
            registro: configuracionCliente.registro,
            estadoCuenta: contenido,
          ),
        ),
        RepositoryProvider<EstadoCuentaRepositorio>.value(value: repo),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body:
              pantalla?.call(cubit) ??
              PuertaAprobacion(cubit: cubit, child: const Text(_hijo)),
        ),
      ),
    ),
  );
  if (asentar) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return cubit;
}

/// La página abierta directamente (como desde el Perfil), con el cubit.
Widget _pagina(EstadoCuentaCubit cubit) =>
    BlocProvider.value(value: cubit, child: const EstadoCuentaPantalla());

void main() {
  setUpAll(cargarFuentes);

  testWidgets('aprobada: deja pasar al inicio de la app', (tester) async {
    await _montar(
      tester,
      _Repo(const EstadoCuenta(aprobacion: EstadoAprobacion.aprobado)),
    );
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('sin ficha ni dato: deja pasar (el servidor frena cada acción)', (
    tester,
  ) async {
    await _montar(tester, _Repo(EstadoCuenta.sinDato));
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('pendiente con documentos por subir: la página es la raíz y '
      'cada requisito lleva a su pantalla', (tester) async {
    final app = _App();
    final repo = _Repo(_pendiente());
    await _montar(tester, repo, contenido: app.contenido());
    expect(find.text(_hijo), findsNothing);
    expect(find.text('Termina tu registro'), findsOneWidget);
    expect(find.text('Cédula de identidad, anverso'), findsOneWidget);
    final antes = repo.lecturas;
    await tester.tap(find.byKey(const Key('cuenta-falta-cedula_anverso')));
    await tester.pumpAndSettle();
    expect(app.abiertos, ['cedula_anverso']);
    // Al volver se relee el estado.
    expect(repo.lecturas, antes + 1);
    expect(find.byKey(const Key('cuenta-actualizar')), findsNothing);
  });

  testWidgets('un documento enviado figura en revisión y no se pide de nuevo', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(
        _pendiente(
          faltantes: const ['selfie', 'cedula_anverso'],
          porSubir: const ['selfie'],
          siguientePaso: 'subir_documentos',
        ),
      ),
      contenido: _App().contenido(),
    );
    expect(find.byKey(const Key('cuenta-falta-selfie')), findsOneWidget);
    expect(find.byKey(const Key('cuenta-falta-cedula_anverso')), findsNothing);
    expect(
      find.byKey(const Key('cuenta-enviado-cedula_anverso')),
      findsOneWidget,
    );
    expect(find.text('Enviado. La oficina lo está revisando.'), findsOneWidget);
  });

  testWidgets('sin dron: «Tu dron» lleva a registrarlo', (tester) async {
    final app = _App();
    await _montar(
      tester,
      _Repo(
        _pendiente(
          faltantes: const [],
          porSubir: const [],
          siguientePaso: 'registrar_dron',
        ),
      ),
      contenido: app.contenido(),
    );
    expect(find.text('Tu dron'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cuenta-falta-registrar_dron')));
    await tester.pumpAndSettle();
    expect(app.abiertos, ['registrar_dron']);
  });

  testWidgets('la foto rechazada dice su motivo', (tester) async {
    await _montar(
      tester,
      _Repo(
        const EstadoCuenta(
          aprobacion: EstadoAprobacion.pendiente,
          documentosPorSubir: ['selfie'],
          rechazos: {'selfie': 'Se ve borrosa'},
        ),
      ),
      contenido: _App().contenido(),
    );
    expect(
      find.text('Rechazado: Se ve borrosa. Tócalo para enviarlo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('lista cada dron con su estado y sus fotos, también con la '
      'cuenta aprobada', (tester) async {
    final app = _App();
    await _montar(
      tester,
      _Repo(
        EstadoCuenta(
          aprobacion: EstadoAprobacion.aprobado,
          siguientePaso: 'esperar_revision_dron',
          drones: [
            dronDePrueba('1'),
            dronDePrueba(
              '2',
              aprobacion: EstadoAprobacion.pendiente,
              fotos: const [
                FotoDelDron(id: 1, estado: EstadoFotoDron.aprobada),
                FotoDelDron(id: 2, estado: EstadoFotoDron.enRevision),
              ],
            ),
          ],
        ),
      ),
      contenido: app.contenido(),
      pantalla: _pagina,
    );
    expect(
      find.text('Aprobado. Falta subir sus fotos. No te impide trabajar'),
      findsOneWidget,
    );
    expect(
      find.text(
        'En revisión. Tu cuenta sigue aprobada: solo se revisa este dron. '
        'Fotos: 1 en revisión · 1 aprobada',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('cuenta-dron-2')));
    await tester.pumpAndSettle();
    expect(app.abiertos, ['dron:2']);
  });

  testWidgets('sin poder leer los drones, el paso del servidor igual se dice', (
    tester,
  ) async {
    final app = _App();
    final repo = _Repo(
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.aprobado,
        siguientePaso: 'esperar_revision_dron',
      ),
    );
    final cubit = await _montar(
      tester,
      repo,
      contenido: app.contenido(),
      pantalla: _pagina,
    );
    expect(
      find.byKey(const Key('cuenta-enviado-esperar_revision_dron')),
      findsOneWidget,
    );
    repo.valor = const EstadoCuenta(
      aprobacion: EstadoAprobacion.aprobado,
      siguientePaso: 'subir_fotos_dron',
    );
    await cubit.cargar();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cuenta-fotos-dron')));
    await tester.pumpAndSettle();
    expect(app.abiertos, ['subir_fotos_dron']);
  });

  testWidgets('pendiente con todo enviado: lleva al inicio (ADR 0058)', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(
        _pendiente(
          faltantes: const ['selfie'],
          porSubir: const [],
          siguientePaso: 'en_revision',
        ),
      ),
    );
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('no aprobada y sin documentos faltantes: dice claro que la '
      'oficina la está revisando', (tester) async {
    await _montar(
      tester,
      _Repo(_pendiente(faltantes: const [])),
      pantalla: _pagina,
    );
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);
    expect(
      find.textContaining('La oficina de AgroYa está revisando tu cuenta'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('cuenta-nada-falta')), findsOneWidget);
    expect(find.text('Nada por ahora'), findsOneWidget);
    final pasos = tester.widget<IndicadorPasosCampo>(
      find.byKey(const Key('cuenta-pasos')),
    );
    expect(pasos.actual, 2);
  });

  testWidgets('rechazada: sigue en la página, con el motivo y el reenvío', (
    tester,
  ) async {
    final app = _App();
    final repo = _Repo(
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.rechazado,
        motivo: 'Foto ilegible',
        siguientePaso: 'corregir',
      ),
    );
    await _montar(tester, repo, contenido: app.contenido());
    expect(find.text(_hijo), findsNothing);
    expect(find.text('Motivo: Foto ilegible'), findsOneWidget);
    expect(find.byKey(const Key('cuenta-pasos')), findsNothing);
    repo.valor = _pendiente(faltantes: const [], porSubir: const []);
    await tester.tap(find.byKey(const Key('cuenta-reenviar')));
    await tester.pumpAndSettle();
    expect(app.reenvios, 1);
    // Ya enviada y sin nada por hacer: pasa al inicio.
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('rechazada sin red al reenviar: lo dice y sigue en la página', (
    tester,
  ) async {
    final app = _App()..fallaReenvio = const SinConexion();
    await _montar(
      tester,
      _Repo(const EstadoCuenta(aprobacion: EstadoAprobacion.rechazado)),
      contenido: app.contenido(),
    );
    await tester.tap(find.byKey(const Key('cuenta-reenviar')));
    await tester.pumpAndSettle();
    expect(
      find.text('Sin conexión. Necesitamos señal para revisar tu cuenta.'),
      findsOneWidget,
    );
  });

  testWidgets('la app que no reenvía (cliente) no muestra el botón', (
    tester,
  ) async {
    await _montar(
      tester,
      _Repo(const EstadoCuenta(aprobacion: EstadoAprobacion.rechazado)),
      contenido: _App().contenido(conReenvio: false),
    );
    expect(find.byKey(const Key('cuenta-reenviar')), findsNothing);
  });

  testWidgets('el aviso del servidor de que la cuenta cambió la relee sola', (
    tester,
  ) async {
    final aviso = StreamController<void>.broadcast();
    addTearDown(aviso.close);
    final repo = _Repo(_pendiente());
    await _montar(tester, repo, alActualizar: aviso.stream);
    final antes = repo.lecturas;
    repo.valor = const EstadoCuenta(aprobacion: EstadoAprobacion.aprobado);
    aviso.add(null);
    // Los avisos cercanos se juntan antes de leer.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(repo.lecturas, antes + 1);
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('pendiente: el paso a paso marca Documentos y la pastilla no '
      'es ámbar', (tester) async {
    await _montar(tester, _Repo(_pendiente()));
    final pasos = tester.widget<IndicadorPasosCampo>(
      find.byKey(const Key('cuenta-pasos')),
    );
    expect(pasos.pasos, ['Registro', 'Documentos', 'Revisión']);
    expect(pasos.actual, 1);
    for (final chip in tester.widgetList<ChipEstadoMarketplace>(
      find.byType(ChipEstadoMarketplace),
    )) {
      expect(chip.tono, isNot(TonoEstado.alerta));
    }
  });

  testWidgets('cargando: la página con su cabecera y un esqueleto', (
    tester,
  ) async {
    await _montar(tester, _RepoLento(), asentar: false);
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byKey(const Key('cuenta-cargando')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('primera lectura sin red: la puerta deja pasar', (tester) async {
    await _montar(tester, _Repo(_pendiente())..falla = const SinConexion());
    expect(find.text(_hijo), findsOneWidget);
  });

  testWidgets('la página abierta sin red dice qué pasa y deja reintentar', (
    tester,
  ) async {
    final repo = _Repo(_pendiente())..falla = const SinConexion();
    await _montar(tester, repo, pantalla: _pagina);
    expect(
      find.text('No pudimos revisar el estado de tu cuenta'),
      findsOneWidget,
    );
    repo.falla = null;
    await tester.tap(find.byKey(const ValueKey('estado-reintentar')));
    await tester.pumpAndSettle();
    expect(find.text('Termina tu registro'), findsOneWidget);
  });

  testWidgets('al 200 % no desborda', (tester) async {
    await _montar(tester, _Repo(_pendiente()), escala: 2);
    expect(tester.takeException(), isNull);
  });

  // Goldens de la página en el cliente (antes solo tenía una tarjeta en el
  // Perfil).
  final estados = <String, EstadoCuenta>{
    'por_subir': _pendiente(
      faltantes: const ['selfie', 'cedula_anverso', 'cedula_reverso'],
      porSubir: const ['cedula_anverso', 'cedula_reverso'],
    ),
    'en_revision': _pendiente(faltantes: const []),
    'rechazada': const EstadoCuenta(
      aprobacion: EstadoAprobacion.rechazado,
      motivo: 'La selfie no coincide con tu cédula',
      documentosFaltantes: ['selfie'],
    ),
  };
  for (final MapEntry(key: nombre, value: estado) in estados.entries) {
    for (final modo in ModoVisualCampo.values) {
      for (final t in const [Size(360, 640), Size(412, 915)]) {
        final id =
            'estado_cuenta_cliente_${nombre}_${modo.name}_'
            '${t.width.toInt()}x${t.height.toInt()}';
        testWidgets(id, (tester) async {
          await _montar(
            tester,
            _Repo(estado),
            contenido: _App().contenido(conReenvio: false),
            pantalla: _pagina,
            flavor: Flavor.cliente,
            modo: modo,
            tamano: t,
          );
          expect(tester.takeException(), isNull);
          if (conGoldens) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$id.png'),
            );
          }
        });
      }
    }
  }
}
