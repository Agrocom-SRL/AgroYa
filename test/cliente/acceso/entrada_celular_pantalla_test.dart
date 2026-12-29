// Entrada del cliente solo con el correo (ADR 0045, etapa 3; ADR 0053): pide
// el correo, verifica el código y abre la sesión; sin cuenta sigue al nombre y
// crea la cuenta con el mismo token; una falla muestra su motivo.

import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_pantalla.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final _reloj = DateTime(2026, 12, 15, 9);
DateTime _ahora() => _reloj;

const _sesion = SesionCliente(nombre: 'Hugo Vaca', usuario: '');

class _Acceso implements AccesoCliente {
  EntradaConCelularResultado<SesionCliente> entrada =
      const EntradaConCelularAbierta(sesion: _sesion, falta: []);
  final tokensDeEntrada = <String>[];
  final registros = <DatosRegistroConCelular>[];

  @override
  Future<EntradaConCelularResultado<SesionCliente>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    tokensDeEntrada.add(token.valor);
    return entrada;
  }

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    registros.add(datos);
    return RegistroClienteResultado(
      sesion: SesionCliente(
        nombre: '${datos.nombre} ${datos.apellido}',
        usuario: '',
      ),
      siguiente: const [],
    );
  }

  @override
  noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Legal implements LegalRepositorio {
  @override
  Future<VersionesLegales> vigentes() async => LegalDemo.vigentesDemo;
}

class _Store implements PrerregistroStore {
  Prerregistro? valor;
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async => valor = Prerregistro(nombre: nombre, apellido: apellido);
  @override
  Future<Prerregistro?> leer() async => valor;
  @override
  Future<void> borrar() async => valor = null;
  @override
  Future<void> guardarTelefono(String telefono) async {
    final v = valor;
    if (v != null) {
      valor = Prerregistro(
        nombre: v.nombre,
        apellido: v.apellido,
        telefono: telefono,
      );
    }
  }
}

