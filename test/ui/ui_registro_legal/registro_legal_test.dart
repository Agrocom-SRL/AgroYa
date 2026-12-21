// El paso legal del registro en las dos apps (agroya-web #414): correo de
// respaldo, «Soy mayor de 18 años» y «Acepto los Términos y la Política de
// privacidad» obligatorias, la carga de las versiones vigentes con su error y
// su falta de red, el `422 version_legal_desactualizada` y la hoja de cada
// documento. Goldens del bloque en claro y oscuro, cliente y operador.
//
// Regenerar: flutter test --update-goldens test/ui/ui_registro_legal
// Los goldens solo se comparan en macOS.

import 'dart:io' show Platform;

import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/bloque_legal_registro.dart'
    show abridorDeEnlaces;
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    as proveedor;
import 'package:agroya/nucleo/auth/registro/presentation/registro_pantalla.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/operador/acceso/presentation/contenido_acceso_operador.dart';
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
    // El registro común (ADR 0060, fase 1c): las casillas van en el primer
    // paso, junto al nombre, antes de pedir el contacto.
    Widget registro(_AccesoOperador acceso) => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ConfiguracionDeApp>.value(
          value: configuracionOperador,
        ),
        RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
      ],
      child: RegistroPantalla<proveedor.SesionProveedor>(
        acceso: acceso,
        alEntrar: (_) {},
        alVolver: () {},
        prerregistro: _SinPrerregistro(),
      ),
    );

    Future<void> escribirNombre(WidgetTester tester) async {
      await tester.enterText(
        find.byKey(const Key('paso-nombre-nombre')),
        'Mario',
      );
      await tester.enterText(
        find.byKey(const Key('paso-nombre-apellido')),
        'Vaca Suárez',
      );
      await tester.pump();
    }

    for (final (modo, nombre) in [
      (ModoVisualCampo.claro, 'claro'),
      (ModoVisualCampo.oscuro, 'oscuro'),
    ]) {
      testWidgets('el primer paso pide las dos casillas antes del contacto y '
          'no pide licencia, $nombre', (tester) async {
        final acceso = _AccesoOperador();
        await _montar(
          tester,
          registro(acceso),
          flavor: Flavor.operador,
          modo: modo,
          verificar: false,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await escribirNombre(tester);
        expect(find.textContaining('licencia'), findsNothing);
        final continuar = find.byKey(const Key('paso-nombre-continuar'));
        await _tocar(tester, continuar);
        expect(find.text(_faltaMayor), findsOneWidget);
        expect(find.text(_faltaLegal), findsOneWidget);
        expect(find.byKey(const Key('paso-celular-enviar')), findsNothing);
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
        await _tocar(tester, continuar);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('paso-celular-enviar')), findsOneWidget);
        expect(acceso.enviados, isEmpty);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}

class _SinPrerregistro implements PrerregistroStore {
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async {}
  @override
  Future<Prerregistro?> leer() async => null;
  @override
  Future<void> borrar() async {}
  @override
  Future<void> guardarTelefono(String telefono) async {}
}
