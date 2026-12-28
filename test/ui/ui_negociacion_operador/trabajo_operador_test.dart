// Trabajo del operador con el lenguaje visual del cliente (FASE 2 del
// rediseño): Mis ofertas, Servicio (lista y contrato), el chat y las notificaciones. Comportamiento
// nuevo y goldens en claro (el oscuro lo cubren `lote_y_acceso_test.dart` y
// `mapa_y_ofertas_test.dart`) a 360 y 412, y al 200 % a 360.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/nucleo/marketplace/ui/chip_estado_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agroya/nucleo/ui/componentes/cifras_tarjeta_campo.dart';
import 'package:agroya/nucleo/ui/componentes/ilustracion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

Aviso _aviso(int id, String tipo, String titulo, {bool leida = false}) => Aviso(
  id: id,
  tipo: tipo,
  titulo: titulo,
  recursoTipo: 'solicitud',
  recursoId: id,
  leida: leida,
  creadaEn: relojFijo().subtract(Duration(minutes: 5 * id)),
);

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Monta [pantalla] con el tema del operador en [modo] (claro por defecto).
  Future<void> montarEn(
    WidgetTester tester,
    Widget pantalla, {
    ModoVisualCampo modo = ModoVisualCampo.claro,
    Size tamano = telefonoGrande,
    double escala = 1.0,
    bool conScaffold = true,
    EntornoNegociacion? con,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: (con ?? entorno).dependencias.proveer(child: child!),
        ),
        home: conScaffold
            ? Scaffold(body: SafeArea(child: pantalla))
            : pantalla,
      ),
    );
    await esperar(tester);
  }

  final pantallas = <String, (Widget Function(), bool)>{
    'mis_ofertas': (() => const MisOfertasPantalla(), true),
    'servicios': (() => const ContratosPantalla(), true),
    'servicio': (
      () => ContratoPantalla(
        contrato: ContratosDemo(
          reloj: relojFijo,
        ).todos.firstWhere((c) => c.id == 10),
      ),
      false,
    ),
    'chat': (() => const ChatConClientePantalla(solicitudId: 10), false),
    'notificaciones': (() => const PreferenciasAvisosPantalla(), false),
    'bandeja': (
      () => BlocProvider(
        create: (_) => BandejaCubit(
          BandejaDemo([
            _aviso(
              1,
              'nueva_solicitud_abierta',
              'Nueva solicitud: 40 ha de soya',
            ),
            _aviso(2, 'mensaje_nuevo', 'El cliente te escribió'),
            _aviso(
              3,
              'oferta_recibida',
              'El cliente contraofertó',
              leida: true,
            ),
          ]),
        )..cargar(),
        child: BandejaAvisosPantalla(reloj: relojFijo),
      ),
      false,
    ),
    'detalle': (
      () => SolicitudAbiertaPantalla(
        solicitud: entorno.almacenNegociacion.solicitudes.firstWhere(
          (s) => s.id == 1,
        ),
        reloj: relojFijo,
      ),
      false,
    ),
  };

  group('Goldens del trabajo del operador en claro', () {
    for (final MapEntry(key: nombre, value: (pantalla, conScaffold))
        in pantallas.entries) {
      for (final (tamano, escala) in [
        (telefonoChico, 1.0),
        (telefonoGrande, 1.0),
        (telefonoChico, 2.0),
      ]) {
        testWidgets('$nombre en claro a ${sufijo(tamano, escala)}', (
          tester,
        ) async {
          await montarEn(
            tester,
            pantalla(),
            tamano: tamano,
            escala: escala,
            conScaffold: conScaffold,
          );
          expect(tester.takeException(), isNull);
          await decodificarImagenes(tester);
          await golden(
            tester,
            'trabajo_${nombre}_claro_${sufijo(tamano, escala)}',
          );
        });
      }
    }
  });

  group('Mis ofertas', () {
    testWidgets('cabecera verde con cuántas esperan tu respuesta', (
      tester,
    ) async {
      await montarEn(tester, const MisOfertasPantalla());
      expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
      expect(find.text('1 por responder'), findsOneWidget);
    });

    testWidgets('la cabecera lleva el pasto de Datos personales', (
      tester,
    ) async {
      await montarEn(tester, const MisOfertasPantalla());
      final cabecera = tester.widget<CabeceraVerdeCampo>(
        find.byType(CabeceraVerdeCampo),
      );
      expect(cabecera.conPasto, isTrue);
      expect(cabecera.dato, isNull, reason: 'en la banda solo va el título');
      expect(
        find.byKey(const ValueKey('cabecera-verde-pasto')),
        findsOneWidget,
      );
    });

    testWidgets('lo que espera tu respuesta es el acento ámbar', (
      tester,
    ) async {
      await montarEn(tester, const MisOfertasPantalla());
      final chip = tester.widget<ChipEstadoMarketplace>(
        find.byKey(const ValueKey('ofertas-por-responder')),
      );
      expect(chip.tono, TonoEstado.alerta);
      expect(chip.icono, Icons.reply_rounded);
      expect(
        tester
            .widgetList<TarjetaFotoEstadoCampo>(
              find.byType(TarjetaFotoEstadoCampo),
            )
            .where((t) => t.resaltada),
        hasLength(1),
      );
    });

    testWidgets('cada negociación es una tarjeta con foto y estado', (
      tester,
    ) async {
      await montarEn(tester, const MisOfertasPantalla());
      final tarjetas = tester
          .widgetList<TarjetaFotoEstadoCampo>(
            find.byType(TarjetaFotoEstadoCampo),
          )
          .toList();
      expect(tarjetas, hasLength(2));
      expect(tarjetas.every((t) => t.foto.startsWith('assets/')), isTrue);
      expect(tarjetas.every((t) => t.estado != null), isTrue);
    });
  });

  group('Servicio', () {
    testWidgets(
      'cada servicio es una tarjeta con foto, estado, precio y monto',
      (tester) async {
        await montarEn(tester, const ContratosPantalla());
        expect(find.text('2 trabajos en marcha'), findsOneWidget);
        final tarjetas = tester
            .widgetList<TarjetaFotoEstadoCampo>(
              find.byType(TarjetaFotoEstadoCampo),
            )
            .toList();
        expect(tarjetas, isNotEmpty);
        expect(tarjetas.every((t) => t.foto.startsWith('assets/')), isTrue);
        expect(tarjetas.every((t) => t.onTap != null), isTrue);
        // Agrocom no acompaña la ejecución: ningún rastro de avance.
        expect(find.byType(AvanceHectareasCampo), findsNothing);
        expect(find.textContaining('%', findRichText: true), findsNothing);
        expect(find.text('Monto acordado'), findsWidgets);
      },
    );

    testWidgets('los filtros separan lo que está en curso de lo terminado', (
      tester,
    ) async {
      await montarEn(tester, const ContratosPantalla());
      final todas = find.byType(TarjetaFotoEstadoCampo).evaluate().length;
      await tester.tap(find.byKey(const ValueKey('servicios-filtro-enCurso')));
      await esperar(tester);
      final enCurso = find.byType(TarjetaFotoEstadoCampo).evaluate().length;
      expect(enCurso, lessThanOrEqualTo(todas));
      expect(find.text('Trabajo terminado'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('servicios-filtro-terminados')),
      );
      await esperar(tester);
      expect(find.text('Trabajo en marcha'), findsNothing);
      expect(find.text('Trabajo terminado'), findsOneWidget);
    });

    testWidgets('los filtros miden 56 de alto para usarse con guantes', (
      tester,
    ) async {
      await montarEn(tester, const ContratosPantalla());
      final alto = tester
          .getSize(find.byKey(const ValueKey('servicios-filtro-todos')))
          .height;
      expect(alto, greaterThanOrEqualTo(56));
    });

    testWidgets('la cabecera lleva el pasto y los en curso en una pastilla', (
      tester,
    ) async {
      await montarEn(tester, const ContratosPantalla());
      final cabecera = tester.widget<CabeceraVerdeCampo>(
        find.byType(CabeceraVerdeCampo),
      );
      expect(cabecera.conPasto, isTrue);
      expect(cabecera.dato, isNull);
      final chip = tester.widget<ChipEstadoMarketplace>(
        find.byKey(const ValueKey('servicios-en-curso')),
      );
      expect(chip.tono, TonoEstado.sobreFoto);
    });

    testWidgets('sin servicios, el vacío lleva una foto y la salida al mapa', (
      tester,
    ) async {
      final vacio = EntornoNegociacion(
        contratos: ContratosDemo(reloj: relojFijo, vacia: true),
      );
      var alMapa = false;
      await montarEn(
        tester,
        ContratosPantalla(alIrAlMapa: () => alMapa = true),
        con: vacio,
        tamano: telefonoChico,
      );
      expect(find.byType(IlustracionEstadoCampo), findsOneWidget);
      await irA(tester, find.text('Ver lotes en el mapa'));
      await tester.tap(find.text('Ver lotes en el mapa'));
      expect(alMapa, isTrue);
    });
  });

  group('Trabajo', () {
    Future<void> abrir(WidgetTester tester, int id) => montarEn(
      tester,
      ContratoPantalla(
        contrato: ContratosDemo(
          reloj: relojFijo,
        ).todos.firstWhere((c) => c.id == id),
      ),
      conScaffold: false,
    );

    testWidgets('cabecera verde con volver de 56 y el mapa expandible', (
      tester,
    ) async {
      await abrir(tester, 10);
      expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('cabecera-volver'))).height,
        greaterThanOrEqualTo(56),
      );
      // El mapa va después de las fotos del avance.
      await irA(tester, find.byType(MapaExpandibleCampo));
      expect(find.byType(MapaExpandibleCampo), findsOneWidget);
    });

    testWidgets('la cabecera lleva el pasto y solo el título', (tester) async {
      await abrir(tester, 10);
      final cabecera = tester.widget<CabeceraVerdeCampo>(
        find.byType(CabeceraVerdeCampo),
      );
      expect(cabecera.conPasto, isTrue);
      expect(cabecera.subtitulo, isNull);
      expect(
        find.byKey(const ValueKey('cabecera-verde-pasto')),
        findsOneWidget,
      );
      // Las hectáreas y el cultivo bajan al cuerpo, en mono.
      await irA(
        tester,
        find.byKey(const ValueKey('servicio-hectareas-cultivo')),
      );
      expect(
        find.byKey(const ValueKey('servicio-hectareas-cultivo')),
        findsOneWidget,
      );
    });

    testWidgets('una sola acción principal y las demás secundarias en verde', (
      tester,
    ) async {
      await abrir(tester, 10);
      expect(find.byType(BotonPrimarioCampo), findsOneWidget);
      final secundarios = tester
          .widgetList<BotonSecundarioCampo>(find.byType(BotonSecundarioCampo))
          .toList();
      expect(secundarios, isNotEmpty);
      expect(secundarios.every((b) => b.enAcento ?? false), isTrue);
      for (final b in find.byType(BotonSecundarioCampo).evaluate()) {
        expect(b.size!.height, greaterThanOrEqualTo(56));
      }
    });

    testWidgets('el chat se abre desde la tarjeta del cliente', (tester) async {
      await abrir(tester, 10);
      await irA(tester, find.byKey(const ValueKey('trabajo-chat')));
      await tester.tap(find.byKey(const ValueKey('trabajo-chat')));
      await esperar(tester);
      expect(find.text('Chat con el cliente'), findsOneWidget);
    });
  });

  group('Notificaciones', () {
    testWidgets('una sola pantalla: lo del operador y las categorías de la '
        'cuenta, sin decir «avisos»', (tester) async {
      final manejador = tester.ensureSemantics();
      await montarEn(
        tester,
        const PreferenciasAvisosPantalla(),
        conScaffold: false,
      );
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.byKey(const Key('pref-general')), findsOneWidget);
      // Lo del operador va debajo de las categorías de la cuenta.
      await irA(tester, find.text('Nuevas solicitudes'));
      expect(find.textContaining(RegExp('[Aa]visos')), findsNothing);
      // Las categorías booleanas propias del operador ya no existen: las
      // categorías son las del servidor (`/api/preferencias/avisos`).
      expect(find.text('Ofertas y contraofertas'), findsNothing);
      final nodo = tester.getSemantics(
        find.ancestor(
          of: find.text('Nuevas solicitudes'),
          matching: find.byType(MergeSemantics),
        ),
      );
      expect(nodo, isSemantics(hasToggledState: true));
      manejador.dispose();
    });

    testWidgets(
      'tocar «Nuevas solicitudes» cambia el interruptor y se guarda',
      (tester) async {
        await montarEn(
          tester,
          const PreferenciasAvisosPantalla(),
          conScaffold: false,
        );
        final antes = entorno.almacenNegociacion.preferencias.nuevasSolicitudes;
        await irA(tester, find.text('Nuevas solicitudes'));
        await tester.tap(find.text('Nuevas solicitudes'));
        await esperar(tester);
        expect(
          entorno.almacenNegociacion.preferencias.nuevasSolicitudes,
          !antes,
        );
      },
    );
  });

  group('Chat', () {
    testWidgets('mismo redactor que el cliente: campo en píldora y envío 56', (
      tester,
    ) async {
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 10, subtitulo: 'Lote Norte'),
        conScaffold: false,
      );
      expect(find.text('Lote Norte'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('chat-enviar'))).height,
        greaterThanOrEqualTo(56),
      );
      // El separador de día va entre los mensajes, en mono.
      expect(find.textContaining('NOV'), findsWidgets);
    });

    // Chat con una foto, un mensaje de sistema y un texto, en solicitud 77.
    EntornoNegociacion conFotoYSistema() {
      final e = EntornoNegociacion();
      final base = relojFijo();
      MensajeChat m(
        int id,
        TipoMensajeChat tipo,
        String texto, {
        bool propio = false,
        String? ruta,
        String? evento,
      }) => MensajeChat(
        id: '$id',
        claveCliente: 'u$id',
        propio: propio,
        texto: texto,
        creadoEn: base.subtract(Duration(minutes: 30 - id)),
        tipo: tipo,
        ruta: ruta,
        evento: evento,
      );
      e.almacenNegociacion
        ..agregarMensaje(
          77,
          m(
            1,
            TipoMensajeChat.sistema,
            'El trabajo quedó adjudicado',
            evento: 'solicitud_adjudicada',
          ),
        )
        ..agregarMensaje(
          77,
          m(2, TipoMensajeChat.texto, 'Buenos días, ¿cómo llego?'),
        )
        ..agregarMensaje(
          77,
          m(
            3,
            TipoMensajeChat.foto,
            'Así queda el punto de carga',
            ruta: 'assets/imagenes/fondo_dron_pulverizando.jpg',
          ),
        )
        ..agregarMensaje(
          77,
          m(4, TipoMensajeChat.texto, 'Gracias, voy en camino', propio: true),
        );
      return e;
    }

    testWidgets('pinta la foto, el mensaje de sistema y los textos', (
      tester,
    ) async {
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 77),
        conScaffold: false,
        con: conFotoYSistema(),
      );
      expect(find.text('El trabajo quedó adjudicado'), findsOneWidget);
      expect(find.text('Así queda el punto de carga'), findsOneWidget);
      expect(find.text('Gracias, voy en camino'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el botón de adjuntar mide 56 dp o más', (tester) async {
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 77),
        conScaffold: false,
      );
      final caja = tester.getSize(find.byKey(const ValueKey('chat-adjuntar')));
      expect(caja.width, greaterThanOrEqualTo(56));
      expect(caja.height, greaterThanOrEqualTo(56));
    });

    testWidgets('el redactor queda sobre la barra de navegación (48)', (
      tester,
    ) async {
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 77),
        conScaffold: false,
      );
      final k = tester.view.devicePixelRatio;
      final relleno = FakeViewPadding(top: 32 * k, bottom: 48 * k);
      tester.view.padding = relleno;
      tester.view.viewPadding = relleno;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await esperar(tester);
      final alto = tester.view.physicalSize.height / k;
      for (final clave in ['chat-enviar', 'chat-adjuntar', 'chat-campo']) {
        final fondo = tester.getBottomLeft(find.byKey(ValueKey(clave))).dy;
        expect(fondo, lessThanOrEqualTo(alto - 48), reason: clave);
      }
    });

    testWidgets('error de carga: «Reintentar» vuelve a cargar el chat', (
      tester,
    ) async {
      final e = EntornoNegociacion()..almacenNegociacion.enLinea = false;
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 10),
        conScaffold: false,
        con: e,
      );
      expect(find.byKey(const ValueKey('estado-reintentar')), findsOneWidget);
      expect(find.textContaining('el chat'), findsWidgets);
      expect(find.byKey(const ValueKey('chat-enviar')), findsNothing);
      e.almacenNegociacion.enLinea = true;
      await tester.tap(find.byKey(const ValueKey('estado-reintentar')));
      await esperar(tester);
      expect(find.byKey(const ValueKey('estado-reintentar')), findsNothing);
      expect(find.byKey(const ValueKey('chat-enviar')), findsOneWidget);
    });

    testWidgets('vacío a 200 % en 360×640 sin desbordes', (tester) async {
      await montarEn(
        tester,
        const ChatConClientePantalla(solicitudId: 999),
        tamano: telefonoChico,
        escala: 2.0,
        conScaffold: false,
      );
      expect(find.text('Todavía no hay mensajes'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('chat-enviar')), findsOneWidget);
    });

    group('goldens del chat completo', () {
      for (final (tamano, escala) in [
        (telefonoChico, 1.0),
        (telefonoChico, 2.0),
        (telefonoGrande, 1.0),
      ]) {
        final suf = sufijo(tamano, escala);
        testWidgets('con foto y sistema a $suf', (tester) async {
          await montarEn(
            tester,
            const ChatConClientePantalla(
              solicitudId: 77,
              subtitulo: 'Lote Norte',
            ),
            tamano: tamano,
            escala: escala,
            conScaffold: false,
            con: conFotoYSistema(),
          );
          expect(tester.takeException(), isNull);
          await decodificarImagenes(tester);
          await golden(tester, 'trabajo_chat_foto_sistema_claro_$suf');
        });
        testWidgets('error de carga a $suf', (tester) async {
          final e = EntornoNegociacion()..almacenNegociacion.enLinea = false;
          await montarEn(
            tester,
            const ChatConClientePantalla(solicitudId: 10),
            tamano: tamano,
            escala: escala,
            conScaffold: false,
            con: e,
          );
          expect(tester.takeException(), isNull);
          await golden(tester, 'trabajo_chat_error_claro_$suf');
        });
        testWidgets('vacío a $suf', (tester) async {
          await montarEn(
            tester,
            const ChatConClientePantalla(solicitudId: 999),
            tamano: tamano,
            escala: escala,
            conScaffold: false,
          );
          expect(tester.takeException(), isNull);
          await golden(tester, 'trabajo_chat_vacio_claro_$suf');
        });
      }
    });
  });
}
