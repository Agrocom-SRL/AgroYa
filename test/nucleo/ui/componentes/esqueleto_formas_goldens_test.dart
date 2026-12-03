// Goldens del estado de carga de las pantallas principales: la cabecera de
// pasto y el título de verdad, y el contenido variable en esqueleto con la
// forma del componente real. Claro y oscuro, a 360x640 y 412x915, con
// movimiento reducido (el barrido no entra a la captura).
//
// Se regeneran una vez con
//   flutter test --update-goldens test/nucleo/ui/componentes/esqueleto_formas_goldens_test.dart
// y se revisan a ojo. Solo corren en macOS: el render de texto difiere en
// Linux.

import 'dart:io' show Platform;

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _saltar = !Platform.isMacOS;

Future<void> _cargarFuentes() async {
  for (final (familia, ruta) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(familia)..addFont(rootBundle.load(ruta))).load();
  }
}

/// Una pantalla en carga: su título y lo que ocupa el cuerpo.
typedef _Pantalla = ({
  String nombre,
  String titulo,
  Flavor flavor,
  Widget cuerpo,
  bool conCabecera,
});

const _margen = EdgeInsets.all(EspaciadoCampo.l);

final List<_Pantalla> _pantallas = [
  (
    nombre: 'mis_solicitudes',
    titulo: 'Mis solicitudes',
    flavor: Flavor.cliente,
    conCabecera: true,
    cuerpo: const Padding(
      padding: _margen,
      child: EsqueletoColumnaCampo(
        hijos: [
          EsqueletoFiltrosCampo(),
          EsqueletoTarjetaSolicitudCliente(),
          EsqueletoTarjetaSolicitudCliente(),
          EsqueletoTarjetaSolicitudCliente(),
        ],
      ),
    ),
  ),
  (
    nombre: 'detalle_solicitud',
    titulo: 'Solicitud',
    flavor: Flavor.cliente,
    conCabecera: true,
    cuerpo: const EsqueletoDetalleSolicitud(altoMapa: 160),
  ),
  (
    nombre: 'ofertas',
    titulo: 'Ofertas',
    flavor: Flavor.cliente,
    conCabecera: true,
    cuerpo: const Padding(
      padding: _margen,
      child: EsqueletoColumnaCampo(
        hijos: [
          EsqueletoFiltrosCampo(cantidad: 2),
          EsqueletoTarjetaOfertaCampo(),
          EsqueletoTarjetaOfertaCampo(),
        ],
      ),
    ),
  ),
  (
    nombre: 'chat',
    titulo: 'Chat',
    flavor: Flavor.cliente,
    conCabecera: true,
    cuerpo: const Padding(padding: _margen, child: EsqueletoBurbujasChat()),
  ),
  (
    nombre: 'cuenta',
    titulo: '',
    flavor: Flavor.cliente,
    conCabecera: false,
    cuerpo: const EsqueletoPerfilCuenta(),
  ),
  (
    nombre: 'avisos',
    titulo: 'Avisos',
    flavor: Flavor.operador,
    conCabecera: true,
    cuerpo: const EsqueletoBandejaAvisos(),
  ),
  (
    nombre: 'servicios_operador',
    titulo: 'Servicios',
    flavor: Flavor.operador,
    conCabecera: true,
    cuerpo: const Padding(
      padding: _margen,
      child: EsqueletoColumnaCampo(
        hijos: [
          EsqueletoFiltrosCampo(),
          EsqueletoTarjetaContrato(),
          EsqueletoTarjetaContrato(),
        ],
      ),
    ),
  ),
  (
    nombre: 'drones_documentos',
    titulo: 'Mis drones',
    flavor: Flavor.operador,
    conCabecera: true,
    cuerpo: const Padding(
      padding: _margen,
      child: EsqueletoColumnaCampo(
        hijos: [EsqueletoTarjetaDron(), EsqueletoTarjetaDocumento()],
      ),
    ),
  ),
];

Future<void> _montar(
  WidgetTester tester,
  _Pantalla p, {
  required ModoVisualCampo modo,
  required Size tamano,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: p.flavor),
      builder: (context, h) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: h!,
      ),
      home: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (p.conCabecera)
              CabeceraVerdeCampo(titulo: p.titulo, conPasto: true),
            Expanded(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: p.cuerpo,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_cargarFuentes);

  const tamanos = [('360x640', Size(360, 640)), ('412x915', Size(412, 915))];
  for (final p in _pantallas) {
    for (final modo in ModoVisualCampo.values) {
      for (final (sufijo, tamano) in tamanos) {
        testWidgets(
          'carga de ${p.nombre}, ${modo.name} $sufijo',
          skip: _saltar,
          (tester) async {
            await _montar(tester, p, modo: modo, tamano: tamano);
            expect(tester.takeException(), isNull);
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/esqueleto_${p.nombre}_${modo.name}_$sufijo.png',
              ),
            );
          },
        );
      }
    }
  }
}
