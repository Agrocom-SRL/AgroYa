// Ayudas de las pruebas de Propiedades y Agregar propiedad: el tema real
// del flavor cliente, las fuentes, el tamaño de pantalla y un repositorio
// controlable.

import 'dart:async';

import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/propiedades/data/propiedades_demo.dart';
import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/solicitar/data/solicitud_demo.dart';
import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';

/// Lunes 23 de noviembre de 2026, 10:00.
DateTime relojFijo() => DateTime(2026, 11, 23, 10);

/// Almacén demo con reloj fijo.
AlmacenDemoCliente almacenPropiedades() =>
    AlmacenDemoCliente(datos: DatosDemo(reloj: relojFijo));

/// Repositorio de propiedades que la prueba controla: delega en la demo y
/// deja fijar el resultado de la carga y del guardado.
class PropiedadesControladas implements PropiedadesRepositorio {
  PropiedadesControladas({AlmacenDemoCliente? almacen})
    : almacen = almacen ?? almacenPropiedades() {
    solicitudes = SolicitudDemo(this.almacen, latencia: Duration.zero);
    demo = PropiedadesDemo(
      solicitudes,
      almacen: this.almacen,
      latencia: Duration.zero,
    );
  }

  final AlmacenDemoCliente almacen;
  late final SolicitudRepositorio solicitudes;
  late final PropiedadesDemo demo;

  /// Con valor, la carga lo devuelve en vez de la demo.
  List<Propiedad>? fijas;

  /// Con valor, la carga falla con este error.
  Object? falloCarga;

  /// Con valor, la carga queda esperando este completador.
  Completer<List<Propiedad>>? pendiente;

  /// Con valor, guardar falla con este error.
  Object? falloGuardar;

  final guardadas = <PropiedadNueva>[];

  /// Lo que se corrigió con «Editar»: el id y los datos nuevos.
  final actualizadas = <(String, PropiedadNueva)>[];

  /// Con valor, actualizar falla con este error.
  Object? falloActualizar;

  /// Con valor, leer una propiedad falla con este error.
  Object? falloPropiedad;

  /// Con valor, leer una propiedad queda esperando este completador.
  Completer<Propiedad>? propiedadPendiente;

  /// Con valor, el catálogo de ubicaciones es éste (por defecto, el de la
  /// demo); [CatalogoUbicaciones.vacio] simula que no cargó.
  CatalogoUbicaciones catalogo = CatalogoUbicaciones.demo;

  /// Cuántas veces se pidió el catálogo.
  var lecturasCatalogo = 0;

  /// Con valor, el catálogo queda esperando este completador.
  Completer<CatalogoUbicaciones>? catalogoPendiente;

  @override
  Future<CatalogoUbicaciones> catalogoUbicaciones() async {
    lecturasCatalogo++;
    final espera = catalogoPendiente;
    if (espera != null) return espera.future;
    return catalogo;
  }

  @override
  Future<PaginaDe<Propiedad>> propiedades({Object? desde}) async {
    final p = pendiente;
    if (p != null) return PaginaDe.unica(await p.future);
    final f = falloCarga;
    if (f != null) throw f;
    final lista = fijas;
    if (lista != null) return PaginaDe.unica(lista);
    return demo.propiedades(desde: desde);
  }

  @override
  Future<Propiedad> propiedad(String id) async {
    final espera = propiedadPendiente;
    if (espera != null) return espera.future;
    final f = falloPropiedad;
    if (f != null) throw f;
    for (final p in fijas ?? const <Propiedad>[]) {
      if (p.id == id) return p;
    }
    return demo.propiedad(id);
  }

  @override
  Future<Propiedad> actualizar(String id, PropiedadNueva datos) async {
    actualizadas.add((id, datos));
    final f = falloActualizar;
    if (f != null) throw f;
    return demo.actualizar(id, datos);
  }

  @override
  Future<Propiedad> guardar(PropiedadNueva nueva) async {
    guardadas.add(nueva);
    final f = falloGuardar;
    if (f != null) throw f;
    return demo.guardar(nueva);
  }
}

