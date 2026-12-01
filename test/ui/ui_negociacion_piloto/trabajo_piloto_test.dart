// Trabajo del piloto con el lenguaje visual del cliente (FASE 2 del
// rediseño): Mis ofertas, Servicio (lista y servicio en el lote), la
// preparación del equipo, el chat y las notificaciones. Comportamiento
// nuevo y goldens en claro (el oscuro lo cubren `lote_y_acceso_test.dart` y
// `mapa_y_ofertas_test.dart`) a 360 y 412, y al 200 % a 360.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/ejecucion/data/ejecucion_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/ejecucion/presentation/servicio_lote_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/ejecucion/presentation/servicios_lote_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/avisos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/chat_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/preparacion/domain/preparacion.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/preparacion/presentation/preparacion_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/chip_estado_marketplace.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/cifras_tarjeta_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/foto_decorativa_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_total_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:agrocom_field/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agrocom_field/nucleo/notificaciones/domain/aviso.dart';
import 'package:agrocom_field/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:agrocom_field/nucleo/notificaciones/presentation/bandeja_pantalla.dart';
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

  /// Monta [pantalla] con el tema del piloto en [modo] (claro por defecto).
  Future<void> montarEn(
    WidgetTester tester,
    Widget pantalla, {
    ModoVisualCampo modo = ModoVisualCampo.claro,
    Size tamano = telefonoGrande,
    double escala = 1.0,
    bool conScaffold = true,
    EntornoNegociacion? con,
  }) async {
    ConfiguracionMapa.teselas = false;
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      ConfiguracionMapa.teselas = true;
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
    'servicios': (() => const ServiciosLotePantalla(), true),
    'servicio': (() => const ServicioLotePantalla(servicioId: 10), false),
    'preparacion': (
      () => PreparacionEquipoPantalla(
        store: PreparacionMemoria()
          ..guardar(
            const ChecklistPreparacion({
              ItemPreparacion.baterias,
              ItemPreparacion.tanque,
              ItemPreparacion.epp,
            }),
          ),
      ),
      false,
    ),
    'chat': (() => const ChatPantalla(solicitudId: 10), false),
    'notificaciones': (() => const AvisosPantalla(), false),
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
        child: BandejaPantalla(reloj: relojFijo),
      ),
      false,
    ),
    'detalle': (
      () => SolicitudDetallePantalla(
        solicitud: entorno.almacenNegociacion.solicitudes.firstWhere(
          (s) => s.id == 1,
        ),
        reloj: relojFijo,
      ),
      false,
    ),
  };

  group('Goldens del trabajo del piloto en claro', () {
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
        await montarEn(tester, const ServiciosLotePantalla());
        expect(find.text('2 contratos en ejecución'), findsOneWidget);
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
      await montarEn(tester, const ServiciosLotePantalla());
      final todas = find.byType(TarjetaFotoEstadoCampo).evaluate().length;
      await tester.tap(find.byKey(const ValueKey('servicios-filtro-enCurso')));
      await esperar(tester);
      final enCurso = find.byType(TarjetaFotoEstadoCampo).evaluate().length;
      expect(enCurso, lessThanOrEqualTo(todas));
      expect(find.text('Contrato finalizado'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('servicios-filtro-terminados')),
      );
      await esperar(tester);
      expect(find.text('Contrato en ejecución'), findsNothing);
      expect(find.text('Contrato finalizado'), findsOneWidget);
    });

    testWidgets('los filtros miden 56 de alto para usarse con guantes', (
      tester,
    ) async {
      await montarEn(tester, const ServiciosLotePantalla());
      final alto = tester
          .getSize(find.byKey(const ValueKey('servicios-filtro-todos')))
          .height;
      expect(alto, greaterThanOrEqualTo(56));
    });

    testWidgets('la cabecera lleva el pasto y los en curso en una pastilla', (
      tester,
    ) async {
      await montarEn(tester, const ServiciosLotePantalla());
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
        ejecucion: EjecucionDemo(reloj: relojFijo, vacia: true),
      );
      var alMapa = false;
      await montarEn(
        tester,
        ServiciosLotePantalla(alIrAlMapa: () => alMapa = true),
        con: vacio,
        tamano: telefonoChico,
      );
      expect(find.byType(FotoDecorativaCampo), findsOneWidget);
      await irA(tester, find.text('Ver lotes en el mapa'));
      await tester.tap(find.text('Ver lotes en el mapa'));
      expect(alMapa, isTrue);
    });
  });

  group('Servicio en el lote', () {
    Future<void> abrir(WidgetTester tester, int id) => montarEn(
      tester,
      ServicioLotePantalla(servicioId: id),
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
      expect(
        find.byKey(const ValueKey('servicio-hectareas-cultivo')),
        findsOneWidget,
      );
    });

    testWidgets('finalizado: el precio va en una tarjeta clara, sin bloque '
        'verde profundo', (tester) async {
      await abrir(tester, 10);
      await irA(tester, find.text('Finalizar servicio'));
      await tester.tap(find.text('Finalizar servicio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finalizar'));
      await esperar(tester);
      expect(find.byType(TarjetaTotalCampo), findsNothing);
      await irA(tester, find.byKey(const ValueKey('servicio-precio-final')));
      final cifra = tester.widget<Text>(
        find.byKey(const ValueKey('servicio-precio-final')),
      );
      expect(cifra.style?.fontSize, 26, reason: 'la cifra es la protagonista');
    }, skip: true /* ejecución fuera de alcance, se borra en PR posterior */);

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

    testWidgets('con todo subido lo dice sin jerga: «Todo enviado»', (
      tester,
    ) async {
      await abrir(tester, 10);
      expect(find.text('Todo enviado'), findsOneWidget);
      expect(find.textContaining('sincroniz'), findsNothing);
    }, skip: true /* ejecución fuera de alcance, se borra en PR posterior */);

    testWidgets('el chat se abre desde la tarjeta del cliente', (tester) async {
      await abrir(tester, 10);
      await irA(tester, find.byKey(const ValueKey('servicio-chat')));
      await tester.tap(find.byKey(const ValueKey('servicio-chat')));
      await esperar(tester);
      expect(find.text('Chat con el cliente'), findsOneWidget);
    });

    testWidgets('compartir la ubicación se puede apagar', (tester) async {
      await abrir(tester, 10);
      await irA(tester, find.text('Compartir mi ubicación'));
      await tester.tap(find.text('Compartir mi ubicación'));
      await esperar(tester);
      expect(find.text('Compartiendo tu ubicación'), findsOneWidget);
      await irA(tester, find.byKey(const ValueKey('ubicacion-dejar')));
      await tester.tap(find.byKey(const ValueKey('ubicacion-dejar')));
      await esperar(tester);
      expect(find.text('Compartiendo tu ubicación'), findsNothing);
      expect(find.text('Dile al cliente dónde estás'), findsOneWidget);
    }, skip: true /* ejecución fuera de alcance, se borra en PR posterior */);
  });

  group('Preparación del equipo', () {
    testWidgets('empezar de nuevo desmarca la lista', (tester) async {
      final store = PreparacionMemoria();
      await store.guardar(
        const ChecklistPreparacion({ItemPreparacion.baterias}),
      );
      await montarEn(
        tester,
        PreparacionEquipoPantalla(store: store),
        conScaffold: false,
      );
      expect(find.text('1 de 9 listos'), findsOneWidget);
      await irA(tester, find.byKey(const ValueKey('preparacion-reiniciar')));
      await tester.tap(find.byKey(const ValueKey('preparacion-reiniciar')));
      await esperar(tester);
      expect((await store.leer()).completados, 0);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    testWidgets('cada paso se anuncia como casilla marcada o no', (
      tester,
    ) async {
      final manejador = tester.ensureSemantics();
      await montarEn(
        tester,
        PreparacionEquipoPantalla(store: PreparacionMemoria()),
        conScaffold: false,
      );
      expect(
        tester.getSemantics(find.byKey(const ValueKey('preparacion-baterias'))),
        matchesSemantics(
          hasCheckedState: true,
          isChecked: false,
          isButton: true,
          hasTapAction: true,
          label:
              'Baterías cargadas. Las del dron y las de repuesto, con el '
              'cargador a mano',
        ),
      );
      manejador.dispose();
    });
  });

  group('Notificaciones', () {
    testWidgets('dice «Notificaciones» y cada fila es un interruptor', (
      tester,
    ) async {
      final manejador = tester.ensureSemantics();
      await montarEn(tester, const AvisosPantalla(), conScaffold: false);
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.textContaining(RegExp('[Aa]visos')), findsNothing);
      expect(find.byType(Switch), findsNWidgets(4));
      final nodo = tester.getSemantics(
        find.ancestor(
          of: find.text('Mensajes'),
          matching: find.byType(MergeSemantics),
        ),
      );
      expect(nodo, isSemantics(hasToggledState: true));
      manejador.dispose();
    });

    testWidgets('tocar la fila cambia el interruptor y se guarda', (
      tester,
    ) async {
      await montarEn(tester, const AvisosPantalla(), conScaffold: false);
      final antes = entorno.almacenNegociacion.preferencias.mensajes;
      await irA(tester, find.text('Mensajes'));
      await tester.tap(find.text('Mensajes'));
      await esperar(tester);
      expect(entorno.almacenNegociacion.preferencias.mensajes, !antes);
    });
  });

  group('Chat', () {
    testWidgets('mismo redactor que el cliente: campo en píldora y envío 56', (
      tester,
    ) async {
      await montarEn(
        tester,
        const ChatPantalla(solicitudId: 10, subtitulo: 'Lote Norte'),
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
  });
}
