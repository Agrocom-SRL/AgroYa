// El paso legal del registro en las dos apps (agroya-web #414): correo de
// respaldo, «Soy mayor de 18 años» y «Acepto los Términos y la Política de
// privacidad» obligatorias, la carga de las versiones vigentes con su error y
// su falta de red, el `422 version_legal_desactualizada` y la hoja de cada
// documento. Goldens del bloque en claro y oscuro, cliente y operador.
//
// Regenerar: flutter test --update-goldens test/ui/ui_registro_legal
// Los goldens solo se comparan en macOS.

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/registro_cliente_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/bloque_legal_registro.dart'
    show abridorDeEnlaces;
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    as proveedor;
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/auth/cuenta/ayudas_verificacion.dart';

const _chico = Size(360, 640);
const _grande = Size(412, 915);

final bool _conGoldens = Platform.isMacOS;

/// Registro del cliente que guarda lo enviado. Con [falla] la primera vez
/// lanza eso; si no, queda esperando (no hace falta entrar a la app).
class _AccesoCliente implements AccesoRepositorio {
  _AccesoCliente({this.falla});

  Object? falla;
  final enviados = <DatosRegistroCliente>[];

  @override
  Future<SesionCliente> registrar(DatosRegistroCliente datos) {
    enviados.add(datos);
    final f = falla;
    if (f != null) {
      falla = null;
      return Future.error(f);
    }
    return Completer<SesionCliente>().future;
  }

  @override
  Future<SesionCliente?> sesionActual() async => null;

  @override
  Future<bool> onboardingVisto() async => true;

  @override
  Future<void> marcarOnboardingVisto() async {}

  @override
  Future<SesionCliente> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) => Completer<SesionCliente>().future;

  @override
  Future<void> cerrarSesion() async {}
}

/// Versiones legales que fallan mientras [motivo] no sea `null`.
class _LegalFalla implements LegalRepositorio {
  _LegalFalla(this.motivo);

  MotivoFalloLegal? motivo;

  @override
  Future<VersionesLegales> vigentes() async {
    final m = motivo;
    if (m != null) throw LegalExcepcion(m);
    return LegalDemo.vigentesDemo;
  }
}

class _AccesoOperador implements proveedor.AccesoProveedorRepositorio {
  final enviados = <proveedor.DatosPersona>[];

  @override
  Future<proveedor.SesionProveedor?> sesionActual() async => null;

  @override
  Future<proveedor.SesionProveedor> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) => Completer<proveedor.SesionProveedor>().future;

  @override
  Future<void> registrar(proveedor.DatosPersona datos) async {
    enviados.add(datos);
  }

  @override
  Future<void> cerrarSesion() async {}
}

class _Drones implements proveedor.RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(proveedor.DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, proveedor.FotoDronLista foto) async {}
}

class _Galeria implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => null;

  @override
  Future<Uint8List?> tomarSelfie() async => null;

  @override
  Future<Uint8List?> elegirDeGaleria() async => base64Decode(_pngDeUnPixel);
}

/// Un PNG válido de 1×1 para las fotos del dron.
const _pngDeUnPixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

class _SinComprimir implements CompresorEvidencia {
  @override
  Future<Uint8List> comprimir(Uint8List bytes) async => bytes;
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  required Flavor flavor,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = _grande,
  bool verificar = true,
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
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: CuentaSeguridadDemo(),
        child: pantalla,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  // El registro empieza por el celular (ADR 0071): se pasa ese paso con el
  // repositorio demo para llegar a los datos.
  if (verificar) await verificarCelularEnRegistro(tester);
}

Future<void> _golden(WidgetTester tester, String nombre) async {
  if (!_conGoldens) return;
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$nombre.png'),
  );
}

Widget _registroCliente(AccesoRepositorio acceso, LegalRepositorio legal) =>
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AccesoRepositorio>.value(value: acceso),
        RepositoryProvider<LegalRepositorio>.value(value: legal),
      ],
      child: RegistroClientePantalla(alEntrar: (_) {}, alVolver: () {}),
    );

/// Lleva [objetivo] a la vista y lo toca. Antes deja que el campo recién
/// escrito termine de mostrar su cursor (si no, vuelve a desplazar la
/// página hacia él).
Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.ensureVisible(objetivo);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(objetivo);
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _escribir(WidgetTester tester, String etiqueta, String v) async {
  final campo = find.bySemanticsLabel(etiqueta);
  await tester.ensureVisible(campo);
  await tester.enterText(campo, v);
}

