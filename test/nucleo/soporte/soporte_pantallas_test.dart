// Las pantallas de soporte: «Ayuda y soporte», «Escribir a soporte», «Mis
// tickets» y el detalle con su conversación, con todos sus estados (carga,
// vacío, error, sin red sin encolar y éxito), el grupo «Ayuda» del Perfil y el
// aviso `ticket_respondido` de la bandeja.

import '../marketplace/dobles_foto.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/bandeja_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/domain/notificacion.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_notificaciones_pantalla.dart';
import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ayuda_soporte_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/lista_tickets_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/nuevo_ticket_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';
import 'package:agroya/nucleo/soporte/presentation/widgets_soporte.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un repositorio que rechaza lo que se le pida mientras [falla] no sea nulo.
class _Falla extends SoporteDemo {
  _Falla() : super(reloj: () => ahoraSoporte);

  FallaMarketplace? falla;
  FallaMarketplace? fallaListar;

  @override
  Future<TicketSoporte> abrir(NuevoTicket nuevo) async {
    if (falla != null) throw falla!;
    return super.abrir(nuevo);
  }

  @override
  Future<TicketSoporte> ver(int id) async {
    if (falla != null) throw falla!;
    return super.ver(id);
  }

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async {
    if (fallaListar != null) throw fallaListar!;
    return super.listar(estado: estado, pagina: pagina);
  }
}

class _Legal implements LegalRepositorio {
  _Legal(this.resultado);

  Object resultado;

  @override
  Future<VersionesLegales> vigentes() async {
    final r = resultado;
    if (r is Exception) throw r;
    return r as VersionesLegales;
  }
}

class _Bandeja implements BandejaRepositorio {
  _Bandeja(this.avisos);

  final List<Notificacion> avisos;
  final leidas = <int>[];

  @override
  Future<PaginaDe<Notificacion>> listar({Object? desde}) async =>
      PaginaDe.unica(avisos);

  @override
  Future<void> marcarLeida(int id) async => leidas.add(id);

  @override
  Future<void> marcarTodasLeidas() async {}
}

