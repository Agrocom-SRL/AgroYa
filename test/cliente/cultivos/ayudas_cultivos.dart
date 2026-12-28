// Ayudas de las pruebas de «Mis cultivos»: unas solicitudes que la prueba
// controla y la app mínima del flavor cliente.

import 'dart:async';

import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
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

Solicitud solicitudDe(
  String id,
  String cultivo,
  String ha, {
  String? propiedad,
  EstadoSolicitud estado = EstadoSolicitud.abierta,
}) => Solicitud(
  id: id,
  estado: estado,
  lote: Lote(
    id: 'lote-${propiedad ?? id}',
    nombre: propiedad ?? 'Lote $id',
    ubicacion: 'Cuatro Cañadas',
    cultivo: '',
    hectareas: Decimal.fromInt(500),
    poligono: const [GeoPunto(-17.0, -62.0)],
  ),
  cultivo: cultivo,
  hectareas: Decimal.parse(ha),
  producto: 'Herbicida',
  ventanaDesde: DateTime(2026, 11, 26),
  ventanaHasta: DateTime(2026, 11, 29),
  precioHaPropuesto: Decimal.fromInt(100),
);

/// Las solicitudes que la prueba controla: emite lo que tiene, o su fallo.
class SolicitudesControladas implements SolicitudesRepositorio {
  SolicitudesControladas(this.lista);

  List<Solicitud> lista;

  /// Con valor, observar emite este error.
  Object? falloCarga;

  /// Con valor, la primera emisión espera.
  Completer<void>? cargaPendiente;

  /// Emite otra lista a quien ya observa.
  final cambios = StreamController<List<Solicitud>>.broadcast();

  @override
  Stream<List<Solicitud>> observar() async* {
    await cargaPendiente?.future;
    final f = falloCarga;
    if (f != null) throw f;
    yield lista;
    yield* cambios.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

Widget envolverCultivos(SolicitudesRepositorio repo, Widget home) =>
    RepositoryProvider<SolicitudesRepositorio>.value(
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
