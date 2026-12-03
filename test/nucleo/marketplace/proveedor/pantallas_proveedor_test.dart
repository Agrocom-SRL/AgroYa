// Pantallas del proveedor (bandeja de ofertas, detalle, perfil y drones) en
// modo campo: comportamiento, legibilidad con el texto al 200 % y goldens.
//
// Cada combinación de pantalla, tamaño y escala de texto se monta siempre
// (un desborde de layout hace fallar la prueba en cualquier plataforma); la
// comparación contra el golden solo corre en macOS, donde se generan las
// referencias (`flutter test --update-goldens`).

import 'dart:io' show Platform;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agrocom_field/l10n/app_localizations.dart';

import 'package:agrocom_field/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/demo/almacen_demo_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/di/dependencias_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/domain/drones_repositorio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/presentation/drones_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/data/perfil_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/presentation/perfil_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';

final bool _conGoldens = Platform.isMacOS;

const _telefonoChico = Size(360, 640);
const _telefonoGrande = Size(412, 915);

/// Las cuatro combinaciones que exige el sistema visual (§11).
const _matriz = [
  (_telefonoChico, 1.0),
  (_telefonoChico, 2.0),
  (_telefonoGrande, 1.0),
  (_telefonoGrande, 2.0),
];

String _sufijo(Size t, double escala) =>
    '${t.width.toInt()}x${t.height.toInt()}_x${escala.toInt()}';

class _PerfilEnRevision extends PerfilDemo {
  _PerfilEnRevision(super.almacen, this._base);

  final Proveedor _base;

  @override
  Future<Proveedor> perfil() async => Proveedor(
    id: _base.id,
    nombre: _base.nombre,
    tipo: TipoProveedor.independiente,
    calificacion: 0,
    serviciosCompletados: 0,
    zonas: _base.zonas,
    aprobacion: EstadoAprobacion.pendiente,
    documentos: const [
      DocumentoProveedor(nombre: 'Selfie', estado: EstadoDocumento.enRevision),
      DocumentoProveedor(
        nombre: 'Cédula de identidad, anverso',
        estado: EstadoDocumento.rechazado,
        motivoRechazo: 'La foto sale borrosa.',
      ),
      DocumentoProveedor(
        nombre: 'Cédula de identidad, reverso',
        estado: EstadoDocumento.enRevision,
      ),
    ],
  );

  @override
  Future<ResumenCalificaciones> calificaciones({int pagina = 1}) async =>
      const ResumenCalificaciones(promedio: 0, total: 0, recientes: []);

  @override
  Future<MetricasProveedor> metricas() async => MetricasProveedor(
    serviciosCompletados: 0,
    hectareasAtendidas: Decimal.zero,
    tasaAceptacion: 0,
    tasaCancelacion: 0,
  );

  @override
  Future<List<HectareasMensuales>> hectareasPorMes() async => const [];
}