/// Llena el paso «Tus datos» y, salvo [continuar] falso, pasa al paso
/// «Empresa», donde están el bloque legal y «Crear cuenta».
Future<void> _llenarCliente(
  WidgetTester tester, {
  bool continuar = true,
}) async {
  await _escribir(tester, 'Nombre completo', 'Juana Rojas Paz');
  await _escribir(tester, 'Usuario', 'juana.rojas');
  await _escribir(tester, 'Contraseña', 'abcd');
  await _escribir(tester, 'Correo de respaldo', 'juana.rojas@correo.bo');
  if (continuar) {
    await _tocar(tester, find.byKey(const Key('registro-continuar')));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

bool _marcada(WidgetTester tester, String clave) => tester
    .widget<Checkbox>(
      find.descendant(
        of: find.byKey(Key(clave)),
        matching: find.byType(Checkbox),
      ),
    )
    .value!;

const _faltaMayor = 'Para usar AgroYa debes ser mayor de 18 años.';
const _faltaLegal =
    'Acepta los Términos y la Política de privacidad para crear tu cuenta.';
const _cambiaron = 'Los términos cambiaron, revísalos y acéptalos de nuevo.';
const _sinRed =
    'Necesitas conexión para registrarte. Revisa tu señal y vuelve a '
    'intentarlo.';

void main() {
  // Sin navegador en las pruebas: el documento cae a la hoja con «Copiar».
  abridorDeEnlaces = (_) async => false;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  group('registro del cliente', () {
    testWidgets('las dos casillas son obligatorias y se envían las versiones '
        'vigentes con el correo', (tester) async {
      final acceso = _AccesoCliente();
      await _montar(
        tester,
        _registroCliente(acceso, LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      expect(find.text(_faltaMayor), findsOneWidget);
      expect(find.text(_faltaLegal), findsOneWidget);
      expect(acceso.enviados, isEmpty);

      await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      expect(find.text(_faltaMayor), findsNothing);
      expect(find.text(_faltaLegal), findsOneWidget);
      expect(acceso.enviados, isEmpty);

      await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      final datos = acceso.enviados.single;
      expect(datos.correo, 'juana.rojas@correo.bo');
      expect(datos.aceptacion.terminosVersion, '2026-3');
      expect(datos.aceptacion.privacidadVersion, '2026-3');
    });

    testWidgets('«atrás» vuelve al paso 1 conservando lo escrito', (
      tester,
    ) async {
      final acceso = _AccesoCliente();
      await _montar(
        tester,
        _registroCliente(acceso, LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      expect(find.text('1 de 2'), findsNothing);
      expect(find.text('2 de 2'), findsOneWidget);
      await _tocar(tester, find.byKey(const Key('registro-cliente-atras')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1 de 2'), findsOneWidget);
      expect(find.text('Juana Rojas Paz'), findsOneWidget);
      expect(find.text('juana.rojas@correo.bo'), findsOneWidget);
      expect(acceso.enviados, isEmpty);
    });

    testWidgets('un correo sin formato se marca junto al campo', (
      tester,
    ) async {
      final acceso = _AccesoCliente();
      await _montar(
        tester,
        _registroCliente(acceso, LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester, continuar: false);
      await _escribir(tester, 'Correo de respaldo', 'juana.rojas');
      await _tocar(tester, find.byKey(const Key('registro-continuar')));
      // «Continuar» con un campo inválido no avanza y marca el campo.
      expect(
        find.text('Revisa el correo. Ejemplo: ana.roca@correo.bo'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('registro-crear')), findsNothing);
      expect(acceso.enviados, isEmpty);
    });

    testWidgets('versión desactualizada: avisa, desmarca la aceptación y '
        'envía las nuevas', (tester) async {
      final acceso = _AccesoCliente(
        falla: const VersionLegalDesactualizada(LegalDemo.vigentesNuevasDemo),
      );
      await _montar(
        tester,
        _registroCliente(acceso, LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
      await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(_cambiaron), findsOneWidget);
      expect(_marcada(tester, 'registro-acepta-legal'), isFalse);
      expect(_marcada(tester, 'registro-mayor-de-edad'), isTrue);
      expect(find.text(_faltaLegal), findsNothing);
      await tester.ensureVisible(find.text(_cambiaron));
      await tester.pump(const Duration(seconds: 1));
      await _golden(tester, 'registro_legal_cambiaron_cliente_claro_412x915');

      // La hoja de los términos ya muestra la versión nueva.
      await _tocar(tester, find.byKey(const Key('registro-leer-terminos')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Versión 2026-4'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 400));

      await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
      expect(find.text(_cambiaron), findsNothing);
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      expect(acceso.enviados, hasLength(2));
      expect(acceso.enviados.last.aceptacion.terminosVersion, '2026-4');
    });

    testWidgets('un 422 de la mayoría de edad va junto a su casilla', (
      tester,
    ) async {
      final acceso = _AccesoCliente(
        falla: const AccesoExcepcion(
          MotivoFalloAcceso.validacion,
          porCampo: {
            CampoAcceso.mayorDeEdad:
                'Para usar la app debes ser mayor de 18 años.',
            CampoAcceso.correo: 'Ese correo ya tiene una cuenta.',
          },
        ),
      );
      await _montar(
        tester,
        _registroCliente(acceso, LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
      await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      await tester.pump(const Duration(milliseconds: 100));
      // El error del correo devuelve al paso 1 y se muestra en su campo.
      expect(find.text('Ese correo ya tiene una cuenta.'), findsOneWidget);
      expect(find.byKey(const Key('registro-crear')), findsNothing);
      await _tocar(tester, find.byKey(const Key('registro-continuar')));
      expect(
        find.text('Para usar la app debes ser mayor de 18 años.'),
        findsOneWidget,
      );
    });

    testWidgets('sin red no se puede registrar y «Reintentar» carga', (
      tester,
    ) async {
      final legal = _LegalFalla(MotivoFalloLegal.sinConexion);
      final acceso = _AccesoCliente();
      await _montar(
        tester,
        _registroCliente(acceso, legal),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      expect(find.text(_sinRed), findsOneWidget);
      expect(find.byKey(const Key('registro-acepta-legal')), findsNothing);
      await _tocar(tester, find.byKey(const Key('registro-crear')));
      expect(acceso.enviados, isEmpty);
      await tester.ensureVisible(find.text(_sinRed));
      await tester.pump();
      await _golden(tester, 'registro_legal_sin_red_cliente_claro_412x915');

      legal.motivo = null;
      await _tocar(tester, find.byKey(const Key('registro-legal-reintentar')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(_sinRed), findsNothing);
      expect(find.byKey(const Key('registro-acepta-legal')), findsOneWidget);
    });

    testWidgets('un error al cargar dice qué hacer', (tester) async {
      await _montar(
        tester,
        _registroCliente(
          _AccesoCliente(),
          _LegalFalla(MotivoFalloLegal.desconocido),
        ),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      expect(
        find.text(
          'No pudimos cargar los términos y la política de privacidad. '
          'Vuelve a intentarlo.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('registro-legal-reintentar')),
        findsOneWidget,
      );
    });

    testWidgets('cada documento abre una hoja con su dirección copiable', (
      tester,
    ) async {
      String? copiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (llamada) async {
          if (llamada.method == 'Clipboard.setData') {
            copiado = (llamada.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _montar(
        tester,
        _registroCliente(_AccesoCliente(), LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      await _tocar(tester, find.byKey(const Key('registro-leer-privacidad')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Política de privacidad'), findsOneWidget);
      expect(
        find.text('Versión 2026-3 · vigente desde el 30/11/2026'),
        findsOneWidget,
      );
      expect(
        find.text('https://drones.agrocom.com.bo/privacidad'),
        findsOneWidget,
      );
      await _golden(tester, 'registro_legal_hoja_cliente_claro_412x915');
      await tester.tap(find.byKey(const Key('registro-legal-copiar')));
      await tester.pump();
      expect(copiado, 'https://drones.agrocom.com.bo/privacidad');
      expect(find.text('Dirección copiada'), findsOneWidget);
    });

    testWidgets('las casillas miden 48 dp de alto en el cliente', (
      tester,
    ) async {
      await _montar(
        tester,
        _registroCliente(_AccesoCliente(), LegalDemo()),
        flavor: Flavor.cliente,
      );
      await _llenarCliente(tester);
      for (final clave in ['registro-mayor-de-edad', 'registro-acepta-legal']) {
        final alto = tester
            .getSize(
              find.descendant(
                of: find.byKey(Key(clave)),
                matching: find.byType(InkWell),
              ),
            )
            .height;
        expect(alto, greaterThanOrEqualTo(48));
      }
    });

    for (final (modo, nombre) in [
      (ModoVisualCampo.claro, 'claro'),
      (ModoVisualCampo.oscuro, 'oscuro'),
    ]) {
      for (final tamano in [_chico, _grande]) {
        final t = '${tamano.width.toInt()}x${tamano.height.toInt()}';
        testWidgets('golden del paso legal con faltantes, $nombre $t', (
          tester,
        ) async {
          await _montar(
            tester,
            _registroCliente(_AccesoCliente(), LegalDemo()),
            flavor: Flavor.cliente,
            modo: modo,
            tamano: tamano,
          );
          await _llenarCliente(tester);
          await _tocar(tester, find.byKey(const Key('registro-crear')));
          await tester.ensureVisible(
            find.byKey(const Key('registro-acepta-legal')),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await _golden(tester, 'registro_legal_cliente_${nombre}_$t');
        });
      }
    }
  });

  group('registro del operador', () {
    Widget registro(_AccesoOperador acceso) =>
        RepositoryProvider<LegalRepositorio>.value(
          value: LegalDemo(),
          child: BlocProvider(
            create: (_) => RegistroCubit(
              acceso: acceso,
              drones: _Drones(),
              selector: _Galeria(),
              compresor: _SinComprimir(),
              l10n: AppLocalizationsEs(),
            ),
            child: RegistroProveedorPantalla(alTerminar: () {}),
          ),
        );

    Future<void> hastaElFinalDeDatos(WidgetTester tester) async {
      Future<void> fecha(String etiqueta) async {
        final campo = find
            .ancestor(of: find.text(etiqueta), matching: find.byType(InkWell))
            .first;
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(campo);
        await tester.pump(const Duration(milliseconds: 50));
        // El campo va bajo `IgnorePointer`: abre el calendario la fila.
        tester.widget<InkWell>(campo).onTap!();
        await tester.pump(const Duration(milliseconds: 300));
        final dialogo = find.byType(DatePickerDialog);
        expect(dialogo, findsOneWidget);
        // El último botón del calendario confirma la fecha propuesta.
        await tester.tap(
          find.descendant(of: dialogo, matching: find.byType(TextButton)).last,
        );
        await tester.pump(const Duration(milliseconds: 300));
      }

      await _escribir(tester, 'Nombres', 'Mario');
      await _escribir(tester, 'Apellidos', 'Vaca Suárez');
      await _escribir(tester, 'Carnet de identidad', '9954321 SC');
      await fecha('Fecha de nacimiento');
      await _escribir(tester, 'Usuario', 'mario.vaca');
      await _escribir(tester, 'Contraseña', 'abcd');
      await _escribir(tester, 'Correo de respaldo', 'mario.vaca@correo.bo');
    }

    testWidgets('el correo de respaldo es obligatorio en el primer paso', (
      tester,
    ) async {
      await _montar(
        tester,
        registro(_AccesoOperador()),
        flavor: Flavor.operador,
      );
      await _tocar(tester, find.text('Crear cuenta'));
      expect(find.text('Escribe un correo de respaldo.'), findsOneWidget);
      expect(find.text('1 de 3'), findsOneWidget);
    });

    testWidgets('en el paso 1 se ven las dos casillas y sin marcarlas no se '
        'registra; no pide licencia', (tester) async {
      final acceso = _AccesoOperador();
      await _montar(tester, registro(acceso), flavor: Flavor.operador);
      await hastaElFinalDeDatos(tester);
      expect(find.textContaining('licencia'), findsNothing);
      expect(find.text('Tu licencia'), findsNothing);
      expect(find.byKey(const Key('registro-mayor-de-edad')), findsOneWidget);
      expect(find.byKey(const Key('registro-acepta-legal')), findsOneWidget);
      await _tocar(tester, find.text('Crear cuenta'));
      expect(acceso.enviados, isEmpty);
      await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
      await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
      await _tocar(tester, find.text('Crear cuenta'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(acceso.enviados, hasLength(1));
    });

    for (final (modo, nombre) in [
      (ModoVisualCampo.claro, 'claro'),
      (ModoVisualCampo.oscuro, 'oscuro'),
    ]) {
      testWidgets('el primer paso pide las dos casillas antes de crear la '
          'cuenta, $nombre', (tester) async {
        final acceso = _AccesoOperador();
        await _montar(
          tester,
          registro(acceso),
          flavor: Flavor.operador,
          modo: modo,
        );
        await hastaElFinalDeDatos(tester);
        final crear = find.text('Crear cuenta');
        await _tocar(tester, crear);
        expect(find.text(_faltaMayor), findsOneWidget);
        expect(find.text(_faltaLegal), findsOneWidget);
        expect(acceso.enviados, isEmpty);
        // Selección compacta con área táctil de 56 dp (guantes).
        final alto = tester
            .getSize(
              find.descendant(
                of: find.byKey(const Key('registro-acepta-legal')),
                matching: find.byType(InkWell),
              ),
            )
            .height;
        expect(alto, greaterThanOrEqualTo(56));
        await tester.ensureVisible(
          find.byKey(const Key('registro-acepta-legal')),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _golden(tester, 'registro_legal_operador_${nombre}_412x915');

        await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
        await _tocar(tester, find.byKey(const Key('registro-acepta-legal')));
        await _tocar(tester, crear);
        await tester.pump(const Duration(milliseconds: 100));
        final datos = acceso.enviados.single;
        expect(datos.correo, 'mario.vaca@correo.bo');
        expect(datos.aceptacion.terminosVersion, '2026-3');
      });
    }
  });
}