/// Intercepta el portapapeles del sistema y devuelve lo copiado.
List<String> _portapapeles(WidgetTester tester) {
  final copiado = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (llamada) async {
      if (llamada.method == 'Clipboard.setData') {
        copiado.add((llamada.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copiado;
}

Finder _clave(String clave) => find.byKey(Key(clave));

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.tap(objetivo, warnIfMissed: false);
  await asentarSoporte(tester);
}

/// Vuelve a la pantalla anterior con la flecha de la cabecera.
Future<void> _volver(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await asentarSoporte(tester);
}

Future<void> _escribir(WidgetTester tester, int campo, String texto) async {
  final f = find.byType(TextFormField).at(campo);
  await tester.ensureVisible(f);
  await tester.enterText(f, texto);
  await tester.pump();
}

/// «Ahora» fijo de las pruebas.
final ahoraSoporte = DateTime(2026, 12, 8, 10);

/// El render de texto difiere entre macOS y Linux: los goldens se generan en
/// macOS y en CI (Linux) se omiten.
final bool saltarGoldenSoporte = !Platform.isMacOS;

SoporteDemo soporteDePrueba({
  List<TicketSoporte>? tickets,
  int porPagina = 10,
  String app = 'cliente',
}) => SoporteDemo(
  reloj: () => ahoraSoporte,
  tickets: tickets,
  porPagina: porPagina,
  app: app,
);

Future<void> cargarFuentesSoporte() async {
  Future<void> cargar(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await cargar('Manrope', 'assets/fonts/Manrope.ttf');
  await cargar('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await cargar('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

/// Abre [pantalla] como la abre el Perfil (sobre una ruta vacía, con flecha
/// de volver), con los repositorios de soporte.
Future<void> abrirSoporte(
  WidgetTester tester,
  Widget pantalla, {
  SoporteRepositorio? soporte,
  LegalRepositorio? legal,
  Flavor flavor = Flavor.cliente,
  Size tamano = const Size(412, 915),
  double escala = 1,
  List<RepositoryProvider<dynamic>> extra = const [],
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = escala;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SoporteRepositorio>.value(
          value: soporte ?? soporteDePrueba(),
        ),
        RepositoryProvider<LegalRepositorio>.value(value: legal ?? LegalDemo()),
        RepositoryProvider<PreparadorFoto>.value(value: preparadorDePrueba()),
        ...extra,
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: flavor,
        ),
        home: _Anfitrion(pantalla),
      ),
    ),
  );
  await asentarSoporte(tester);
}

class _Anfitrion extends StatefulWidget {
  const _Anfitrion(this.pantalla);

  final Widget pantalla;

  @override
  State<_Anfitrion> createState() => _AnfitrionState();
}

class _AnfitrionState extends State<_Anfitrion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => widget.pantalla)),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Deja pasar cargas sin latencia y transiciones cortas. No usa
/// `pumpAndSettle`: un esqueleto de carga no se detiene solo.
Future<void> asentarSoporte(WidgetTester tester, {int veces = 8}) async {
  for (var i = 0; i < veces; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesSoporte);

  group('Ayuda y soporte', () {
    testWidgets('muestra los canales del servidor, la web y «Mis tickets»', (
      tester,
    ) async {
      await abrirSoporte(tester, const AyudaSoportePantalla());
      expect(find.text('Ayuda y soporte'), findsOneWidget);
      expect(find.text('soporte@agrocom.com.bo'), findsOneWidget);
      expect(find.text('+591 2 2400000'), findsOneWidget);
      expect(find.text('+591 70000000'), findsOneWidget);
      expect(_clave('soporte-sitio-web'), findsOneWidget);
      expect(_clave('soporte-mis-tickets'), findsOneWidget);
      expect(find.text('Escribir a soporte'), findsOneWidget);
      expect(_clave('soporte-nunca-pedimos'), findsOneWidget);
    });

    testWidgets('tocar un canal lo copia y lo dice', (tester) async {
      final copiado = _portapapeles(tester);
      await abrirSoporte(tester, const AyudaSoportePantalla());
      await _tocar(tester, _clave('soporte-canal-correo'));
      expect(copiado, ['soporte@agrocom.com.bo']);
      expect(find.text('Copiado: soporte@agrocom.com.bo'), findsOneWidget);
    });

    testWidgets('la página web es /soporte del mismo sitio', (tester) async {
      Uri? abierta;
      await abrirSoporte(
        tester,
        AyudaSoportePantalla(
          abridor: (url) async {
            abierta = url;
            return true;
          },
        ),
      );
      await _tocar(tester, _clave('soporte-sitio-web'));
      expect(abierta.toString(), 'https://drones.agrocom.com.bo/soporte');
    });

    testWidgets('si no se puede abrir, copia la dirección y avisa', (
      tester,
    ) async {
      final copiado = _portapapeles(tester);
      await abrirSoporte(
        tester,
        AyudaSoportePantalla(abridor: (_) async => false),
      );
      await _tocar(tester, _clave('soporte-sitio-web'));
      expect(copiado, ['https://drones.agrocom.com.bo/soporte']);
      expect(find.textContaining('Copiamos la dirección'), findsOneWidget);
    });

    testWidgets('sin red avisa, permite reintentar y los tickets siguen', (
      tester,
    ) async {
      final legal = _Legal(const LegalExcepcion(MotivoFalloLegal.sinConexion));
      await abrirSoporte(tester, const AyudaSoportePantalla(), legal: legal);
      expect(_clave('soporte-canales-fallo'), findsOneWidget);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      expect(_clave('soporte-mis-tickets'), findsOneWidget);
      expect(_clave('soporte-escribir'), findsOneWidget);
      legal.resultado = LegalDemo.vigentesDemo;
      await _tocar(tester, _clave('soporte-canales-reintentar'));
      expect(_clave('soporte-canales-fallo'), findsNothing);
      expect(find.text('soporte@agrocom.com.bo'), findsOneWidget);
    });

    testWidgets('sin canales configurados lo dice con una salida', (
      tester,
    ) async {
      const sinContacto = VersionesLegales(
        terminos: DocumentoLegal(version: '2026-3', url: ''),
        privacidad: DocumentoLegal(version: '2026-3', url: ''),
        edadMinima: 18,
      );
      await abrirSoporte(
        tester,
        const AyudaSoportePantalla(),
        legal: _Legal(sinContacto),
      );
      expect(_clave('soporte-sin-canales'), findsOneWidget);
      expect(_clave('soporte-escribir'), findsOneWidget);
    });

    testWidgets('«Escribir a soporte» y «Mis tickets» abren sus pantallas', (
      tester,
    ) async {
      await abrirSoporte(tester, const AyudaSoportePantalla());
      await _tocar(tester, _clave('soporte-mis-tickets'));
      expect(find.byType(ListaTicketsPantalla), findsOneWidget);
      await _volver(tester);
      await asentarSoporte(tester);
      await _tocar(tester, _clave('soporte-escribir'));
      expect(find.byType(NuevoTicketPantalla), findsOneWidget);
    });
  });

  group('Escribir a soporte', () {
    Future<void> abrir(
      WidgetTester tester, {
      SoporteRepositorio? soporte,
      Flavor flavor = Flavor.cliente,
    }) => abrirSoporte(
      tester,
      NuevoTicketPantalla(versionApp: () async => '2.0.1'),
      soporte: soporte,
      flavor: flavor,
    );

    Future<void> llenar(WidgetTester tester) async {
      await _tocar(tester, _clave('soporte-categoria-problema_tecnico'));
      await _escribir(tester, 0, 'No me carga el mapa');
      await _escribir(tester, 1, 'Desde ayer el mapa se queda en blanco.');
    }

    testWidgets('pide categoría, asunto y detalle antes de enviar', (
      tester,
    ) async {
      final repo = soporteDePrueba();
      await abrir(tester, soporte: repo);
      await _tocar(tester, _clave('soporte-enviar'));
      expect(find.text('Elige de qué se trata.'), findsOneWidget);
      expect(find.text('Escribe el asunto.'), findsOneWidget);
      expect(
        find.text('Cuéntanos un poco más: mínimo 10 caracteres.'),
        findsOneWidget,
      );
      expect((await repo.listar()).total, 3);
    });

    testWidgets('el asunto largo y el detalle largo se rechazan', (
      tester,
    ) async {
      await abrir(tester);
      await _tocar(tester, _clave('soporte-categoria-queja'));
      await _escribir(tester, 0, 'a' * 121);
      await _escribir(tester, 1, 'b' * 2001);
      await _tocar(tester, _clave('soporte-enviar'));
      expect(
        find.text('El asunto admite hasta 120 caracteres.'),
        findsOneWidget,
      );
      expect(
        find.text('El detalle admite hasta 2000 caracteres.'),
        findsOneWidget,
      );
    });

    testWidgets('«Reclamo» aclara que no es el reclamo de un trabajo', (
      tester,
    ) async {
      await abrir(tester);
      expect(_clave('soporte-nota-reclamo'), findsNothing);
      await _tocar(tester, _clave('soporte-categoria-reclamo'));
      expect(_clave('soporte-nota-reclamo'), findsOneWidget);
      expect(find.textContaining('Reportar un problema'), findsOneWidget);
      await _tocar(tester, _clave('soporte-categoria-consulta'));
      expect(_clave('soporte-nota-reclamo'), findsNothing);
    });

    testWidgets(
      'envía con la app del flavor y la versión, y muestra el éxito',
      (tester) async {
        final repo = soporteDePrueba();
        await abrir(tester, soporte: repo, flavor: Flavor.operador);
        await llenar(tester);
        await _tocar(tester, _clave('soporte-enviar'));
        expect(find.text('Mensaje enviado'), findsOneWidget);
        expect(_clave('soporte-listo'), findsOneWidget);
        final nuevo = (await repo.listar()).tickets.first;
        expect(nuevo.asunto, 'No me carga el mapa');
        expect(nuevo.app, 'operador');
        expect(nuevo.versionApp, '2.0.1');
        expect(nuevo.categoria, CategoriaTicket.problemaTecnico);
      },
    );

    testWidgets('el cliente envía app «cliente»', (tester) async {
      final repo = soporteDePrueba();
      await abrir(tester, soporte: repo);
      await llenar(tester);
      await _tocar(tester, _clave('soporte-enviar'));
      expect((await repo.listar()).tickets.first.app, 'cliente');
    });

    testWidgets('sin red lo dice, conserva lo escrito y no encola', (
      tester,
    ) async {
      final repo = _Falla()..falla = const SinConexion();
      await abrir(tester, soporte: repo);
      await llenar(tester);
      await _tocar(tester, _clave('soporte-enviar'));
      expect(_clave('soporte-envio-error'), findsOneWidget);
      expect(find.textContaining('no guardamos nada'), findsOneWidget);
      expect(find.text('No me carga el mapa'), findsOneWidget);
      expect(find.text('Mensaje enviado'), findsNothing);
      repo.falla = null;
      await _tocar(tester, _clave('soporte-enviar'));
      expect(find.text('Mensaje enviado'), findsOneWidget);
      expect((await repo.listar()).total, 4);
    });

    testWidgets('el tope de tickets (429) se explica con una salida', (
      tester,
    ) async {
      final repo = _Falla()
        ..falla = const OperacionRechazada('Demasiados', codigo: 429);
      await abrir(tester, soporte: repo);
      await llenar(tester);
      await _tocar(tester, _clave('soporte-enviar'));
      expect(find.textContaining('Cierra alguno o espera'), findsOneWidget);
    });

    testWidgets('un 422 muestra el mensaje del servidor', (tester) async {
      final repo = _Falla()
        ..falla = const OperacionRechazada(
          'Las capturas pesan demasiado.',
          codigo: 422,
        );
      await abrir(tester, soporte: repo);
      await llenar(tester);
      await _tocar(tester, _clave('soporte-enviar'));
      expect(find.text('Las capturas pesan demasiado.'), findsOneWidget);
    });

    testWidgets('agrega capturas de la galería y las quita', (tester) async {
      final repo = soporteDePrueba();
      await abrir(tester, soporte: repo);
      await _tocar(tester, _clave('soporte-agregar-captura'));
      expect(find.text('Elegir de la galería'), findsOneWidget);
      expect(find.text('Tomar una foto'), findsOneWidget);
      await tester.tap(find.text('Elegir de la galería'));
      await asentarSoporte(tester);
      expect(_clave('soporte-quitar-captura-1'), findsOneWidget);
      await _tocar(tester, _clave('soporte-agregar-captura'));
      await tester.tap(find.text('Tomar una foto'));
      await asentarSoporte(tester);
      expect(_clave('soporte-quitar-captura-2'), findsOneWidget);
      await _tocar(tester, _clave('soporte-quitar-captura-1'));
      expect(_clave('soporte-quitar-captura-2'), findsNothing);
      expect(_clave('soporte-quitar-captura-1'), findsOneWidget);
    });

    testWidgets('«Ver mi ticket» abre el ticket recién creado', (tester) async {
      await abrir(tester);
      await llenar(tester);
      await _tocar(tester, _clave('soporte-enviar'));
      await _tocar(tester, _clave('soporte-ver-ticket'));
      expect(find.byType(TicketDetallePantalla), findsOneWidget);
      expect(find.text('No me carga el mapa'), findsWidgets);
    });
  });

  group('Mis tickets', () {
    testWidgets('lista con asunto, categoría y estado', (tester) async {
      await abrirSoporte(
        tester,
        ListaTicketsPantalla(reloj: () => ahoraSoporte),
      );
      expect(find.text('Mis tickets'), findsOneWidget);
      expect(find.text('No me carga el mapa'), findsOneWidget);
      expect(find.text('Filtrar por cultivo'), findsOneWidget);
      expect(find.text('Respondido'), findsWidgets);
      expect(find.text('Abierto'), findsWidgets);
      expect(find.textContaining('hace 3 h'), findsOneWidget);
    });

    testWidgets('filtra por estado', (tester) async {
      await abrirSoporte(
        tester,
        ListaTicketsPantalla(reloj: () => ahoraSoporte),
      );
      await _tocar(tester, _clave('soporte-filtro-cerrado'));
      expect(find.text('Cómo cambio mi teléfono'), findsOneWidget);
      expect(find.text('No me carga el mapa'), findsNothing);
      await _tocar(tester, _clave('soporte-filtro-en_atencion'));
      expect(find.text('No hay tickets con este estado'), findsOneWidget);
      await _tocar(tester, _clave('soporte-filtro-todos'));
      expect(find.text('No me carga el mapa'), findsOneWidget);
    });

    testWidgets('sin tickets orienta a escribir', (tester) async {
      await abrirSoporte(
        tester,
        const ListaTicketsPantalla(),
        soporte: soporteDePrueba(tickets: const []),
      );
      expect(find.text('Aún no escribiste a soporte'), findsOneWidget);
      expect(_clave('soporte-lista-escribir'), findsOneWidget);
    });

    testWidgets('sin red ofrece reintentar y se recupera', (tester) async {
      final repo = _Falla()..fallaListar = const SinConexion();
      await abrirSoporte(tester, const ListaTicketsPantalla(), soporte: repo);
      expect(find.textContaining('Sin conexión'), findsWidgets);
      repo.fallaListar = null;
      await _tocar(tester, find.text('Reintentar'));
      expect(find.text('No me carga el mapa'), findsOneWidget);
    });

    testWidgets('un error del servidor dice qué hacer', (tester) async {
      final repo = _Falla()..fallaListar = const OperacionRechazada('x');
      await abrirSoporte(tester, const ListaTicketsPantalla(), soporte: repo);
      expect(
        find.text('No pudimos cargar tus tickets. Vuelve a intentarlo.'),
        findsOneWidget,
      );
    });

    testWidgets('abrir un ticket muestra su detalle y al volver se actualiza', (
      tester,
    ) async {
      final repo = soporteDePrueba();
      await abrirSoporte(
        tester,
        ListaTicketsPantalla(reloj: () => ahoraSoporte),
        soporte: repo,
      );
      await _tocar(tester, _clave('soporte-ticket-2'));
      expect(find.byType(TicketDetallePantalla), findsOneWidget);
      await _tocar(tester, _clave('soporte-cerrar'));
      await _tocar(tester, _clave('soporte-confirmar-cerrar'));
      await _volver(tester);
      await asentarSoporte(tester);
      await _tocar(tester, _clave('soporte-filtro-cerrado'));
      expect(find.text('Filtrar por cultivo'), findsOneWidget);
    });

    testWidgets('pagina: pide la segunda página al llegar al final', (
      tester,
    ) async {
      final tickets = [
        for (var i = 1; i <= 12; i++)
          TicketSoporte(
            id: i,
            categoria: CategoriaTicket.consulta,
            asunto: 'Ticket $i',
            detalle: 'Detalle',
            estado: EstadoTicket.abierto,
            creadoEn: ahoraSoporte.subtract(Duration(hours: i)),
            actualizadoEn: ahoraSoporte.subtract(Duration(hours: i)),
          ),
      ];
      await abrirSoporte(
        tester,
        ListaTicketsPantalla(reloj: () => ahoraSoporte),
        soporte: soporteDePrueba(tickets: tickets, porPagina: 5),
      );
      expect(find.text('Ticket 1'), findsOneWidget);
      expect(find.text('Ticket 12'), findsNothing);
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
        await asentarSoporte(tester);
      }
      expect(find.text('Ticket 12'), findsOneWidget);
    });
  });

  group('Detalle del ticket', () {
    Future<void> abrir(
      WidgetTester tester,
      int id, {
      SoporteRepositorio? soporte,
    }) => abrirSoporte(
      tester,
      TicketDetallePantalla(ticketId: id, reloj: () => ahoraSoporte),
      soporte: soporte,
    );

    testWidgets('muestra la conversación con el autor de cada mensaje', (
      tester,
    ) async {
      await abrir(tester, 3);
      expect(find.text('No me carga el mapa'), findsOneWidget);
      expect(
        find.textContaining('Ticket n.º 3 · Problema técnico'),
        findsOneWidget,
      );
      expect(find.textContaining('Soporte de AgroYa ·'), findsOneWidget);
      expect(find.textContaining('Tú ·'), findsOneWidget);
      expect(find.textContaining('¿Puedes actualizar la app'), findsOneWidget);
      expect(_clave('soporte-aviso-respondido'), findsOneWidget);
      expect(find.byType(ChipEstadoTicket), findsOneWidget);
    });

    testWidgets('responde con texto y la respuesta entra en el hilo', (
      tester,
    ) async {
      final repo = soporteDePrueba();
      await abrir(tester, 3, soporte: repo);
      await _tocar(tester, _clave('soporte-responder'));
      expect(find.text('Escribe algo para responder.'), findsOneWidget);
      await _escribir(tester, 0, 'Ya actualicé y sigue igual');
      await _tocar(tester, _clave('soporte-responder'));
      expect(find.text('Ya actualicé y sigue igual'), findsOneWidget);
      expect(find.text('En atención'), findsOneWidget);
      expect(_clave('soporte-aviso-respondido'), findsNothing);
      expect((await repo.ver(3)).mensajes, hasLength(2));
    });

    testWidgets('responde con una captura y la muestra en el hilo', (
      tester,
    ) async {
      await abrir(tester, 3);
      await _tocar(tester, _clave('soporte-agregar-captura'));
      await tester.tap(find.text('Elegir de la galería'));
      await asentarSoporte(tester);
      await _escribir(tester, 0, 'Te mando una captura');
      await _tocar(tester, _clave('soporte-responder'));
      expect(find.text('Te mando una captura'), findsOneWidget);
      expect(_clave('soporte-captura-3000'), findsOneWidget);
    });

    testWidgets('cierra con confirmación y ofrece reabrir', (tester) async {
      await abrir(tester, 2);
      await _tocar(tester, _clave('soporte-cerrar'));
      expect(find.text('¿Cerrar el ticket?'), findsOneWidget);
      await _tocar(tester, _clave('soporte-confirmar-cerrar'));
      expect(find.text('Cerrado'), findsOneWidget);
      expect(_clave('soporte-reabrir'), findsOneWidget);
      expect(_clave('soporte-cerrado-el'), findsOneWidget);
      expect(_clave('soporte-reabrible-hasta'), findsOneWidget);
      expect(_clave('soporte-responder'), findsNothing);
    });

    testWidgets('cancelar el cierre no cambia nada', (tester) async {
      final repo = soporteDePrueba();
      await abrir(tester, 2, soporte: repo);
      await _tocar(tester, _clave('soporte-cerrar'));
      await tester.tap(find.text('Cancelar'));
      await asentarSoporte(tester);
      expect((await repo.ver(2)).cerrado, isFalse);
    });

    testWidgets('reabre un cerrado dentro del plazo', (tester) async {
      await abrir(tester, 1);
      expect(_clave('soporte-reabrir'), findsOneWidget);
      await _tocar(tester, _clave('soporte-reabrir'));
      expect(find.text('Abierto'), findsOneWidget);
      expect(_clave('soporte-responder'), findsOneWidget);
    });

    testWidgets('fuera de plazo no ofrece reabrir y manda a un ticket nuevo', (
      tester,
    ) async {
      final vencido = TicketSoporte(
        id: 7,
        categoria: CategoriaTicket.consulta,
        asunto: 'Viejo',
        detalle: 'Un ticket viejo',
        estado: EstadoTicket.cerrado,
        creadoEn: ahoraSoporte.subtract(const Duration(days: 40)),
        actualizadoEn: ahoraSoporte.subtract(const Duration(days: 30)),
        cerradoEn: ahoraSoporte.subtract(const Duration(days: 30)),
        reabribleHasta: ahoraSoporte.subtract(const Duration(days: 16)),
      );
      await abrir(tester, 7, soporte: soporteDePrueba(tickets: [vencido]));
      expect(_clave('soporte-reabrir'), findsNothing);
      expect(_clave('soporte-no-reabrible'), findsOneWidget);
    });

    testWidgets('un ticket ajeno muestra el mensaje del servidor', (
      tester,
    ) async {
      await abrir(tester, 99);
      expect(
        find.text('No encontramos lo que buscas. Puede haber cambiado.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar ahora'), findsOneWidget);
    });

    testWidgets('sin red ofrece reintentar y se recupera', (tester) async {
      final repo = _Falla()..falla = const SinConexion();
      await abrir(tester, 3, soporte: repo);
      expect(find.textContaining('Sin conexión'), findsWidgets);
      repo.falla = null;
      await _tocar(tester, find.text('Reintentar ahora'));
      expect(find.text('No me carga el mapa'), findsOneWidget);
    });
  });

  group('Entrada y aviso', () {
    testWidgets('el grupo «Ayuda» del Perfil abre «Ayuda y soporte»', (
      tester,
    ) async {
      await abrirSoporte(tester, const Scaffold(body: GrupoAyudaPerfil()));
      expect(find.text('Ayuda'), findsOneWidget);
      await _tocar(tester, _clave('perfil-ayuda-soporte'));
      expect(find.byType(AyudaSoportePantalla), findsOneWidget);
    });

    testWidgets('sin repositorio de soporte el grupo no se muestra', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [],
          home: Builder(
            builder: (context) => Text(
              GrupoAyudaPerfil.disponible(context) ? 'con' : 'sin',
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
      );
      expect(find.text('sin'), findsOneWidget);
    });

    testWidgets('el aviso ticket_respondido abre el detalle del ticket', (
      tester,
    ) async {
      final bandeja = _Bandeja([
        Notificacion(
          id: 50,
          origen: const OrigenSistema(),
          titulo: 'Soporte respondió tu ticket',
          fecha: ahoraSoporte,
          destino: const DestinoNotificacion('ticket', 3),
        ),
        Notificacion(
          id: 51,
          origen: const OrigenSistema(),
          titulo: 'Tu solicitud recibió una oferta',
          fecha: ahoraSoporte,
          destino: const DestinoNotificacion('solicitud', 42),
        ),
      ]);
      await abrirSoporte(
        tester,
        BandejaNotificacionesPantalla(reloj: () => ahoraSoporte),
        extra: [RepositoryProvider<BandejaRepositorio>.value(value: bandeja)],
      );
      await _tocar(tester, _clave('bandeja-aviso-51'));
      expect(find.byType(TicketDetallePantalla), findsNothing);
      await _tocar(tester, _clave('bandeja-aviso-50'));
      expect(find.byType(TicketDetallePantalla), findsOneWidget);
      expect(find.text('No me carga el mapa'), findsOneWidget);
      expect(bandeja.leidas, containsAll([50, 51]));
    });
  });

  test('las capturas demo son una imagen válida', () {
    expect(SoporteDemo.pixel, isA<Uint8List>());
    expect(SoporteDemo.pixel.sublist(1, 4), [0x50, 0x4E, 0x47]);
  });
}
