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
    show BloqueLegalRegistro, abridorDeEnlaces;
import 'package:agroya/nucleo/legal/presentation/legal_cubit.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    as proveedor;
import 'package:agroya/nucleo/auth/registro/presentation/registro_pantalla.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/operador/acceso/presentation/contenido_acceso_operador.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  group('casilla con los documentos enlazados', () {
    const claveLegal = Key('registro-acepta-legal');
    const frase = 'Acepto los Términos y la Política de privacidad';

    final parrafo = find.descendant(
      of: find.byKey(claveLegal),
      matching: find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText(includeSemanticsLabels: false) == frase,
      ),
    );

    /// Toca el centro de [parte] dentro de la frase (por geometría: el texto
    /// suelto no tiene etiqueta propia y los buscadores de texto no lo ven).
    Future<void> tocarParte(WidgetTester tester, String parte) async {
      final render = tester.renderObject<RenderParagraph>(parrafo);
      final desde = frase.indexOf(parte);
      final caja = render
          .getBoxesForSelection(
            TextSelection(
              baseOffset: desde,
              extentOffset: desde + parte.length,
            ),
          )
          .first
          .toRect();
      await tester.tapAt(render.localToGlobal(caja.center));
      await tester.pumpAndSettle();
    }

    /// Los toques al bloque: cuántas veces cambió la casilla legal.
    Future<List<bool>> montarBloque(
      WidgetTester tester, {
      required Flavor flavor,
      Size tamano = _grande,
      double escala = 1,
    }) async {
      final cambios = <bool>[];
      final vigentes = await LegalDemo().vigentes();
      await _montar(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(escala)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(40),
                child: BloqueLegalRegistro(
                  estado: EstadoLegal(
                    fase: FaseLegal.lista,
                    vigentes: vigentes,
                  ),
                  mayorDeEdad: false,
                  aceptaLegal: false,
                  alCambiarMayorDeEdad: (_) {},
                  alCambiarAceptaLegal: cambios.add,
                  alReintentar: () {},
                ),
              ),
            ),
          ),
        ),
        flavor: flavor,
        tamano: tamano,
        verificar: false,
      );
      return cambios;
    }

    for (final flavor in Flavor.values) {
      testWidgets('un enlace abre su documento sin marcar la casilla y el '
          'resto de la fila la marca, ${flavor.name}', (tester) async {
        final cambios = await montarBloque(tester, flavor: flavor);
        for (final (enlace, titulo) in [
          ('Términos', 'Términos y condiciones'),
          ('Política de privacidad', 'Política de privacidad'),
        ]) {
          await tocarParte(tester, enlace);
          expect(find.byKey(const Key('registro-legal-url')), findsOneWidget);
          expect(find.text(titulo), findsOneWidget);
          expect(cambios, isEmpty);
          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await tester.pumpAndSettle();
        }
        await tocarParte(tester, 'Acepto los');
        expect(cambios, [true]);
      });

      testWidgets('el lector anuncia la casilla con su texto y cada enlace '
          'aparte, ${flavor.name}', (tester) async {
        final semantica = tester.ensureSemantics();
        await montarBloque(tester, flavor: flavor);
        final casilla = tester.getSemantics(find.byKey(claveLegal));
        expect(
          casilla,
          isSemantics(
            label: frase,
            hasCheckedState: true,
            isChecked: false,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        final enlaces = <String, String>{};
        final otros = <String>[];
        void recorrer(SemanticsNode nodo) {
          nodo.visitChildren((hijo) {
            final datos = hijo.getSemanticsData();
            if (datos.flagsCollection.isLink) {
              enlaces[datos.identifier] = datos.label;
              expect(datos.hasAction(SemanticsAction.tap), isTrue);
            } else if (datos.label.isNotEmpty) {
              otros.add(datos.label);
            }
            recorrer(hijo);
            return true;
          });
        }

        recorrer(casilla);
        expect(enlaces, {
          'registro-leer-terminos': 'Términos',
          'registro-leer-privacidad': 'Política de privacidad',
        });
        expect(otros, isEmpty);
        semantica.dispose();
      });

      testWidgets('a 360 y con el texto al 200 % no se desborda ni se corta, '
          '${flavor.name}', (tester) async {
        await montarBloque(
          tester,
          flavor: flavor,
          tamano: const Size(360, 640),
          escala: 2,
        );
        expect(tester.takeException(), isNull);
        final fila = tester.getRect(find.byKey(claveLegal));
        final texto = tester.getRect(parrafo);
        expect(fila.top, lessThanOrEqualTo(texto.top));
        expect(fila.bottom, greaterThanOrEqualTo(texto.bottom));
        expect(texto.right, lessThanOrEqualTo(fila.right));
      });
    }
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
        // El paso cabe entero: «Continuar» se ve sin desplazarse.
        expect(
          tester.getRect(find.byKey(const Key('paso-nombre-continuar'))).bottom,
          lessThanOrEqualTo(_grande.height),
        );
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
        await _tocar(
          tester,
          find.descendant(
            of: find.byKey(const Key('registro-acepta-legal')),
            matching: find.byType(Checkbox),
          ),
        );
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
