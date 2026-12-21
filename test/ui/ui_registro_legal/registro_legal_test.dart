// El paso legal del registro en las dos apps (agroya-web #414): correo de
// respaldo, «Soy mayor de 18 años» y «Acepto los Términos y la Política de
// privacidad» obligatorias, la carga de las versiones vigentes con su error y
// su falta de red, el `422 version_legal_desactualizada` y la hoja de cada
// documento. Goldens del bloque en claro y oscuro, cliente y operador.
//
// Regenerar: flutter test --update-goldens test/ui/ui_registro_legal
// Los goldens solo se comparan en macOS.

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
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

const _grande = Size(412, 915);

final bool _conGoldens = Platform.isMacOS;

class _AccesoOperador implements proveedor.AccesoOperador {
  @override
  Future<bool> onboardingVisto() async => true;

  @override
  Future<void> marcarOnboardingVisto() async {}

  final enviados = <DatosRegistroConCelular>[];

  @override
  Future<proveedor.SesionProveedor?> sesionActual() async => null;

  @override
  Future<proveedor.RegistroProveedorResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    enviados.add(datos);
    return proveedor.RegistroProveedorResultado(
      sesion: proveedor.SesionProveedor(
        nombre: '${datos.nombre} ${datos.apellido}',
        usuario: '',
        rol: 'operador',
      ),
      siguiente: null,
    );
  }

  @override
  Future<EntradaConCelularResultado<proveedor.SesionProveedor>>
  entrarConCelular(TokenDeVerificacion token) => throw UnimplementedError();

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
      home: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<CuentaSeguridadRepositorio>.value(
            value: CuentaSeguridadDemo(),
          ),
          RepositoryProvider<VerificacionCodigoRepositorio>.value(
            value: VerificacionCodigoDemo(),
          ),
        ],
        child: pantalla,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  // El registro empieza por el correo (ADR 0071, 0053): se pasa ese paso con el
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

const _faltaMayor = 'Para usar AgroYa debes ser mayor de 18 años.';
const _faltaLegal =
    'Acepta los Términos y la Política de privacidad para crear tu cuenta.';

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
            child: RegistroProveedorPantalla(
              telefonoVerificado: 'mario@example.com',
              tokenDeVerificacion: 'tok-wa',
              alTerminar: () {},
            ),
          ),
        );

    Future<void> hastaElFinalDeDatos(WidgetTester tester) async {
      await _escribir(tester, 'Nombres', 'Mario');
      await _escribir(tester, 'Apellidos', 'Vaca Suárez');
      // El celular de contacto es obligatorio y no se verifica (ADR 0053).
      final celular = find.byKey(const Key('registro-otro-celular'));
      await tester.ensureVisible(celular);
      await tester.enterText(
        find.descendant(of: celular, matching: find.byType(EditableText)),
        '70012345',
      );
      // La cédula es obligatoria (ADR 0056).
      final cedula = find.byKey(const Key('registro-cedula'));
      await tester.ensureVisible(cedula);
      await tester.enterText(
        find.descendant(of: cedula, matching: find.byType(EditableText)),
        '1234567 LP',
      );
    }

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
      expect(acceso.enviados.single.cedula, '1234567 LP');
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
        expect(datos.token.valor, 'tok-wa');
        expect(datos.nombre, 'Mario');
        expect(datos.apellido, 'Vaca Suárez');
        expect(datos.telefono, '+59170012345');
        expect(datos.correo, isNull);
        expect(datos.aceptacion.terminosVersion, '2026-3');
      });
    }
  });
}