Future<void> cargarFuentesPropiedades() async {
  Future<void> cargar(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await cargar('Manrope', 'assets/fonts/Manrope.ttf');
  await cargar('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await cargar('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

/// Fija el tamaño lógico de la pantalla, el texto y el movimiento reducido,
/// (el mapa muestra su tarjeta «Mapa no disponible»).
void prepararPantallaPropiedades(
  WidgetTester tester, {
  Size tamano = const Size(360, 780),
  double escala = 1,
}) {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  final plataforma = tester.platformDispatcher;
  plataforma.textScaleFactorTestValue = escala;
  plataforma.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(() {
    tester.view.reset();
    plataforma.clearAllTestValues();
  });
}

/// App mínima del flavor cliente (tema claro del cliente) con los
/// repositorios de propiedades y de solicitud.
Widget envolverPropiedades({
  required PropiedadesControladas repositorio,
  required Widget child,
  bool conScaffold = true,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  FotosTerrenoRepositorio? fotos,
}) {
  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<PropiedadesRepositorio>.value(value: repositorio),
      RepositoryProvider<SolicitudRepositorio>.value(
        value: repositorio.solicitudes,
      ),
      RepositoryProvider<FotosTerrenoRepositorio>.value(
        value: fotos ?? FotosTerrenoDemo(),
      ),
      RepositoryProvider<PreparadorFoto>.value(value: preparadorDePrueba()),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      debugShowCheckedModeBanner: false,
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.cliente),
      home: conScaffold ? Scaffold(body: child) : child,
    ),
  );
}

/// Carga las fotos por cultivo antes de un golden (si no, salen vacías).
Future<void> precargarFotos(WidgetTester tester) async {
  await tester.runAsync(() async {
    final contexto = tester.element(find.byType(MaterialApp));
    for (final imagen in const [
      ImagenesCampo.cultivoSoya,
      ImagenesCampo.cultivoTrigo,
      ImagenesCampo.cultivoMaiz,
      ImagenesCampo.cultivoGenerico,
    ]) {
      await precacheImage(AssetImage(imagen), contexto);
    }
  });
}

/// Unos pasos de reloj para que asienten carga, mapa e imágenes.
Future<void> asentarPropiedades(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Desplaza el formulario hasta que [objetivo] está construido y a la vista
/// (la lista arma sus filas a medida que se desplaza).
Future<void> llevarAPropiedades(WidgetTester tester, Finder objetivo) async {
  await tester.drag(find.byType(ListView).first, const Offset(0, 5000));
  await tester.pump();
  for (var i = 0; i < 40 && objetivo.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -150));
    await tester.pump();
  }
  // Lo deja cerca del borde de arriba: lo que sigue queda debajo, a la vista.
  await Scrollable.ensureVisible(
    tester.element(objetivo.first),
    alignment: 0.05,
  );
  await tester.pump();
}

/// Deja [punto] bajo el pin central del mapa de «Agregar propiedad» (paso 1)
/// como lo haría mover el mapa. Bajo `flutter test` el mapa es la tarjeta
/// «Mapa no disponible» y no se mueve: se llama a su `alMover`, el mismo
/// camino que toma la cámara de Google Maps. Sin mapa ni punto, «Usar este
/// punto» sigue desactivado.
Future<void> marcarPuntoPropiedad(
  WidgetTester tester, {
  GeoPunto punto = const GeoPunto(-17.2, -62.65),
}) async {
  final mapa = tester.widget<MapaPuntoCentralCampo>(
    find.byKey(const ValueKey('nueva-propiedad-mapa')),
  );
  mapa.alMover!(punto);
  // El índice de municipios se leyó fuera del reloj falso (`setUpAll`): un
  // turno del reloj real lo entrega y sale la ubicación sugerida.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Toca el pin de la propiedad [id] en el mapa de Propiedades. Bajo
/// `flutter test` el mapa es la tarjeta «Mapa no disponible»: se llama a su
/// `alTocar`, el mismo camino que toma el toque sobre un pin de Google Maps.
Future<void> tocarPinPropiedad(WidgetTester tester, String id) async {
  final mapa = tester.widget<MapaPuntosCampo>(find.byType(MapaPuntosCampo));
  mapa.alTocar!(mapa.puntos.firstWhere((p) => p.id == id));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Elige Santa Cruz y Ñuflo de Chávez en los selectores de ubicación del
/// formulario de propiedad (los desplaza a la vista antes de tocarlos).
Future<void> elegirUbicacionPropiedad(
  WidgetTester tester, {
  String departamento = 'Santa Cruz',
  String? provincia = 'Ñuflo de Chávez',
}) async {
  for (final (clave, nombre) in [
    ('propiedad-departamento', departamento),
    if (provincia != null) ('propiedad-provincia', provincia),
  ]) {
    final campo = find.byKey(ValueKey(clave));
    await llevarAPropiedades(tester, campo);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    final opcion = find.text(nombre).last;
    // Con el texto ampliado la hoja desborda y se desplaza.
    await tester.ensureVisible(opcion);
    await tester.pumpAndSettle();
    await tester.tap(opcion);
    await tester.pumpAndSettle();
  }
}