void main() {
  final l10n = AppLocalizationsEs();
  late _Acceso acceso;
  late _Store store;
  SesionCliente? entro;
  var crearCuenta = 0;

  setUp(() {
    acceso = _Acceso();
    store = _Store();
    entro = null;
    crearCuenta = 0;
  });

  Future<void> asentar(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> montar(
    WidgetTester tester, {
    String? nota,
    Size tamano = const Size(412, 915),
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ConfiguracionDeApp>.value(
            value: configuracionCliente,
          ),
          RepositoryProvider<LegalRepositorio>.value(value: _Legal()),
          RepositoryProvider<VerificacionCodigoRepositorio>.value(
            value: VerificacionCodigoDemo(ahora: _ahora),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: RegistroPantalla<SesionCliente>.entrada(
            acceso: acceso,
            alEntrar: (s) => entro = s,
            alCrearCuenta: () => crearCuenta++,
            nota: nota,
            prerregistro: store,
            ahora: _ahora,
          ),
        ),
      ),
    );
    await asentar(tester);
  }

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await asentar(tester);
  }

  Future<void> verificar(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('paso-celular-correo')),
      'ana@example.com',
    );
    await tester.pump();
    await tocar(tester, find.byKey(const Key('paso-celular-enviar')));
    await tester.enterText(
      find.byKey(const Key('campo-codigo-celular')),
      VerificacionCodigoDemo.codigoValido,
    );
    await asentar(tester);
  }

  Future<void> cerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }

  testWidgets('empieza por el correo, sin usuario ni contraseña', (
    tester,
  ) async {
    await montar(tester, nota: l10n.accesoSesionVencioEntraNuevo);
    expect(find.text(l10n.entradaCelularTitulo), findsOneWidget);
    expect(find.text(l10n.accesoSesionVencioEntraNuevo), findsOneWidget);
    expect(find.byKey(const Key('paso-celular-correo')), findsOneWidget);
    expect(find.textContaining('ontraseña'), findsNothing);
    // La entrada no pide las casillas legales: son del registro.
    expect(find.byKey(const Key('registro-mayor-de-edad')), findsNothing);
    await tocar(tester, find.byKey(const Key('entrada-crear-cuenta')));
    expect(crearCuenta, 1);
    await cerrar(tester);
  });

  testWidgets('el campo del correo conserva el foco al abrirse el teclado', (
    tester,
  ) async {
    await montar(tester);
    final campo = find.descendant(
      of: find.byKey(const Key('paso-celular-correo')),
      matching: find.byType(EditableText),
    );
    await tester.tap(campo);
    await tester.pump();
    expect(tester.widget<EditableText>(campo).focusNode.hasFocus, isTrue);
    // Aparece el teclado: la página cambia `viewInsets` y se reconstruye.
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(campo, findsOneWidget);
    expect(tester.widget<EditableText>(campo).focusNode.hasFocus, isTrue);
    await tester.enterText(campo, 'ana@example.com');
    await tester.pump();
    expect(find.text('ana@example.com'), findsOneWidget);
    await cerrar(tester);
  });

  testWidgets('con el código confirmado entra a su cuenta', (tester) async {
    await montar(tester);
    await verificar(tester);
    expect(acceso.tokensDeEntrada, hasLength(1));
    expect(entro, _sesion);
    expect(acceso.registros, isEmpty);
    await cerrar(tester);
  });

  testWidgets('sin cuenta pide el nombre y la crea con el mismo token', (
    tester,
  ) async {
    acceso.entrada = const EntradaConCelularSinCuenta();
    await montar(tester);
    await verificar(tester);
    expect(find.byKey(const Key('paso-nombre-nombre')), findsOneWidget);
    expect(entro, isNull);

    await tester.enterText(find.byKey(const Key('paso-nombre-nombre')), 'Ana');
    await tester.enterText(
      find.byKey(const Key('paso-nombre-apellido')),
      'Roca',
    );
    // El correo ya se verificó: el celular de contacto se pide junto al
    // nombre (ADR 0053).
    await tester.enterText(
      find.byKey(const Key('registro-otro-celular')),
      '70000000',
    );
    await tester.enterText(
      find.byKey(const Key('registro-cedula')),
      '1234567 LP',
    );
    await tester.pump();
    // Las casillas legales van en el mismo paso, antes de crear la cuenta.
    await tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
    await tocar(
      tester,
      find.descendant(
        of: find.byKey(const Key('registro-acepta-legal')),
        matching: find.byType(Checkbox),
      ),
    );
    await tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
    // No vuelve a pedir el correo.
    expect(find.byKey(const Key('paso-celular-correo')), findsNothing);

    expect(acceso.registros, hasLength(1));
    expect(acceso.registros.single.token.valor, acceso.tokensDeEntrada.single);
    expect(acceso.registros.single.nombre, 'Ana');
    expect(acceso.registros.single.telefono, '+59170000000');
    expect(entro?.nombre, 'Ana Roca');
    await cerrar(tester);
  });

  testWidgets('sin cuenta: el celular se ve sin desplazar en 360x640', (
    tester,
  ) async {
    acceso.entrada = const EntradaConCelularSinCuenta();
    await montar(tester, tamano: const Size(360, 640));
    await verificar(tester);
    final celular = find.byKey(const Key('registro-otro-celular'));
    expect(tester.getBottomLeft(celular).dy, lessThanOrEqualTo(640));
    expect(find.text(l10n.registroCelularEtiqueta), findsOneWidget);
    expect(find.text(l10n.registroCelularContactoAyuda), findsOneWidget);
    await cerrar(tester);
  });

  testWidgets('ingresar a una cuenta existente borra el registro a medias', (
    tester,
  ) async {
    store.valor = const Prerregistro(nombre: 'Ana', apellido: 'Roca');
    await montar(tester);
    await verificar(tester);
    expect(entro, isNotNull);
    expect(store.valor, isNull);
    await cerrar(tester);
  });

  testWidgets('sin cuenta muestra el nombre guardado para confirmarlo', (
    tester,
  ) async {
    store.valor = const Prerregistro(nombre: 'Ana', apellido: 'Roca');
    acceso.entrada = const EntradaConCelularSinCuenta();
    await montar(tester);
    await verificar(tester);
    final nombre = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('paso-nombre-nombre')),
        matching: find.byType(TextField),
      ),
    );
    expect(nombre.controller?.text, 'Ana');
    await tester.enterText(
      find.byKey(const Key('registro-otro-celular')),
      '70000000',
    );
    await tester.enterText(
      find.byKey(const Key('registro-cedula')),
      '1234567 LP',
    );
    await tester.pump();
    await tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
    await tocar(
      tester,
      find.descendant(
        of: find.byKey(const Key('registro-acepta-legal')),
        matching: find.byType(Checkbox),
      ),
    );
    await tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
    expect(acceso.registros.single.nombre, 'Ana');
    expect(acceso.registros.single.token.valor, acceso.tokensDeEntrada.single);
    expect(store.valor, isNull);
    await cerrar(tester);
  });

  testWidgets('una cuenta deshabilitada se explica y no entra', (tester) async {
    acceso.entrada = const EntradaConCelularFallida(
      MotivoFallaEntradaConCelular.cuentaDeshabilitada,
    );
    await montar(tester);
    await verificar(tester);
    expect(find.text(l10n.entradaCelularCuentaDeshabilitada), findsOneWidget);
    expect(find.byKey(const Key('registro-celular-reintentar')), findsNothing);
    expect(entro, isNull);
    await cerrar(tester);
  });

  testWidgets('un token vencido vuelve a pedir el correo', (tester) async {
    acceso.entrada = const EntradaConCelularFallida(
      MotivoFallaEntradaConCelular.tokenInvalido,
    );
    await montar(tester);
    await verificar(tester);
    expect(find.text(l10n.entradaCelularTokenInvalido), findsOneWidget);
    expect(find.byKey(const Key('paso-celular-correo')), findsOneWidget);
    await cerrar(tester);
  });
}
