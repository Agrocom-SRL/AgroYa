// Recorrido de acceso del cliente de punta a punta, con la app real y
// repositorios demo sin latencia.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/splash_pantalla.dart';
import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../nucleo/marketplace/ayudas_prueba.dart';
import 'ayudas_registro_celular.dart';
import '../dobles_cliente.dart';

/// Acceso demo cuyo primer registro falla por falta de red.
class _FallaUnaVez extends AccesoDemoCliente {
  _FallaUnaVez(super.almacen)
    : super(
        latencia: Duration.zero,
        onboardingVisto: false,
        sesionIniciada: false,
      );

  int registros = 0;

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) {
    registros++;
    if (registros == 1) throw const RegistroSinConexion();
    return super.registrarConCelular(datos);
  }
}

Future<void> _abrir(
  WidgetTester tester, {
  bool primerUso = true,
  String? nota,
}) async {
  await tester.pumpWidget(
    AppCliente(
      dependencias: dependenciasDePrueba(
        primerUso: primerUso,
        notaAcceso: nota,
      ),
    ),
  );
}

Future<void> _saltarPresentacion(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('onboarding-saltar')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('la splash se ve al abrir y da paso a la presentación', (
    tester,
  ) async {
    prepararTelefono(tester);
    await _abrir(tester);
    expect(find.byType(SplashPantalla), findsOneWidget);
    expect(find.byType(LogoAgroYa), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(SplashPantalla), findsNothing);
    expect(find.text('Publica tu solicitud'), findsOneWidget);
  });

  testWidgets('con movimiento reducido la splash no espera la animación', (
    tester,
  ) async {
    prepararTelefono(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _abrir(tester);
    await tester.pump();
    await tester.pump();
    expect(find.byType(SplashPantalla), findsNothing);
    expect(find.text('Publica tu solicitud'), findsOneWidget);
  });

  testWidgets(
    'las portadas recorren tres pantallas y Comenzar abre el registro',
    (tester) async {
      prepararTelefono(tester);
      await _abrir(tester);
      await tester.pumpAndSettle();

      expect(find.text('Publica tu solicitud'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding-punto-1')));
      await tester.pumpAndSettle();
      expect(find.text('Negocia el precio'), findsOneWidget);

      // También se avanza y se retrocede deslizando.
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Pagas lo acordado'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Negocia el precio'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-continuar')));
      await tester.pumpAndSettle();
      // El registro empieza por el celular (ADR 0071).
      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
    },
  );

  group('registro a medias guardado (ADR 0045, nota 2026-12-15)', () {
    setUp(
      () => SharedPreferences.setMockInitialValues({
        PrerregistroStore.claveNombre: 'Ana',
        PrerregistroStore.claveApellido: 'Roca',
        PrerregistroStore.claveTelefono: 'ana@example.com',
      }),
    );

    Future<void> abrirConPrerregistro(WidgetTester tester) async {
      prepararTelefono(tester);
      await _abrir(tester);
      await _saltarPresentacion(tester);
    }

    testWidgets('pregunta si continúa en lugar de la entrada', (tester) async {
      await abrirConPrerregistro(tester);
      expect(
        find.text('¿Deseas continuar con el registro de Ana Roca?'),
        findsOneWidget,
      );
      expect(find.text('Ingresa con tu correo'), findsNothing);
    });

    testWidgets('Continuar va al correo guardado', (tester) async {
      await abrirConPrerregistro(tester);
      await tester.tap(find.byKey(const Key('retomar-registro-continuar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paso-celular-correo')), findsOneWidget);
      // Es el registro (con las casillas legales), no la entrada.
      expect(find.byKey(const Key('registro-mayor-de-edad')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('paso-celular-correo')),
          matching: find.text('ana@example.com'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Editar abre nombre y apellido guardados', (tester) async {
      await abrirConPrerregistro(tester);
      await tester.tap(find.byKey(const Key('retomar-registro-editar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paso-nombre-nombre')), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Roca'), findsOneWidget);
    });

    testWidgets('No soy yo borra lo guardado y muestra la entrada', (
      tester,
    ) async {
      await abrirConPrerregistro(tester);
      await tester.tap(find.byKey(const Key('retomar-registro-no-soy-yo')));
      await tester.pumpAndSettle();
      expect(find.text('Ingresa con tu correo'), findsOneWidget);
      expect(await const PrerregistroStore().leer(), isNull);
    });
  });

  testWidgets('sin registro a medias muestra la entrada', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await _saltarPresentacion(tester);
    expect(find.text('Ingresa con tu correo'), findsOneWidget);
    expect(find.byKey(const Key('retomar-registro-continuar')), findsNothing);
  });

  testWidgets('Ya tengo cuenta abre la entrada por correo', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-tengo-cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa con tu correo'), findsOneWidget);
    // Ya no hay ingreso con usuario y contraseña (ADR 0045, etapa 3).
    expect(find.bySemanticsLabel('Contraseña'), findsNothing);
  });

  testWidgets('entrar con el correo abre la sesión y entra al inicio', (
    tester,
  ) async {
    prepararTelefono(tester);
    await _abrir(tester, nota: 'Nota de entorno');
    await _saltarPresentacion(tester);
    await tester.enterText(
      find.byKey(const Key('paso-celular-correo')),
      'hugo@example.com',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('paso-celular-enviar')));
    await asentarRegistro(tester);
    await escribirCodigoRegistro(tester);
    await tester.pumpAndSettle();
    expect(find.text('Hola, Hugo'), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsOneWidget);
  });

  testWidgets('registrarse muestra la falla del servidor con salida y '
      'después entra con el nombre escrito', (tester) async {
    prepararTelefono(tester);
    final acceso = _FallaUnaVez(almacenFijo());
    await tester.pumpWidget(
      AppCliente(dependencias: dependenciasDePrueba(acceso: acceso)),
    );
    await _saltarPresentacion(tester);

    await tester.tap(find.byKey(const Key('entrada-crear-cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('¿Cómo te llamas?'), findsOneWidget);

    // Volver regresa a la entrada sin apilar rutas.
    await tester.tap(find.byKey(const Key('acceso-volver')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa con tu correo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entrada-crear-cuenta')));
    await tester.pumpAndSettle();

    await escribirNombreRegistro(tester);
    // Sin las casillas no se envía el código, aunque el correo y el celular
    // estén escritos.
    await tester.enterText(
      find.byKey(const Key('paso-celular-correo')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('registro-otro-celular')),
      '70000000',
    );
    await tester.enterText(
      find.byKey(const Key('registro-cedula')),
      '1234567 LP',
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('paso-celular-enviar')));
    await tester.tap(find.byKey(const Key('paso-celular-enviar')));
    await asentarRegistro(tester);
    expect(find.byKey(const Key('campo-codigo-celular')), findsNothing);
    await enviarCodigoRegistro(tester);
    await escribirCodigoRegistro(tester);

    // Falla del servidor: mensaje y «Reintentar»; nada entra.
    expect(find.textContaining('No hay conexión'), findsOneWidget);
    expect(find.text('Publicar solicitud'), findsNothing);
    await tester.tap(find.byKey(const Key('registro-celular-reintentar')));
    await asentarRegistro(tester);
    await tester.pumpAndSettle();
    // La cuenta nace con el celular ya verificado: entra directo.
    expect(find.text('Publicar solicitud'), findsOneWidget);
    expect((await acceso.sesionActual())?.nombre, 'Ana Roca');
    expect(acceso.registros, 2);
  });

  testWidgets('cerrar sesión desde Perfil vuelve al ingreso', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester, primerUso: false);
    await tester.pumpAndSettle();
    expect(find.text('Hola, Hugo'), findsOneWidget);

    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
    // «Cerrar sesión» vive al pie del perfil, no en el menú ⋮.
    final salir = find.byKey(const Key('perfil-cerrar-sesion'));
    await tester.scrollUntilVisible(
      salir,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(salir);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('perfil-confirmar-salida')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa con tu correo'), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsNothing);
  });

  testWidgets('si no se puede leer la sesión guardada hay salida', (
    tester,
  ) async {
    prepararTelefono(tester);
    await tester.pumpWidget(
      AppCliente(dependencias: dependenciasDePrueba(acceso: AccesoQueFalla())),
    );
    await tester.pumpAndSettle();
    expect(find.text('No pudimos abrir tu sesión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    // Sin sesión, la portada compartida con el operador (ADR 0047).
    await tester.tap(find.byKey(const Key('portada-cliente-entrar')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa con tu correo'), findsOneWidget);

    // Como en el operador, «atrás» desde la entrada vuelve a la portada.
    await tester.tap(find.byTooltip('Atrás').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('portada-cliente-entrar')), findsOneWidget);
  });

  testWidgets(
    'en iPad horizontal el formulario de ingreso no supera el ancho máximo y '
    'sigue mostrando la marca',
    (tester) async {
      prepararIpad(tester);
      await _abrir(tester);
      await _saltarPresentacion(tester);
      expect(find.text('Ingresa con tu correo'), findsOneWidget);
      expect(find.byType(EncabezadoDeMarca), findsOneWidget);
      final ancho = tester
          .getSize(find.byKey(const Key('paso-celular-correo')))
          .width;
      // La página limita el ancho; el paso del correo suma su propio margen.
      expect(
        ancho,
        lessThanOrEqualTo(
          PaginaAcceso.anchoFormulario +
              2 *
                  EspaciadoCampo.margenLateral(
                    tester.view.physicalSize.width /
                        tester.view.devicePixelRatio,
                  ),
        ),
      );
      final centro = tester.getCenter(
        find.byKey(const Key('paso-celular-correo')),
      );
      expect(
        centro.dx,
        closeTo(
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
          1,
        ),
      );
      // La acción vive en la onda inferior, dentro del mismo ancho máximo.
      final boton = tester.getRect(
        find.byKey(const Key('paso-celular-enviar')),
      );
      expect(boton.right, lessThanOrEqualTo(centro.dx + ancho / 2 + 1));
    },
  );

  testWidgets('los controles del acceso miden al menos 48 px', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await tester.pumpAndSettle();
    for (final clave in ['onboarding-saltar', 'onboarding-continuar']) {
      expect(
        tester.getSize(find.byKey(Key(clave))).height,
        greaterThanOrEqualTo(48),
        reason: clave,
      );
    }
    await tester.tap(find.byKey(const Key('onboarding-saltar')));
    await tester.pumpAndSettle();
    for (final clave in ['paso-celular-enviar', 'entrada-crear-cuenta']) {
      expect(
        tester.getSize(find.byKey(Key(clave))).height,
        greaterThanOrEqualTo(48),
        reason: clave,
      );
    }
  });
}