class _SinDrones implements DronesRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Stream<List<Dron>> observar() => Stream.value(const []);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var ahora = DateTime(2026, 11, 23, 9);
  late AlmacenDemoProveedor almacen;
  late DependenciasProveedor deps;

  setUpAll(() async {
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  setUp(() {
    ahora = DateTime(2026, 11, 23, 9);
    almacen = AlmacenDemoProveedor(datos: DatosDemo(reloj: () => ahora));
    deps = DependenciasProveedor.demo(almacen);
  });

  /// Monta [pantalla] con el tema de modo campo, como en el shell del flavor.
  Future<void> montar(
    WidgetTester tester,
    Widget pantalla, {
    Size tamano = _telefonoGrande,
    double escala = 1.0,
    DependenciasProveedor? dependencias,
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
        theme: AgrocomThemeCampo.construir(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: (dependencias ?? deps).proveer(child: child!),
        ),
        home: Scaffold(body: SafeArea(child: pantalla)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> golden(WidgetTester tester, String nombre) async {
    if (!_conGoldens) return;
    // Las fotos se decodifican fuera del reloj de la prueba: se esperan.
    await tester.runAsync(() async {
      for (final elemento in find.byType(Image).evaluate()) {
        await precacheImage((elemento.widget as Image).image, elemento);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  Finder lista() => find.byType(Scrollable).first;

  /// Lleva [destino] a la vista: lo construye desplazando la lista y lo
  /// centra para que un toque le pegue.
  Future<void> irA(WidgetTester tester, Finder destino) async {
    await tester.scrollUntilVisible(destino, 200, scrollable: lista());
    await Scrollable.ensureVisible(tester.element(destino), alignment: 0.5);
    await tester.pump();
  }

  group('Perfil del proveedor', () {
    testWidgets('muestra aprobación, métricas y documentos', (tester) async {
      await montar(tester, PerfilPantalla(reloj: () => ahora));
      expect(find.text('Rodrigo Sandoval Justiniano'), findsOneWidget);
      expect(find.bySemanticsLabel('Estado: Aprobado'), findsWidgets);
      // Aprobado es solo la insignia de la cabecera: sin cuadro ni texto.
      expect(find.text('Estás habilitado para recibir ofertas.'), findsNothing);
      // Lo que ya no vive en el perfil.
      expect(find.byKey(const Key('perfil-documentos-accion')), findsNothing);
      expect(find.text('Hectáreas por mes'), findsNothing);
      expect(find.text('Zonas de cobertura'), findsNothing);
      expect(find.text('11.847'), findsOneWidget);
      expect(find.text('Mi equipo'), findsNothing);
    });

    testWidgets(
      'Calificaciones, Documentos y Hectáreas y zonas abren su página',
      (tester) async {
        await montar(tester, PerfilPantalla(reloj: () => ahora));

        await irA(tester, find.byKey(const Key('perfil-calificaciones')));
        await tester.tap(find.byKey(const Key('perfil-calificaciones')));
        await tester.pumpAndSettle();
        expect(find.text('128 calificaciones'), findsOneWidget);
        expect(find.bySemanticsLabel('5 estrellas: 108'), findsOneWidget);
        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        await irA(tester, find.byKey(const Key('perfil-documentos')));
        await tester.tap(find.byKey(const Key('perfil-documentos')));
        await tester.pumpAndSettle();
        // Solo selfie y cédula (anverso y reverso), sin aviso de alerta.
        expect(find.text('Selfie'), findsOneWidget);
        expect(find.text('Cédula de identidad, anverso'), findsOneWidget);
        expect(find.text('Cédula de identidad, reverso'), findsOneWidget);
        expect(find.text('Licencia de conducir'), findsNothing);
        expect(find.byKey(const Key('perfil-documentos-accion')), findsNothing);
        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        // Hectáreas y zonas es una fila de «Mi trabajo», no del menú ⋮.
        await irA(tester, find.byKey(const Key('perfil-actividad')));
        await tester.tap(find.byKey(const Key('perfil-actividad')));
        await tester.pumpAndSettle();
        expect(find.text('Hectáreas por mes'), findsOneWidget);
        expect(find.text('Zonas de cobertura'), findsOneWidget);
      },
    );

    testWidgets('un perfil en revisión explica que todavía no opera', (
      tester,
    ) async {
      final enRevision = DependenciasProveedor(
        negociacion: deps.negociacion,
        contratos: deps.contratos,
        drones: deps.drones,
        perfil: _PerfilEnRevision(almacen, almacen.operador),
        fotoPerfil: deps.fotoPerfil,
        preparadorFoto: deps.preparadorFoto,
        push: deps.push,
      );
      await montar(
        tester,
        PerfilPantalla(reloj: () => ahora),
        dependencias: enRevision,
        tamano: _telefonoChico,
      );
      expect(find.bySemanticsLabel('Estado: En revisión'), findsWidgets);
      expect(
        find.textContaining('Un administrador está revisando'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('perfil-documentos-accion')), findsNothing);
      await golden(tester, 'perfil_en_revision_360x640_x1');
      await irA(tester, find.text('Todavía sin calificaciones'));
      expect(find.text('Todavía sin calificaciones'), findsOneWidget);

      // Los documentos y sus avisos viven en su página, no en el perfil.
      expect(find.textContaining('La foto sale borrosa'), findsNothing);
    });

    testWidgets('la fila de drones solo aparece si el flavor la pide', (
      tester,
    ) async {
      var abiertos = 0;
      await montar(
        tester,
        PerfilPantalla(reloj: () => ahora, onVerDrones: () => abiertos++),
      );
      final fila = find.byKey(const Key('perfil-ver-drones'));
      await irA(tester, fila);
      expect(find.text('Mis drones'), findsOneWidget);
      // Subtexto de una sola línea con la cantidad.
      expect(find.text('2 drones'), findsOneWidget);
      expect(
        find.descendant(of: fila, matching: find.textContaining('licencia')),
        findsNothing,
      );
      expect(tester.getSize(fila).height, greaterThanOrEqualTo(56));
      await tester.tap(fila);
      expect(abiertos, 1);
    });

    testWidgets('Disponibilidad: tres opciones grandes y cambia a Ocupado', (
      tester,
    ) async {
      await montar(tester, PerfilPantalla(reloj: () => ahora));
      final fila = find.byKey(const Key('perfil-disponibilidad'));
      await irA(tester, fila);
      await tester.tap(fila);
      await tester.pumpAndSettle();
      expect(find.byType(OpcionGrandeCampo), findsNWidgets(3));
      for (final o in tester.widgetList(find.byType(OpcionGrandeCampo))) {
        expect(
          tester.getSize(find.byWidget(o)).height,
          greaterThanOrEqualTo(56),
        );
      }
      expect(find.text('Estado actual: Disponible'), findsOneWidget);
      await tester.tap(find.byKey(const Key('disponibilidad-ocupado')));
      await tester.pumpAndSettle();
      expect(find.text('Estado actual: Ocupado'), findsOneWidget);
      expect(
        tester
            .widget<OpcionGrandeCampo>(
              find.byKey(const Key('disponibilidad-ocupado')),
            )
            .seleccionada,
        isTrue,
      );
    });

    testWidgets('Mi trabajo y Actividad, como en el perfil del cliente', (
      tester,
    ) async {
      await montar(tester, PerfilPantalla(reloj: () => ahora));
      expect(find.byType(SliverCabeceraPerfilCampo), findsOneWidget);
      await irA(tester, find.byKey(const Key('perfil-calificaciones')));
      final grupos = tester
          .widgetList<GrupoFilasCampo>(find.byType(GrupoFilasCampo))
          .map((g) => g.titulo)
          .toList();
      expect(
        grupos,
        containsAllInOrder(['Mi cuenta', 'Mi trabajo', 'Actividad']),
      );
    });

    for (final (tamano, escala) in _matriz) {
      final id = _sufijo(tamano, escala);
      testWidgets('se lee completo en $id', (tester) async {
        await montar(
          tester,
          PerfilPantalla(reloj: () => ahora),
          tamano: tamano,
          escala: escala,
        );
        await golden(tester, 'perfil_$id');
        await tester.drag(lista(), const Offset(0, -6000));
        await tester.pump();
      });
    }

    testWidgets('golden: calificaciones', (tester) async {
      await montar(tester, PerfilPantalla(reloj: () => ahora));
      await irA(tester, find.byKey(const Key('perfil-calificaciones')));
      await tester.tap(find.byKey(const Key('perfil-calificaciones')));
      await tester.pumpAndSettle();
      await golden(tester, 'perfil_calificaciones_412x915_x1');
    });
  });

  group('Mis drones', () {
    testWidgets('muestra estado y ciclos de batería de cada dron', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      expect(find.text('2 drones registrados'), findsOneWidget);
      expect(find.text('DJI Agras T50'), findsOneWidget);
      expect(find.bySemanticsLabel('Estado: Disponible'), findsOneWidget);
      expect(find.bySemanticsLabel('Estado: En servicio'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Batería: 318 de 400 ciclos, 80 por')),
        findsOneWidget,
      );
      expect(
        find.text('Quedan 82 ciclos. Planifica el recambio.'),
        findsOneWidget,
      );
      // El de batería por agotarse va primero.
      final t40 = tester.getTopLeft(find.text('DJI Agras T40')).dy;
      final t50 = tester.getTopLeft(find.text('DJI Agras T50')).dy;
      expect(t40, lessThan(t50));
    });

    testWidgets('cada dron es una tarjeta con la foto de su modelo', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      // Página del perfil: cabecera verde con el título, sin AppBar.
      expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      final fotos = tester
          .widgetList<ImagenRedCampo>(find.byType(ImagenRedCampo))
          .map((i) => i.referencia)
          .toSet();
      expect(fotos, contains(ImagenesCampo.dronAgrasT50));
      expect(fotos, contains(ImagenesCampo.dronEnTierra));
    });

    testWidgets('sin drones explica qué hace falta', (tester) async {
      final sinDrones = DependenciasProveedor(
        negociacion: deps.negociacion,
        contratos: deps.contratos,
        drones: _SinDrones(),
        perfil: deps.perfil,
        fotoPerfil: deps.fotoPerfil,
        preparadorFoto: deps.preparadorFoto,
        push: deps.push,
      );
      await montar(tester, const DronesPantalla(), dependencias: sinDrones);
      expect(find.text('Todavía no registraste drones'), findsOneWidget);
      expect(find.textContaining('podrás recibir ofertas'), findsOneWidget);
    });

    for (final (tamano, escala) in _matriz) {
      final id = _sufijo(tamano, escala);
      testWidgets('se lee completa en $id', (tester) async {
        await montar(
          tester,
          const DronesPantalla(),
          tamano: tamano,
          escala: escala,
        );
        await golden(tester, 'drones_$id');
        await tester.drag(lista(), const Offset(0, -3000));
        await tester.pump();
      });
    }
  });
}
