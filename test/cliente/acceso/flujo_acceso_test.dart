// Recorrido de acceso del cliente de punta a punta, con la app real y
// repositorios demo sin latencia.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/presentation/splash_pantalla.dart';
import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/auth/cuenta/ayudas_verificacion.dart';
import '../../nucleo/marketplace/ayudas_prueba.dart';
import '../dobles_cliente.dart';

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
  testWidgets('la splash se ve al abrir y da paso a la presentación', (
    tester,
  ) async {
    prepararTelefono(tester);
    await _abrir(tester);
    expect(find.byType(SplashPantalla), findsOneWidget);
    expect(find.byType(LogoAgroYa), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(SplashPantalla), findsNothing);
    expect(find.text('Publica tu lote en el mapa'), findsOneWidget);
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
    expect(find.text('Publica tu lote en el mapa'), findsOneWidget);
  });

  testWidgets(
    'las portadas recorren tres pantallas y Comenzar abre el registro',
    (tester) async {
      prepararTelefono(tester);
      await _abrir(tester);
      await tester.pumpAndSettle();

      expect(find.text('Publica tu lote en el mapa'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding-punto-1')));
      await tester.pumpAndSettle();
      expect(find.text('Negocia hasta 5 rondas'), findsOneWidget);

      // También se avanza y se retrocede deslizando.
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Pagas lo que se fumigó'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Negocia hasta 5 rondas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-continuar')));
      await tester.pumpAndSettle();
      // El registro empieza por el celular (ADR 0071).
      expect(find.text('¿Cuál es tu celular?'), findsOneWidget);
    },
  );

  testWidgets('Ya tengo cuenta abre el ingreso', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-tengo-cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
  });

  testWidgets('ingresar valida en línea y entra al inicio', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester, nota: 'Nota de entorno');
    await _saltarPresentacion(tester);
    // El ingreso no muestra notas de entorno (servidor ni versión).
    expect(find.text('Nota de entorno'), findsNothing);

    await tester.tap(find.byKey(const Key('login-ingresar')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu usuario o teléfono'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);

    await tester.enterText(
      find.bySemanticsLabel('Usuario o celular'),
      'ana finca',
    );
    await tester.pumpAndSettle();
    // Al ingresar se acepta usuario o teléfono y decide el servidor: el
    // formato del usuario solo se exige al registrarse.
    expect(
      find.text('Usa de 3 a 40 letras, números, punto o guion'),
      findsNothing,
    );
    expect(find.text('Escribe tu usuario o teléfono'), findsNothing);

    await tester.enterText(
      find.bySemanticsLabel('Usuario o celular'),
      'ana.finca',
    );
    await tester.enterText(find.bySemanticsLabel('Contraseña'), 'segura123');
    await tester.tap(find.byKey(const Key('login-ingresar')));
    await tester.pumpAndSettle();

    expect(find.text('Hola, Hugo'), findsOneWidget);
    expect(find.byType(BarraInferiorCampo), findsOneWidget);
    expect(find.text('Ingresa a tu cuenta'), findsNothing);
  });

  testWidgets('un fallo de ingreso se explica y conserva lo escrito', (
    tester,
  ) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await _saltarPresentacion(tester);

    await tester.enterText(
      find.bySemanticsLabel('Usuario o celular'),
      'ana.finca',
    );
    await tester.enterText(
      find.bySemanticsLabel('Contraseña'),
      AccesoDemo.contrasenaIncorrecta,
    );
    await tester.tap(find.byKey(const Key('login-ingresar')));
    await tester.pumpAndSettle();
    expect(find.textContaining('no coinciden'), findsOneWidget);
    expect(find.text('ana.finca'), findsOneWidget);

    // Al corregir, el aviso se retira.
    await tester.enterText(
      find.bySemanticsLabel('Usuario o celular'),
      AccesoDemo.usuarioSinConexion,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('no coinciden'), findsNothing);

    await tester.enterText(find.bySemanticsLabel('Contraseña'), 'segura123');
    await tester.tap(find.byKey(const Key('login-ingresar')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(find.text(AccesoDemo.usuarioSinConexion), findsOneWidget);
  });

  testWidgets('registrarse muestra el error del servidor junto al campo y '
      'después entra con el nombre escrito', (tester) async {
    prepararTelefono(tester);
    await _abrir(tester);
    await _saltarPresentacion(tester);

    await tester.tap(find.byKey(const Key('login-crear-cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('¿Cuál es tu celular?'), findsOneWidget);

    // Volver regresa al ingreso sin apilar rutas.
    await tester.tap(find.byKey(const Key('verificacion-cerrar')));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-crear-cuenta')));
    await tester.pumpAndSettle();
    await verificarCelularEnRegistro(tester);

    await tester.enterText(
      find.bySemanticsLabel('Nombre completo'),
      'Ana Roca',
    );
    await tester.enterText(
      find.bySemanticsLabel('Usuario'),
      AccesoDemo.usuarioOcupado,
    );
    await tester.enterText(find.bySemanticsLabel('Contraseña'), 'abc');
    final continuar = find.byKey(const Key('registro-continuar'));
    await tester.ensureVisible(continuar);
    await tester.tap(continuar);
    await tester.pumpAndSettle();
    // «Continuar» con campos inválidos no avanza y los marca.
    expect(find.text('Usa al menos 4 caracteres'), findsOneWidget);
    expect(find.text('Escribe un correo de respaldo.'), findsOneWidget);
    expect(find.byKey(const Key('registro-crear')), findsNothing);

    await tester.enterText(find.bySemanticsLabel('Contraseña'), 'segura123');
    await tester.enterText(
      find.bySemanticsLabel('Correo de respaldo'),
      'ana.roca@correo.bo',
    );
    await tester.ensureVisible(continuar);
    await tester.tap(continuar);
    await tester.pumpAndSettle();

    // Sin las dos casillas no se envía nada.
    final crear = find.byKey(const Key('registro-crear'));
    await tester.ensureVisible(crear);
    await tester.tap(crear);
    await tester.pumpAndSettle();
    expect(
      find.text('Para usar AgroYa debes ser mayor de 18 años.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Acepta los Términos y la Política de privacidad para crear tu '
        'cuenta.',
      ),
      findsOneWidget,
    );

    for (final casilla in ['registro-mayor-de-edad', 'registro-acepta-legal']) {
      await tester.ensureVisible(find.byKey(Key(casilla)));
      await tester.tap(find.byKey(Key(casilla)));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(crear);
    await tester.tap(crear);
    await tester.pumpAndSettle();
    // El error del usuario devuelve al paso 1, junto a su campo.
    expect(find.text('Ese usuario ya existe. Elige otro'), findsOneWidget);
    expect(find.text('Ana Roca'), findsOneWidget);

    await tester.enterText(find.bySemanticsLabel('Usuario'), 'ana.finca');
    await tester.pumpAndSettle();
    expect(find.text('Ese usuario ya existe. Elige otro'), findsNothing);
    await tester.ensureVisible(continuar);
    await tester.tap(continuar);
    await tester.pumpAndSettle();
    await tester.ensureVisible(crear);
    await tester.tap(crear);
    await tester.pumpAndSettle();
    // La cuenta nace con el celular ya verificado: entra directo.
    expect(find.text('Hola, Ana'), findsOneWidget);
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
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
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
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
  });

  testWidgets(
    'en iPad horizontal el formulario de ingreso no supera el ancho máximo y '
    'sigue mostrando la marca',
    (tester) async {
      prepararIpad(tester);
      await _abrir(tester);
      await _saltarPresentacion(tester);
      expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
      expect(find.byType(EncabezadoDeMarca), findsOneWidget);
      final ancho = tester
          .getSize(find.byKey(const Key('login-usuario')))
          .width;
      expect(ancho, lessThanOrEqualTo(PaginaAcceso.anchoFormulario));
      final centro = tester.getCenter(find.byKey(const Key('login-usuario')));
      expect(
        centro.dx,
        closeTo(
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
          1,
        ),
      );
      // La acción vive en la onda inferior, dentro del mismo ancho máximo.
      final boton = tester.getRect(find.byKey(const Key('login-ingresar')));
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
    for (final clave in ['login-ingresar', 'login-crear-cuenta']) {
      expect(
        tester.getSize(find.byKey(Key(clave))).height,
        greaterThanOrEqualTo(48),
        reason: clave,
      );
    }
    expect(
      tester.getSize(find.bySemanticsLabel('Usuario o celular')).height,
      greaterThanOrEqualTo(48),
    );
  });
}
