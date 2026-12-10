// Pantallas de seguridad de la cuenta (cliente y operador): recuperar acceso,
// verificar teléfono, ajustes, eliminar la cuenta, cuenta en eliminación y
// «Ya tienes una cuenta». Con el repositorio en memoria (código 000000).

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/eliminar_cuenta_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificar_telefono_hoja.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// «Eliminar mi cuenta» es una lista larga y perezosa: en un teléfono de 915
/// de alto el botón queda fuera de lo construido; con más alto se arma entera.
const _tamanoLargo = Size(412, 1800);

Future<void> _montar(
  WidgetTester tester,
  Widget home,
  CuentaSeguridadRepositorio repo, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = const Size(412, 915),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: repo,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
}

/// Deja pasar cargas y animaciones cortas sin `pumpAndSettle` (el esqueleto
/// y la cuenta regresiva programan cuadros sin fin).
Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(TextFormField),
);

Future<void> _tocar(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await _asentar(tester);
}

void main() {
  group('Recuperar acceso', () {
    testWidgets('valida el identificador, ofrece otro canal si uno cae y '
        'devuelve el usuario al terminar', (tester) async {
      final repo = CuentaSeguridadDemo(canalesCaidos: {CanalCodigo.whatsapp});
      String? usuario;
      await _montar(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const Key('abrir'),
              onPressed: () async => usuario = await abrirRecuperarAcceso(
                context,
                app: AppCuenta.cliente,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
        repo,
      );
      await _tocar(tester, find.byKey(const Key('abrir')));

      // Sin identificador no se envía nada.
      await _tocar(tester, find.byKey(const Key('canal-sms')));
      expect(
        find.text('Escribe tu usuario, teléfono o correo'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('campo-codigo')), findsNothing);

      await tester.enterText(_campo('recuperar-identificador'), 'rosa');
      await _tocar(tester, find.byKey(const Key('canal-whatsapp')));
      // El canal caído se explica sin culpar a la persona y se ofrece otro.
      expect(
        find.textContaining('WhatsApp no está disponible por ahora'),
        findsOneWidget,
      );
      // Las alternativas siguen el orden que ofrece el servidor.
      expect(find.textContaining('por Correo o SMS'), findsOneWidget);
      expect(find.byKey(const Key('campo-codigo')), findsNothing);

      await _tocar(tester, find.byKey(const Key('canal-correo')));
      expect(find.byKey(const Key('campo-codigo')), findsOneWidget);
      // La recuperación nunca confirma si la cuenta existe.
      expect(
        find.textContaining('Si existe una cuenta con esos datos'),
        findsOneWidget,
      );

      // Código malo: falla clara y se puede reintentar.
      await tester.enterText(_campo('campo-codigo'), '111111');
      await tester.enterText(_campo('campo-contrasena-nueva'), 'abcd');
      await _tocar(tester, find.byKey(const Key('confirmar-codigo')));
      expect(find.textContaining('no es válido o ya venció'), findsOneWidget);

      await tester.enterText(_campo('campo-codigo'), '000000');
      await _tocar(tester, find.byKey(const Key('confirmar-codigo')));
      expect(find.text('Cambiaste tu contraseña'), findsOneWidget);
      expect(find.textContaining('demo.usuario'), findsOneWidget);

      await _tocar(tester, find.byKey(const Key('recuperar-ir-al-ingreso')));
      expect(usuario, 'demo.usuario');
    });

    testWidgets('la contraseña nueva exige 4 caracteres y nada más', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo();
      await _montar(
        tester,
        const RecuperarAccesoPantalla(app: AppCuenta.proveedor),
        repo,
      );
      await tester.enterText(_campo('recuperar-identificador'), '70012345');
      await _tocar(tester, find.byKey(const Key('canal-sms')));
      await tester.enterText(_campo('campo-codigo'), '000000');
      await tester.enterText(_campo('campo-contrasena-nueva'), 'abc');
      await _tocar(tester, find.byKey(const Key('confirmar-codigo')));
      expect(find.text('Usa al menos 4 caracteres'), findsOneWidget);

      // Sin mayúsculas, números ni símbolos: vale.
      await tester.enterText(_campo('campo-contrasena-nueva'), 'abcd');
      await _tocar(tester, find.byKey(const Key('confirmar-codigo')));
      expect(find.text('Cambiaste tu contraseña'), findsOneWidget);
    });
  });

  group('Métodos de recuperación que ofrece el servidor', () {
    Future<void> abrir(
      WidgetTester tester,
      CuentaSeguridadDemo repo, {
      AppCuenta app = AppCuenta.cliente,
    }) async {
      await _montar(tester, RecuperarAccesoPantalla(app: app), repo);
      await _asentar(tester);
    }

    testWidgets('varios: dibuja solo los que llegan, en su orden', (
      tester,
    ) async {
      await abrir(
        tester,
        CuentaSeguridadDemo(
          metodosDeRecuperacionDemo: [CanalCodigo.correo, CanalCodigo.sms],
        ),
      );
      expect(find.byKey(const Key('canal-correo')), findsOneWidget);
      expect(find.byKey(const Key('canal-sms')), findsOneWidget);
      expect(find.byKey(const Key('canal-whatsapp')), findsNothing);
      expect(find.text('No disponible por ahora'), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('canal-correo'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('canal-sms'))).dy),
      );
    });

    testWidgets('uno solo: queda como única opción y un toque envía', (
      tester,
    ) async {
      await abrir(
        tester,
        CuentaSeguridadDemo(metodosDeRecuperacionDemo: [CanalCodigo.correo]),
        app: AppCuenta.proveedor,
      );
      expect(find.byKey(const Key('canal-correo')), findsOneWidget);
      expect(find.byKey(const Key('canal-sms')), findsNothing);
      expect(find.byKey(const Key('canal-whatsapp')), findsNothing);
      await tester.enterText(_campo('recuperar-identificador'), 'rosa');
      await _tocar(tester, find.byKey(const Key('canal-correo')));
      expect(find.byKey(const Key('campo-codigo')), findsOneWidget);
    });

    testWidgets('vacío: explica y ofrece Ayuda y soporte', (tester) async {
      await abrir(
        tester,
        CuentaSeguridadDemo(metodosDeRecuperacionDemo: const []),
      );
      expect(find.byKey(const Key('metodos-vacio')), findsOneWidget);
      expect(
        find.textContaining('Por ahora no podemos enviarte un código'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('canal-correo')), findsNothing);
      expect(find.byKey(const Key('metodos-soporte')), findsOneWidget);
      expect(find.text('Ayuda y soporte'), findsOneWidget);
    });

    testWidgets('error: avisa y reintenta hasta que llegan los métodos', (
      tester,
    ) async {
      final repo = _MetodosIntermitentes();
      await abrir(tester, repo);
      expect(find.byKey(const Key('metodos-falla')), findsOneWidget);
      expect(find.textContaining('Vuelve a intentarlo'), findsWidgets);
      expect(find.byKey(const Key('canal-correo')), findsNothing);
      repo.fallaMetodosAhora = null;
      await _tocar(tester, find.byKey(const Key('metodos-reintentar')));
      expect(find.byKey(const Key('metodos-falla')), findsNothing);
      expect(find.byKey(const Key('canal-correo')), findsOneWidget);
    });

    testWidgets('sin conexión: mensaje de red con reintento', (tester) async {
      await abrir(
        tester,
        CuentaSeguridadDemo(fallaMetodos: const CuentaSinConexion()),
      );
      expect(find.textContaining('No hay conexión'), findsOneWidget);
      expect(find.byKey(const Key('metodos-reintentar')), findsOneWidget);
      expect(find.byKey(const Key('canal-correo')), findsNothing);
    });

    testWidgets('la pantalla es igual en las dos apps', (tester) async {
      final repo = CuentaSeguridadDemo(
        metodosDeRecuperacionDemo: [CanalCodigo.correo],
      );
      await abrir(tester, repo);
      final cliente = find.byType(InkResponse).evaluate().length;
      await abrir(tester, repo, app: AppCuenta.proveedor);
      expect(find.byType(InkResponse).evaluate().length, cliente);
      expect(find.byKey(const Key('canal-correo')), findsOneWidget);
    });
  });

  group('Verificar teléfono y ajustes de seguridad', () {
    testWidgets('la hoja ofrece WhatsApp y SMS (no correo) y es opcional', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo();
      bool? resultado;
      await _montar(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const Key('abrir'),
              onPressed: () async =>
                  resultado = await mostrarVerificarTelefono(context),
              child: const Text('abrir'),
            ),
          ),
        ),
        repo,
      );
      await _tocar(tester, find.byKey(const Key('abrir')));
      expect(find.byKey(const Key('canal-whatsapp')), findsOneWidget);
      expect(find.byKey(const Key('canal-sms')), findsOneWidget);
      expect(find.byKey(const Key('canal-correo')), findsNothing);

      await _tocar(tester, find.byKey(const Key('verificar-mas-tarde')));
      expect(resultado, isFalse);
      expect(repo.telefonoVerificado, isFalse);
    });

    testWidgets('verificar desde Mi cuenta deja el teléfono confirmado', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo();
      await _montar(tester, const _MiCuentaYPrivacidad(), repo);
      await _asentar(tester);
      expect(
        find.text(
          'Confirma por WhatsApp que el número es tuyo. Toma menos de un '
          'minuto.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('perfil-contrasena')), findsOneWidget);
      expect(find.byKey(const Key('perfil-eliminar-cuenta')), findsOneWidget);

      await _tocar(tester, find.byKey(const Key('perfil-telefono')));
      // Verificación por WhatsApp (ADR 0071): la demo da el mensaje por
      // recibido tras dos consultas, cada 3 s.
      expect(find.text('Verifica tu celular'), findsOneWidget);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await _tocar(tester, find.byKey(const Key('verificacion-listo')));

      expect(repo.telefonoVerificado, isTrue);
      expect(find.text('Confirmaste que el número es tuyo'), findsOneWidget);
    });

    testWidgets('con el teléfono ya confirmado la fila es informativa', (
      tester,
    ) async {
      await _montar(
        tester,
        const _MiCuentaYPrivacidad(),
        CuentaSeguridadDemo(telefonoVerificado: true),
        modo: ModoVisualCampo.oscuro,
      );
      await _asentar(tester);
      expect(find.text('Confirmaste que el número es tuyo'), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(const Key('perfil-telefono'))),
        isNot(matchesSemantics(isButton: true)),
      );
    });
  });

  group('Eliminar mi cuenta', () {
    testWidgets('con algo pendiente explica el motivo y su salida, sin '
        'ofrecer eliminar', (tester) async {
      await _montar(
        tester,
        EliminarCuentaPantalla(alCerrarSesion: () {}),
        CuentaSeguridadDemo(
          impedimentos: const [
            ImpedimentoEliminacion.servicioEnCurso,
            ImpedimentoEliminacion.reclamoAbierto,
          ],
        ),
      );
      await _asentar(tester);
      expect(find.text('Todavía no puedes eliminar tu cuenta'), findsOneWidget);
      expect(
        find.byKey(const Key('impedimento-servicio_en_curso')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('impedimento-reclamo_abierto')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('eliminar-continuar')), findsNothing);
    });

    testWidgets('explica qué se borra y qué se conserva; contraseña '
        'incorrecta y luego correcta', (tester) async {
      var cerro = 0;
      await _montar(
        tester,
        EliminarCuentaPantalla(alCerrarSesion: () => cerro++),
        CuentaSeguridadDemo(),
        tamano: _tamanoLargo,
      );
      await _asentar(tester);
      expect(find.text('Qué se borra'), findsOneWidget);
      expect(find.text('Qué se conserva'), findsOneWidget);
      expect(
        find.textContaining('Tienes 7 días para arrepentirte'),
        findsOneWidget,
      );

      await _tocar(tester, find.byKey(const Key('eliminar-continuar')));
      // La confirmación va en una hoja, no en un diálogo.
      expect(find.text('Confirma con tu contraseña'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.enterText(_campo('eliminar-contrasena'), 'otra');
      await _tocar(tester, find.byKey(const Key('eliminar-confirmar')));
      expect(find.textContaining('no es la de tu cuenta'), findsOneWidget);

      await tester.enterText(_campo('eliminar-contrasena'), 'demo');
      await _tocar(tester, find.byKey(const Key('eliminar-confirmar')));
      expect(
        find.text('Tu cuenta quedó en espera de eliminación'),
        findsOneWidget,
      );
      expect(cerro, 0);
      await _tocar(tester, find.byKey(const Key('eliminar-entendido')));
      expect(cerro, 1);
    });

    testWidgets('quien olvidó la contraseña confirma con un código', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo();
      await _montar(
        tester,
        EliminarCuentaPantalla(alCerrarSesion: () {}),
        repo,
        tamano: _tamanoLargo,
      );
      await _asentar(tester);
      await _tocar(tester, find.byKey(const Key('eliminar-continuar')));
      await _tocar(tester, find.byKey(const Key('eliminar-usar-codigo')));
      await _tocar(tester, find.byKey(const Key('canal-correo')));
      await tester.enterText(_campo('campo-codigo'), '000000');
      await _tocar(tester, find.byKey(const Key('confirmar-codigo')));
      expect(
        find.text('Tu cuenta quedó en espera de eliminación'),
        findsOneWidget,
      );
      expect((await repo.consultarEliminacion()).enGracia, isTrue);
    });
  });

  group('Cuenta en eliminación', () {
    final t0 = DateTime.utc(2026, 11, 27, 12);

    testWidgets('muestra cuánto falta y «Conservar mi cuenta» la reactiva', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo(ahora: () => t0);
      await repo.eliminarCuenta(contrasena: 'demo');
      var conservada = 0;
      await _montar(
        tester,
        CuentaEnEliminacionPantalla(
          alConservada: () => conservada++,
          alCerrarSesion: () {},
          ahora: () => t0,
        ),
        repo,
      );
      await _asentar(tester);
      expect(find.text('Tu cuenta se está eliminando'), findsOneWidget);
      expect(find.textContaining('quedan 7 días'), findsOneWidget);

      await _tocar(tester, find.byKey(const Key('eliminacion-conservar')));
      expect(find.text('Conservamos tu cuenta'), findsOneWidget);
      expect((await repo.consultarEliminacion()).enGracia, isFalse);
      await _tocar(tester, find.byKey(const Key('conservada-listo')));
      expect(conservada, 1);
    });

    testWidgets('cerrar sesión sale sin tocar la cuenta', (tester) async {
      final repo = CuentaSeguridadDemo(ahora: () => t0);
      await repo.eliminarCuenta(contrasena: 'demo');
      var salio = 0;
      await _montar(
        tester,
        CuentaEnEliminacionPantalla(
          alConservada: () {},
          alCerrarSesion: () => salio++,
          ahora: () => t0,
        ),
        repo,
      );
      await _asentar(tester);
      await _tocar(tester, find.byKey(const Key('eliminacion-cerrar-sesion')));
      expect(salio, 1);
      expect((await repo.consultarEliminacion()).enGracia, isTrue);
    });
  });

  group('Ya tienes una cuenta', () {
    testWidgets('ofrece iniciar sesión o recuperar el acceso', (tester) async {
      var entrar = 0;
      var recuperar = 0;
      await _montar(
        tester,
        CuentaYaRegistradaPantalla(
          app: AppCuenta.proveedor,
          tipoCuenta: 'proveedor',
          alIniciarSesion: () => entrar++,
          alRecuperarAcceso: () => recuperar++,
        ),
        CuentaSeguridadDemo(),
        modo: ModoVisualCampo.oscuro,
        tamano: _tamanoLargo,
      );
      expect(find.text('Ya tienes una cuenta'), findsOneWidget);
      // Un proveedor con el alta a medias continúa donde quedó.
      expect(
        find.textContaining('continuarás donde lo dejaste'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('ya-registrada-iniciar-sesion')));
      await tester.tap(find.byKey(const Key('ya-registrada-recuperar')));
      expect((entrar, recuperar), (1, 1));
    });

    testWidgets('una cuenta de la otra app manda a la app correcta', (
      tester,
    ) async {
      await _montar(
        tester,
        CuentaYaRegistradaPantalla(
          app: AppCuenta.cliente,
          tipoCuenta: 'proveedor',
          alIniciarSesion: () {},
          alRecuperarAcceso: () {},
        ),
        CuentaSeguridadDemo(),
      );
      expect(find.textContaining('registrado como operador'), findsOneWidget);
      expect(
        find.byKey(const Key('ya-registrada-iniciar-sesion')),
        findsNothing,
      );
      expect(find.byKey(const Key('ya-registrada-volver')), findsOneWidget);
    });
  });
}

/// «Mi cuenta» y «Privacidad y datos» tal como los arma el perfil.
class _MiCuentaYPrivacidad extends StatelessWidget {
  const _MiCuentaYPrivacidad();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        ...SeccionesCuentaPerfil.filasMiCuenta(context),
        GrupoPrivacidadPerfil(alCerrarSesion: () {}),
      ],
    ),
  );
}

/// Los métodos fallan hasta que [fallaMetodosAhora] se vacía.
class _MetodosIntermitentes extends CuentaSeguridadDemo {
  CuentaFalla? fallaMetodosAhora = const CuentaErrorDesconocido();

  @override
  Future<List<CanalCodigo>> metodosDeRecuperacion() async {
    final falla = fallaMetodosAhora;
    if (falla != null) throw falla;
    return [CanalCodigo.correo];
  }
}
