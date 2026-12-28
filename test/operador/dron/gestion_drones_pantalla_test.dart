// «Mis drones» con gestión: el «+» ámbar, el alta con fotos, la corrección, el
// reenvío tras un rechazo, el solo lectura y los estados (cargando, vacío,
// error), también a 360 x 640 con el texto al 200 %.
//
// Cada combinación se monta siempre (un desborde hace fallar la prueba en
// cualquier plataforma); la comparación contra el golden solo corre en macOS.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    show DatosDron;
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/dron_formulario_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/dron/presentation/foto_dron_remota.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';
import 'dobles_drones.dart';

final bool _conGoldens = Platform.isMacOS;

const _chico = Size(360, 640);
const _grande = Size(412, 915);

/// Rechazado, en revisión y aprobado: los tres estados de revisión.
List<Dron> _tres() => [
  dronDePrueba(
    '1',
    aprobacion: EstadoAprobacion.rechazado,
    motivo: 'Las fotos no se ven bien.',
    modelo: 'Agras T50',
    fotos: const [
      FotoDelDron(id: 11, estado: EstadoFotoDron.rechazada, motivo: 'Borrosa'),
    ],
  ),
  dronDePrueba(
    '2',
    aprobacion: EstadoAprobacion.pendiente,
    modelo: 'Mavic 3M',
    marca: 'DJI',
  ),
  dronDePrueba('3', modelo: 'T25', marca: 'XAG'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DronesFalso repo;
  late AlmacenDemoProveedor almacen;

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
    almacen = AlmacenDemoProveedor(datos: DatosDemo());
    repo = DronesFalso(_tres());
    FotoDronRemota.limpiarCache();
  });

  Future<void> montar(
    WidgetTester tester,
    Widget pantalla, {
    DronesRepositorio? drones,
    Size tamano = _grande,
    double escala = 1.0,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final base = DependenciasProveedor.demo(almacen);
    final deps = DependenciasProveedor(
      negociacion: base.negociacion,
      contratos: base.contratos,
      drones: drones ?? repo,
      perfil: base.perfil,
      fotoPerfil: base.fotoPerfil,
      preparadorFoto: preparadorDePrueba(),
      push: base.push,
    );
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
          child: deps.proveer(child: child!),
        ),
        home: pantalla,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> golden(WidgetTester tester, String nombre) async {
    if (!_conGoldens) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  /// Lleva [destino] a la vista y espera a que el desplazamiento termine.
  Future<void> ver(WidgetTester tester, Finder destino) async {
    await tester.ensureVisible(destino);
    await tester.pumpAndSettle();
  }

  Finder campo(String clave) => find.descendant(
    of: find.byKey(Key('dron-campo-$clave')),
    matching: find.byType(TextFormField),
  );

  Future<void> escribir(WidgetTester tester, String clave, String texto) async {
    await ver(tester, campo(clave));
    await tester.enterText(campo(clave), texto);
  }

  Future<void> llenar(WidgetTester tester) async {
    await escribir(tester, 'marca', 'DJI');
    await escribir(tester, 'modelo', 'Agras T40');
    await escribir(tester, 'capacidad_tanque_l', '40,5');
  }

  /// Agrega una foto de la galería desde su página individual y vuelve.
  Future<void> galeria(WidgetTester tester) async {
    final b = find.byKey(const Key('dron-foto-agregar'));
    await ver(tester, b);
    await tester.tap(b);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dron-foto-accion')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dron-foto-galeria')));
    await tester.pumpAndSettle();
    expect(find.text('En revisión'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> enviar(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('dron-enviar')));
    await tester.pumpAndSettle();
  }

  group('lista', () {
    testWidgets(
      'el «+» es un ícono ámbar en la cabecera, no un botón flotante',
      (tester) async {
        await montar(tester, const DronesPantalla());
        final mas = find.byKey(const Key('drones-agregar'));
        expect(mas, findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(
          find.descendant(of: find.byType(CabeceraVerdeCampo), matching: mas),
          findsOneWidget,
        );
        expect(find.byTooltip('Agregar dron'), findsOneWidget);
        // Círculo ámbar de la paleta, con objetivo táctil de 56 dp.
        final ctx = tester.element(mas);
        final circulo = tester.widget<Material>(
          find.descendant(of: mas, matching: find.byType(Material)).first,
        );
        expect(circulo.color, ctx.paleta.ambar);
        final caja = tester.getSize(mas);
        expect(caja.shortestSide, greaterThanOrEqualTo(56));
      },
    );

    testWidgets(
      'el dron sin aprobar dice su revisión y el rechazado su motivo',
      (tester) async {
        await montar(tester, const DronesPantalla());
        expect(
          find.byKey(const Key('dron-estado-aprobacion')),
          findsNWidgets(2),
        );
        expect(find.text('Rechazado'), findsWidgets);
        expect(find.text('En revisión'), findsWidgets);
        expect(
          find.text('Motivo del rechazo: Las fotos no se ven bien.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('una sola pastilla: «Principal», o la revisión si no está '
        'aprobado', (tester) async {
      repo = DronesFalso([
        dronDePrueba('1', principal: true),
        dronDePrueba('2'),
        dronDePrueba('3', aprobacion: EstadoAprobacion.suspendido),
      ]);
      await montar(tester, const DronesPantalla());
      List<String> pastillas(String id) => [
        for (final chip in tester.widgetList<ChipEstadoMarketplace>(
          find.descendant(
            of: find.byKey(ValueKey('dron-$id')),
            matching: find.byType(ChipEstadoMarketplace),
          ),
        ))
          chip.etiqueta,
      ];
      expect(pastillas('1'), ['Principal']);
      expect(pastillas('2'), isEmpty);
      expect(pastillas('3'), ['Suspendido']);
    });

    testWidgets(
      'solo los pendientes y rechazados se corrigen; del aprobado se abren '
      'sus fotos',
      (tester) async {
        await montar(tester, const DronesPantalla());
        expect(find.byKey(const Key('dron-corregir-1')), findsOneWidget);
        expect(find.text('Corregir y reenviar'), findsOneWidget);
        expect(find.byKey(const Key('dron-corregir-2')), findsOneWidget);
        expect(find.byKey(const Key('dron-corregir-3')), findsNothing);
        expect(find.byKey(const Key('dron-fotos-3')), findsOneWidget);
      },
    );

    testWidgets('en solo lectura no hay «+» ni edición', (tester) async {
      await montar(tester, const DronesPantalla(soloLectura: true));
      expect(find.byKey(const Key('drones-agregar')), findsNothing);
      expect(find.byKey(const Key('dron-corregir-1')), findsNothing);
      expect(find.byKey(const Key('dron-corregir-2')), findsNothing);
      expect(find.byKey(const Key('dron-fotos-3')), findsNothing);
      // Igual ve la revisión de los que no están aprobados.
      expect(find.byKey(const Key('dron-estado-aprobacion')), findsNWidgets(2));
    });

    testWidgets('sin drones invita a agregar el primero', (tester) async {
      repo = DronesFalso();
      await montar(tester, const DronesPantalla());
      expect(find.text('Todavía no registraste drones'), findsOneWidget);
      expect(find.text('Agregar mi dron'), findsOneWidget);
      await tester.tap(find.text('Agregar mi dron'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dron-enviar')), findsOneWidget);
    });

    testWidgets('sin drones y solo lectura no ofrece agregar', (tester) async {
      repo = DronesFalso();
      await montar(tester, const DronesPantalla(soloLectura: true));
      expect(find.text('Agregar mi dron'), findsNothing);
      expect(find.textContaining('Sin un dron aprobado'), findsOneWidget);
    });

    testWidgets('error: dice qué pasó y reintenta', (tester) async {
      repo.fallaLectura = true;
      await montar(tester, const DronesPantalla());
      expect(find.text('No pudimos cargar tus drones'), findsOneWidget);
      repo.fallaLectura = false;
      await tester.tap(find.byKey(const ValueKey('estado-reintentar')));
      await tester.pumpAndSettle();
      expect(find.text('3 drones registrados'), findsOneWidget);
    });

    testWidgets('cargando muestra el esqueleto de las tarjetas', (
      tester,
    ) async {
      final lento = _Lento();
      await montar(tester, const DronesPantalla(), drones: lento);
      // Aún sin respuesta: esqueleto con la forma de la tarjeta.
      await tester.pump();
      expect(find.byType(EsqueletoTarjetaDron), findsWidgets);
      lento.completar([dronDePrueba('9')]);
      await tester.pumpAndSettle();
      expect(find.byType(EsqueletoTarjetaDron), findsNothing);
    });
  });

  group('dron principal (ADR 0064)', () {
    final usar2 = find.byKey(const Key('dron-usar-principal-2'));

    setUp(() {
      repo = DronesFalso([
        dronDePrueba('1', principal: true),
        dronDePrueba('2', modelo: 'Agras T50'),
        dronDePrueba('3', aprobacion: EstadoAprobacion.pendiente),
      ]);
    });

    testWidgets('marca el principal y ofrece cambiarlo solo en los demás '
        'aprobados', (tester) async {
      await montar(tester, const DronesPantalla());
      expect(find.byKey(const Key('dron-principal-1')), findsOneWidget);
      expect(find.byKey(const Key('dron-principal-2')), findsNothing);
      expect(find.text('Usar como principal'), findsOneWidget);
      expect(usar2, findsOneWidget);
      expect(
        find.byKey(const Key('drones-principal-explicacion')),
        findsOneWidget,
      );
      // El que está en revisión no bloquea al resto.
      expect(
        find.byKey(const Key('dron-solo-este-en-revision')),
        findsOneWidget,
      );
    });

    testWidgets('al elegir otro, la marca se mueve y se confirma', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      await ver(tester, usar2);
      await tester.tap(usar2);
      await tester.pumpAndSettle();
      expect(repo.llamadas, ['principal:2']);
      expect(find.text('Ahora ofertas con DJI Agras T50.'), findsOneWidget);
      expect(find.byKey(const Key('dron-principal-2')), findsOneWidget);
      expect(find.byKey(const Key('dron-principal-1')), findsNothing);
    });

    testWidgets('sin señal lo dice en ese dron y la marca no se mueve', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      repo.falla = const SinConexion();
      await ver(tester, usar2);
      await tester.tap(usar2);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dron-principal-falla')), findsOneWidget);
      expect(find.textContaining('Sin conexión.'), findsOneWidget);
      expect(find.byKey(const Key('dron-principal-1')), findsOneWidget);
      expect(usar2, findsOneWidget);
    });

    testWidgets('con un solo dron aprobado no hay nada que elegir', (
      tester,
    ) async {
      repo.drones.removeAt(1);
      await montar(tester, const DronesPantalla());
      expect(find.byKey(const Key('dron-principal-1')), findsOneWidget);
      expect(find.text('Usar como principal'), findsNothing);
      expect(
        find.byKey(const Key('drones-principal-explicacion')),
        findsNothing,
      );
    });

    testWidgets('en solo lectura se ve la marca, sin acción', (tester) async {
      await montar(tester, const DronesPantalla(soloLectura: true));
      expect(find.byKey(const Key('dron-principal-1')), findsOneWidget);
      expect(find.text('Usar como principal'), findsNothing);
    });

    for (final (tamano, escala) in [(_chico, 1.0), (_chico, 2.0)]) {
      final id = '360x640_x${escala.toInt()}';
      testWidgets('golden: elegir el principal, $id', (tester) async {
        await montar(
          tester,
          const DronesPantalla(),
          tamano: tamano,
          escala: escala,
        );
        await golden(tester, 'drones_principal_$id');
        await ver(tester, find.byKey(const Key('dron-principal-1')));
        await golden(tester, 'drones_marca_principal_$id');
        await ver(tester, usar2);
        await golden(tester, 'drones_usar_principal_$id');
        await ver(tester, find.byKey(const Key('dron-estado-aprobacion')));
        await golden(tester, 'drones_en_revision_$id');
      });
    }
  });

  group('alta', () {
    testWidgets('el formulario pide marca, modelo y capacidad, y fotos '
        'libres', (tester) async {
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      expect(find.text('Agregar dron'), findsWidgets);
      for (final c in ['marca', 'modelo', 'capacidad_tanque_l']) {
        expect(find.byKey(Key('dron-campo-$c')), findsOneWidget);
      }
      for (final c in ['numero_serie', 'anio', 'ancho_pasada_m']) {
        expect(find.byKey(Key('dron-campo-$c')), findsNothing);
      }
      // Ni serie, ni placa, ni datos de registro del dron en ningún texto.
      expect(
        find.textContaining(RegExp('serie|placa|Año|pasada')),
        findsNothing,
      );
      // Las fotos van después de crear el dron (ADR 0063).
      expect(find.byKey(const Key('dron-foto-agregar')), findsNothing);
      expect(find.textContaining('Primero registra tu dron'), findsOneWidget);
      await golden(tester, 'dron_alta_412x915_x1');
    });

    testWidgets('registra con las fotos y queda «En revisión»', (tester) async {
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await llenar(tester);
      await enviar(tester);
      await galeria(tester);
      await galeria(tester);
      expect(find.text('Agregar otra foto'), findsOneWidget);
      expect(find.text('Foto 2'), findsOneWidget);

      expect(repo.llamadas, ['registrar', 'subir:n50', 'subir:n50']);
      expect(repo.ultimosDatos!.capacidadTanqueL.toString(), '40.5');
      expect(find.text('Dron en revisión'), findsOneWidget);
      await golden(tester, 'dron_alta_listo_412x915_x1');

      // «Listo» vuelve a la lista, que ya trae el dron nuevo.
      await tester.tap(find.byKey(const Key('dron-listo')));
      await tester.pumpAndSettle();
      expect(find.text('4 drones registrados'), findsOneWidget);
    });

    testWidgets('sin ninguna foto igual registra el dron (ADR 0063)', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await llenar(tester);
      await enviar(tester);
      expect(repo.llamadas, ['registrar']);
      expect(find.text('Dron en revisión'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dron-listo')));
      await tester.pumpAndSettle();
      expect(find.text('4 drones registrados'), findsOneWidget);
    });

    testWidgets('campos vacíos o inválidos no se envían', (tester) async {
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await escribir(tester, 'capacidad_tanque_l', '0');
      await enviar(tester);
      expect(repo.llamadas, isEmpty);
      expect(find.text('Este dato es obligatorio.'), findsWidgets);
    });

    testWidgets('un 422 por campo se muestra en el campo', (tester) async {
      repo.falla = const OperacionRechazada(
        'Datos inválidos.',
        codigo: 422,
        errores: {'capacidad_tanque_l': 'La capacidad debe ser mayor a 0.'},
      );
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await llenar(tester);
      await enviar(tester);
      expect(find.text('Dron en revisión'), findsNothing);
      await ver(tester, campo('capacidad_tanque_l'));
      expect(find.text('La capacidad debe ser mayor a 0.'), findsOneWidget);
    });

    testWidgets('un 409 se muestra como mensaje', (tester) async {
      repo.falla = const OperacionRechazada(
        'El proveedor no admite altas.',
        codigo: 409,
      );
      await montar(tester, const DronesPantalla());
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await llenar(tester);
      await enviar(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('dron-error')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('El proveedor no admite altas.'), findsOneWidget);
    });

    testWidgets('mientras envía hay una capa con progreso', (tester) async {
      final lento = _Lento(listo: true);
      await montar(tester, const DronesPantalla(), drones: lento);
      await tester.tap(find.byKey(const Key('drones-agregar')));
      await tester.pumpAndSettle();
      await llenar(tester);
      await tester.tap(find.byKey(const Key('dron-enviar')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(CapaEnviandoCampo), findsOneWidget);
      expect(find.text('Enviando tu dron…'), findsOneWidget);
      lento.terminarRegistro();
      await tester.pumpAndSettle();
      expect(find.byType(CapaEnviandoCampo), findsNothing);
      expect(find.text('Dron en revisión'), findsOneWidget);
    });
  });

  group('edición', () {
    testWidgets('un dron en revisión se abre con sus datos y se guarda', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      await ver(tester, find.byKey(const Key('dron-corregir-2')));
      await tester.tap(find.byKey(const Key('dron-corregir-2')));
      await tester.pumpAndSettle();
      expect(find.text('Editar dron'), findsWidgets);
      expect(find.text('Mavic 3M'), findsOneWidget);
      await escribir(tester, 'modelo', 'Mavic 3M Pro');
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(repo.llamadas, ['actualizar:2']);
      expect(repo.ultimosDatos!.modelo, 'Mavic 3M Pro');
      expect(find.text('Cambios guardados'), findsOneWidget);
    });

    testWidgets('uno rechazado muestra el motivo y «Corregir y reenviar»', (
      tester,
    ) async {
      repo.fotosPorDron['1'] = [
        const FotoDelDron(
          id: 11,
          estado: EstadoFotoDron.rechazada,
          motivo: 'Borrosa',
        ),
        const FotoDelDron(id: 12, estado: EstadoFotoDron.aprobada),
        const FotoDelDron(id: 13, estado: EstadoFotoDron.enRevision),
      ];
      await montar(tester, const DronesPantalla());
      await ver(tester, find.byKey(const Key('dron-corregir-1')));
      await tester.tap(find.byKey(const Key('dron-corregir-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dron-motivo-rechazo')), findsOneWidget);
      expect(find.text('Corregir dron'), findsWidgets);
      await golden(tester, 'dron_corregir_412x915_x1');
      // La foto aprobada solo se ve.
      await ver(tester, find.byKey(const Key('dron-foto-12')));
      await tester.tap(find.byKey(const Key('dron-foto-12')));
      await tester.pumpAndSettle();
      expect(find.text('Foto 2'), findsWidgets);
      expect(find.byKey(const Key('dron-foto-accion')), findsNothing);
      expect(find.byKey(const Key('dron-foto-quitar')), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // La rechazada dice su motivo y se cambia por otra en su página.
      await ver(tester, find.byKey(const Key('dron-foto-11')));
      await tester.tap(find.byKey(const Key('dron-foto-11')));
      await tester.pumpAndSettle();
      expect(find.text('Foto rechazada: Borrosa'), findsOneWidget);
      await golden(tester, 'dron_foto_rechazada_412x915_x1');
      await tester.tap(find.byKey(const Key('dron-foto-accion')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dron-foto-galeria')));
      await tester.pumpAndSettle();
      expect(find.text('Foto rechazada: Borrosa'), findsNothing);
      expect(find.text('Foto 1'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Corregir y reenviar').last);
      await tester.pumpAndSettle();
      expect(repo.llamadas, [
        'subir:1',
        'borrar:1:11',
        'actualizar:1',
        'reenviar:1',
      ]);
      expect(find.text('Dron reenviado a revisión'), findsOneWidget);
    });

    testWidgets('quitar una foto en revisión pide confirmar y la borra en el '
        'momento', (tester) async {
      repo.fotosPorDron['2'] = [
        const FotoDelDron(id: 21, estado: EstadoFotoDron.enRevision),
      ];
      await montar(tester, const DronesPantalla());
      await ver(tester, find.byKey(const Key('dron-corregir-2')));
      await tester.tap(find.byKey(const Key('dron-corregir-2')));
      await tester.pumpAndSettle();
      final foto = find.byKey(const Key('dron-foto-21'));
      await ver(tester, foto);
      await tester.tap(foto);
      await tester.pumpAndSettle();
      final quitar = find.byKey(const Key('dron-foto-quitar'));
      await ver(tester, quitar);
      await tester.tap(quitar);
      await tester.pumpAndSettle();
      expect(repo.llamadas, isEmpty);
      await tester.tap(find.byKey(const Key('dron-foto-quitar-confirmar')));
      await tester.pumpAndSettle();
      expect(repo.llamadas, ['borrar:2:21']);
      // Vuelve al dron, ya sin esa foto.
      expect(find.text('Editar dron'), findsWidgets);
      expect(foto, findsNothing);
    });

    testWidgets('con el dron aprobado se suben fotos sin tocar sus datos', (
      tester,
    ) async {
      await montar(tester, const DronesPantalla());
      await ver(tester, find.byKey(const Key('dron-fotos-3')));
      await tester.tap(find.byKey(const Key('dron-fotos-3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dron-enviar')), findsNothing);
      await galeria(tester);
      expect(repo.llamadas, ['subir:3']);
      await golden(tester, 'dron_fotos_aprobado_412x915_x1');
    });

    testWidgets('si no es el titular, lo dice y no ofrece subir', (
      tester,
    ) async {
      repo.fallaFotos = const OperacionRechazada('x', codigo: 403);
      await montar(tester, FotosDronPantalla(dron: _tres().last));
      expect(find.byKey(const Key('dron-fotos-solo-titular')), findsOneWidget);
      expect(find.byKey(const Key('dron-foto-agregar')), findsNothing);
    });
  });

  group('modo campo y texto grande', () {
    for (final escala in [1.0, 2.0]) {
      final id = '360x640_x${escala.toInt()}';
      testWidgets('la lista se lee completa en $id', (tester) async {
        await montar(
          tester,
          const DronesPantalla(),
          tamano: _chico,
          escala: escala,
        );
        await golden(tester, 'drones_gestion_$id');
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
        );
        await tester.pump();
      });

      testWidgets('el formulario no desborda en $id', (tester) async {
        await montar(
          tester,
          DronFormularioPantalla(dron: _tres().first),
          tamano: _chico,
          escala: escala,
        );
        await golden(tester, 'dron_formulario_$id');
        final lista = find.byType(Scrollable).first;
        await tester.drag(lista, const Offset(0, -4000));
        await tester.pump();
        await tester.drag(lista, const Offset(0, -4000));
        await tester.pump();
      });
    }

    for (final escala in [1.0, 2.0]) {
      testWidgets('la página de una foto no desborda en 360x640 '
          'x${escala.toInt()}', (tester) async {
        await montar(
          tester,
          FotosDronPantalla(dron: _tres().last),
          tamano: _chico,
          escala: escala,
        );
        final agregar = find.byKey(const Key('dron-foto-agregar'));
        await ver(tester, agregar);
        await tester.tap(agregar);
        await tester.pumpAndSettle();
        await golden(tester, 'dron_foto_nueva_360x640_x${escala.toInt()}');
      });
    }

    testWidgets('los botones de foto y de enviar miden 56 dp o más', (
      tester,
    ) async {
      await montar(
        tester,
        DronFormularioPantalla(dron: _tres().first),
        tamano: _chico,
      );
      final agregar = find.byKey(const Key('dron-foto-agregar'));
      await ver(tester, agregar);
      expect(tester.getSize(agregar).height, greaterThanOrEqualTo(56));
      expect(
        tester.getSize(find.byKey(const Key('dron-enviar'))).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('un solo «Agregar foto» abre la hoja con cámara y galería', (
      tester,
    ) async {
      await montar(tester, FotosDronPantalla(dron: _tres().last));
      final casilla = find.byKey(const Key('dron-foto-agregar'));
      await tester.tap(casilla);
      await tester.pumpAndSettle();
      // Ya no hay dos botones sueltos en la pantalla: los da la hoja.
      expect(find.byKey(const Key('dron-foto-camara')), findsNothing);
      expect(find.byKey(const Key('dron-foto-galeria')), findsNothing);
      final agregar = find.byKey(const Key('dron-foto-accion'));
      await ver(tester, agregar);
      await tester.tap(agregar);
      await tester.pumpAndSettle();
      expect(find.text('Tomar una foto'), findsOneWidget);
      expect(find.text('Elegir de la galería'), findsOneWidget);
      for (final c in ['dron-foto-camara', 'dron-foto-galeria']) {
        expect(
          tester.getSize(find.byKey(Key(c))).height,
          greaterThanOrEqualTo(56),
        );
      }
      expect(find.byKey(const Key('dron-foto-quitar-hoja')), findsNothing);
      await golden(tester, 'dron_hoja_foto_412x915_x1');
    });

    testWidgets('los campos del dron llevan su ícono', (tester) async {
      await montar(tester, const DronFormularioPantalla());
      for (final (c, icono) in [
        ('marca', Icons.precision_manufacturing_outlined),
        ('modelo', Icons.category_outlined),
        ('capacidad_tanque_l', Icons.water_drop_outlined),
      ]) {
        expect(
          find.descendant(
            of: find.byKey(Key('dron-campo-$c')),
            matching: find.byIcon(icono),
          ),
          findsOneWidget,
        );
      }
    });
  });
}

/// Un repositorio cuya lista (y registro) tarda: para ver el esqueleto y la
/// capa de envío.
class _Lento extends DronesFalso {
  _Lento({bool listo = false}) : _lista = Completer<List<Dron>>() {
    if (listo) _lista.complete(const []);
  }

  final Completer<List<Dron>> _lista;
  final _registro = Completer<void>();

  void completar(List<Dron> d) => _lista.complete(d);

  void terminarRegistro() => _registro.complete();

  @override
  Stream<List<Dron>> observar() => Stream.fromFuture(_lista.future);

  @override
  Future<Dron> registrar(DatosDron datos) async {
    await _registro.future;
    return super.registrar(datos);
  }
}
