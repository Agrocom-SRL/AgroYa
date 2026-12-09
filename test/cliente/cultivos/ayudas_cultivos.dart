// Ayudas de las pruebas de «Mis cultivos»: un repositorio en memoria que la
// prueba controla y la app mínima del flavor cliente.

import 'dart:async';

import 'package:agroya/cliente/cultivos/domain/cultivo_sugerido.dart';
import 'package:agroya/cliente/cultivos/domain/cultivos_repositorio.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Propiedad propiedadDe(String id, String cultivo, String ha, {String? nombre}) =>
    Propiedad(
      lote: Lote(
        id: id,
        nombre: nombre ?? 'Lote $id',
        ubicacion: 'Cuatro Cañadas',
        cultivo: cultivo,
        hectareas: Decimal.parse(ha),
        poligono: const [GeoPunto(-17.0, -62.0)],
      ),
    );

/// Repositorio en memoria: guarda de verdad lo que se asigna y deja fijar
/// fallos y esperas.
class CultivosControlado implements CultivosRepositorio {
  CultivosControlado(
    this.lista, {
    this.catalogo = const [CultivoSugerido('Soya'), CultivoSugerido('Maíz')],
  });

  List<Propiedad> lista;
  List<CultivoSugerido> catalogo;

  /// Con valor, leer las propiedades falla con este error.
  Object? falloCarga;

  /// Con valor, leer las propiedades queda esperando.
  Completer<void>? cargaPendiente;

  /// Con valor, asignar falla con este error.
  Object? falloAsignar;

  /// Con valor, asignar queda esperando.
  Completer<void>? asignarPendiente;

  /// Lo asignado: id de la propiedad y cultivo enviado.
  final asignados = <(String, String?)>[];

  @override
  Future<List<Propiedad>> propiedades() async {
    await cargaPendiente?.future;
    final f = falloCarga;
    if (f != null) throw f;
    return List.of(lista);
  }

  @override
  Future<List<CultivoSugerido>> sugerencias() async => catalogo;

  @override
  Future<Propiedad> asignar(Propiedad propiedad, String? cultivo) async {
    asignados.add((propiedad.id, cultivo));
    await asignarPendiente?.future;
    final f = falloAsignar;
    if (f != null) throw f;
    final guardada = propiedad.conCultivo(cultivoLimpio(cultivo));
    lista = [
      for (final p in lista)
        if (p.id == guardada.id) guardada else p,
    ];
    return guardada;
  }
}

Future<void> cargarFuentesCultivos() async {
  Future<void> cargar(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await cargar('Manrope', 'assets/fonts/Manrope.ttf');
  await cargar('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await cargar('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

void prepararPantallaCultivos(
  WidgetTester tester, {
  Size tamano = const Size(360, 640),
  double escala = 1,
}) {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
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

/// Catálogo de prueba: los [cultivos] y, tras ellos, las [pasturas].
List<CultivoSugerido> catalogoDe(
  List<String> cultivos, {
  List<String> pasturas = const [],
}) => [
  for (final c in cultivos) CultivoSugerido(c),
  for (final c in pasturas)
    CultivoSugerido(c, categoria: CategoriaDeCultivo.pastura),
];

Widget envolverCultivos(CultivosRepositorio repo, Widget home) =>
    RepositoryProvider<CultivosRepositorio>.value(
      value: repo,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        home: home,
      ),
    );

Future<void> precargarFotosCultivos(WidgetTester tester) async {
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

Future<void> asentarCultivos(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
