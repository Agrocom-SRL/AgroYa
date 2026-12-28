// Las piezas visibles de reportar y bloquear: la hoja de reporte (motivo,
// detalle de 280, consentimiento obligatorio), el menú del chat, la pulsación
// larga del mensaje, el diálogo de bloqueo, el estado «Este chat está
// cerrado», el mensaje oculto y la lista «Usuarios bloqueados».

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/redactor_chat_campo.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_demo.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/moderacion/presentation/acciones_moderacion.dart';
import 'package:agroya/nucleo/moderacion/presentation/bloqueos_pantalla.dart';
import 'package:agroya/nucleo/moderacion/presentation/hoja_reportar.dart';
import 'package:agroya/nucleo/moderacion/presentation/moderacion_cubit.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget home, {
  ModeracionDemo? demo,
  Flavor flavor = Flavor.cliente,
}) {
  final repo = demo ?? ModeracionDemo(latencia: Duration.zero);
  return RepositoryProvider<ModeracionRepositorio>.value(
    value: repo,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: flavor,
      ),
      home: Scaffold(body: home),
    ),
  );
}

Future<void> _pantallaAlta(WidgetTester t) async {
  t.view.physicalSize = const Size(800, 1800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  group('hoja de reporte', () {
    Future<void> abrir(
      WidgetTester t,
      EnviarReporte enviar,
      void Function(bool) alCerrar,
    ) async {
      await _pantallaAlta(t);
      await t.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => alCerrar(
                await mostrarHojaReporte(
                  context,
                  titulo: 'Reportar este mensaje',
                  enviar: enviar,
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
    }

    VoidCallback? botonEnviar(WidgetTester t) => t
        .widget<FilledButton>(
          find.descendant(
            of: find.byKey(const ValueKey('reporte-enviar')),
            matching: find.byType(FilledButton),
          ),
        )
        .onPressed;

    testWidgets('enviar exige motivo y consentimiento', (t) async {
      var cerrada = false;
      await abrir(t, (m, d) async => ResultadoModeracion.ok, (_) {
        cerrada = true;
      });
      expect(find.text('Reportar este mensaje'), findsOneWidget);
      expect(
        find.text('Soporte podrá leer los mensajes reportados'),
        findsOneWidget,
      );
      expect(botonEnviar(t), isNull);

      await t.tap(find.byKey(const ValueKey('reporte-motivo-amenazas')));
      await t.pump();
      expect(botonEnviar(t), isNull, reason: 'falta el consentimiento');

      await t.tap(find.byKey(const ValueKey('reporte-consentimiento')));
      await t.pump();
      expect(botonEnviar(t), isNotNull);
      expect(cerrada, isFalse);
    });

    testWidgets('el detalle cuenta hasta 280 y no pasa de ahí', (t) async {
      await abrir(t, (m, d) async => ResultadoModeracion.ok, (_) {});
      expect(find.text('0/280'), findsOneWidget);
      await t.enterText(
        find.byKey(const ValueKey('reporte-detalle')),
        'a' * 400,
      );
      await t.pump();
      expect(find.text('280/280'), findsOneWidget);
    });

    testWidgets('envía motivo y detalle y se cierra con true', (t) async {
      MotivoReporte? motivo;
      String? detalle;
      bool? resultado;
      await abrir(t, (m, d) async {
        motivo = m;
        detalle = d;
        return ResultadoModeracion.ok;
      }, (r) => resultado = r);
      await t.tap(
        find.byKey(const ValueKey('reporte-motivo-estafa_o_pago_fuera')),
      );
      await t.enterText(
        find.byKey(const ValueKey('reporte-detalle')),
        'Pidió pagar por fuera',
      );
      await t.tap(find.byKey(const ValueKey('reporte-consentimiento')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('reporte-enviar')));
      await t.pumpAndSettle();
      expect(motivo, MotivoReporte.estafaOPagoFuera);
      expect(detalle, 'Pidió pagar por fuera');
      expect(resultado, isTrue);
      expect(find.byKey(const ValueKey('reporte-titulo')), findsNothing);
    });

    testWidgets('un rechazo se explica y deja reintentar', (t) async {
      var llamadas = 0;
      await abrir(t, (m, d) async {
        llamadas++;
        return llamadas == 1
            ? ResultadoModeracion.limite
            : ResultadoModeracion.ok;
      }, (_) {});
      await t.tap(find.byKey(const ValueKey('reporte-motivo-otro')));
      await t.tap(find.byKey(const ValueKey('reporte-consentimiento')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('reporte-enviar')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('reporte-error')), findsOneWidget);
      expect(find.textContaining('muchos intentos'), findsOneWidget);
      expect(botonEnviar(t), isNotNull);
      await t.tap(find.byKey(const ValueKey('reporte-enviar')));
      await t.pumpAndSettle();
      expect(llamadas, 2);
      expect(find.byKey(const ValueKey('reporte-titulo')), findsNothing);
    });

    testWidgets('sin conexión lo dice', (t) async {
      await abrir(t, (m, d) async => ResultadoModeracion.sinConexion, (_) {});
      await t.tap(find.byKey(const ValueKey('reporte-motivo-otro')));
      await t.tap(find.byKey(const ValueKey('reporte-consentimiento')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('reporte-enviar')));
      await t.pumpAndSettle();
      expect(find.textContaining('Sin conexión'), findsOneWidget);
    });
  });

  group('MensajeModerable', () {
    testWidgets('pulsación larga ofrece reportar', (t) async {
      var reportado = 0;
      await t.pumpWidget(
        _app(
          Center(
            child: MensajeModerable(
              puedeReportar: true,
              reportadoPorMi: false,
              alReportar: () => reportado++,
              child: const Text('hola ajeno'),
            ),
          ),
        ),
      );
      await t.longPress(find.text('hola ajeno'));
      await t.pumpAndSettle();
      expect(find.text('Reportar mensaje'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('mensaje-reportar')));
      await t.pumpAndSettle();
      expect(reportado, 1);
    });

    testWidgets('si no puede reportar, no ofrece nada', (t) async {
      await t.pumpWidget(
        _app(
          Center(
            child: MensajeModerable(
              puedeReportar: false,
              reportadoPorMi: false,
              alReportar: () {},
              child: const Text('mío'),
            ),
          ),
        ),
      );
      await t.longPress(find.text('mío'));
      await t.pumpAndSettle();
      expect(find.text('Reportar mensaje'), findsNothing);
    });

    testWidgets('reportado: «Ya reportaste este mensaje» y sin menú', (
      t,
    ) async {
      await t.pumpWidget(
        _app(
          Center(
            child: MensajeModerable(
              puedeReportar: true,
              reportadoPorMi: true,
              alReportar: () => fail('no debe reportar de nuevo'),
              child: const Text('ajeno'),
            ),
          ),
        ),
      );
      expect(find.text('Ya reportaste este mensaje'), findsOneWidget);
      await t.longPress(find.text('ajeno'));
      await t.pumpAndSettle();
      expect(find.text('Reportar mensaje'), findsNothing);
    });

    testWidgets('mensaje oculto: aviso atenuado de moderación', (t) async {
      await t.pumpWidget(_app(const MensajeOcultoChat(propio: false)));
      expect(find.text('Mensaje oculto por moderación.'), findsOneWidget);
      expect(find.byKey(const ValueKey('mensaje-oculto')), findsOneWidget);
    });
  });

  group('menú del chat', () {
    testWidgets('solo ofrece lo que el servidor permite', (t) async {
      await t.pumpWidget(
        _app(
          Center(
            child: MenuModeracionChat(
              puedeReportar: true,
              puedeBloquear: false,
              alReportar: () {},
              alBloquear: () {},
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('chat-menu-moderacion')));
      await t.pumpAndSettle();
      expect(find.text('Reportar conversación'), findsOneWidget);
      expect(find.text('Bloquear'), findsNothing);
    });

    testWidgets('sin acciones no ocupa lugar', (t) async {
      await t.pumpWidget(
        _app(
          Center(
            child: MenuModeracionChat(
              puedeReportar: false,
              puedeBloquear: false,
              alReportar: () {},
              alBloquear: () {},
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('chat-menu-moderacion')), findsNothing);
    });

    testWidgets('elegir Bloquear y confirmar bloquea y refresca', (t) async {
      final demo = ModeracionDemo(latencia: Duration.zero);
      var refrescos = 0;
      await t.pumpWidget(
        _app(
          demo: demo,
          BlocProvider(
            create: (c) => ModeracionChatCubit(demo, 31),
            child: Builder(
              builder: (context) => Center(
                child: MenuModeracionChat(
                  puedeReportar: true,
                  puedeBloquear: true,
                  alReportar: () {},
                  alBloquear: () => bloquearDesdeElChat(
                    context,
                    alRefrescar: () => refrescos++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('chat-menu-moderacion')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('chat-bloquear')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('bloquear-dialogo')), findsOneWidget);
      expect(
        find.textContaining('Se cierra este chat para los dos'),
        findsOneWidget,
      );
      expect(find.textContaining('trabajo en marcha sigue'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('bloquear-confirmar')));
      await t.pumpAndSettle();
      expect((await t.runAsync(demo.bloqueos))!.single.solicitudId, 31);
      expect(refrescos, 1);
      expect(find.text('Listo, bloqueaste a esta persona.'), findsOneWidget);
    });

    testWidgets('cancelar el diálogo no bloquea', (t) async {
      final demo = ModeracionDemo(latencia: Duration.zero);
      await t.pumpWidget(
        _app(
          demo: demo,
          BlocProvider(
            create: (c) => ModeracionChatCubit(demo, 31),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    bloquearDesdeElChat(context, alRefrescar: () {}),
                child: const Text('bloquear'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('bloquear'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(await t.runAsync(demo.bloqueos), isEmpty);
    });

    testWidgets('bloquear sin red avisa y no refresca', (t) async {
      final demo = ModeracionDemo(latencia: Duration.zero)..sinRed = true;
      var refrescos = 0;
      await t.pumpWidget(
        _app(
          demo: demo,
          BlocProvider(
            create: (c) => ModeracionChatCubit(demo, 31),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => bloquearDesdeElChat(
                  context,
                  alRefrescar: () => refrescos++,
                ),
                child: const Text('bloquear'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('bloquear'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('bloquear-confirmar')));
      await t.pumpAndSettle();
      expect(refrescos, 0);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
    });
  });

  group('estado cerrado del chat', () {
    Widget redactor({
      bool bloqueo = false,
      VoidCallback? alDesbloquear,
      VoidCallback? alReclamar,
    }) => _app(
      Column(
        children: [
          const Expanded(child: SizedBox()),
          RedactorChatCampo(
            campo: TextEditingController(),
            enviando: false,
            soloLectura: true,
            cerradoPorBloqueo: bloqueo,
            alDesbloquear: alDesbloquear,
            alReclamar: alReclamar,
            alEnviar: () {},
            alAdjuntar: () {},
          ),
        ],
      ),
    );

    testWidgets('por bloqueo dice «Este chat está cerrado»', (t) async {
      await t.pumpWidget(redactor(bloqueo: true));
      expect(find.text('Este chat está cerrado.'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-desbloquear')), findsNothing);
    });

    testWidgets('si el bloqueo es mío ofrece Desbloquear', (t) async {
      var n = 0;
      await t.pumpWidget(redactor(bloqueo: true, alDesbloquear: () => n++));
      await t.tap(find.byKey(const ValueKey('chat-desbloquear')));
      expect(n, 1);
    });

    testWidgets('el historial ofrece «Reclamar a soporte»', (t) async {
      var n = 0;
      await t.pumpWidget(redactor(alReclamar: () => n++));
      expect(find.text('Reclamar a soporte'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('chat-reclamar')));
      expect(n, 1);
    });

    testWidgets('cerrado por plazo conserva su texto', (t) async {
      await t.pumpWidget(redactor());
      expect(find.textContaining('quedó como historial'), findsOneWidget);
    });
  });

  group('Usuarios bloqueados', () {
    testWidgets('lista y desbloquea', (t) async {
      await _pantallaAlta(t);
      final demo = ModeracionDemo(latencia: Duration.zero);
      final b = (await t.runAsync(() => demo.bloquear(31)))!;
      await t.pumpWidget(_app(demo: demo, const BloqueosPantalla()));
      await t.pumpAndSettle();
      expect(find.text('Contraparte demo'), findsOneWidget);
      await t.tap(find.byKey(ValueKey('desbloquear-${b.id}')));
      await t.pumpAndSettle();
      expect(await t.runAsync(demo.bloqueos), isEmpty);
      expect(find.byKey(const ValueKey('bloqueos-vacio')), findsOneWidget);
    });

    testWidgets('vacío orienta', (t) async {
      await _pantallaAlta(t);
      await t.pumpWidget(_app(const BloqueosPantalla()));
      await t.pumpAndSettle();
      expect(find.text('No bloqueaste a nadie'), findsOneWidget);
      // Dice cómo se bloquea y que aquí se desbloquea.
      expect(find.textContaining('chat de un trabajo'), findsOneWidget);
      expect(find.textContaining('desbloquearla'), findsOneWidget);
    });

    testWidgets('sin red ofrece reintentar', (t) async {
      await _pantallaAlta(t);
      final demo = ModeracionDemo(latencia: Duration.zero)..sinRed = true;
      await t.pumpWidget(_app(demo: demo, const BloqueosPantalla()));
      await t.pumpAndSettle();
      expect(find.textContaining('señal'), findsWidgets);
      demo.sinRed = false;
      await t.tap(find.text('Reintentar ahora'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('bloqueos-vacio')), findsOneWidget);
    });

    testWidgets('Privacidad y datos lleva a la lista', (t) async {
      await _pantallaAlta(t);
      await t.pumpWidget(
        _app(const SingleChildScrollView(child: GrupoPrivacidadPerfil())),
      );
      await t.tap(find.byKey(const Key('perfil-usuarios-bloqueados')));
      await t.pumpAndSettle();
      expect(find.text('No bloqueaste a nadie'), findsOneWidget);
    });
  });
}
