// Golden tests de «Editar solicitud» (ADR 0038): campos habilitados y
// deshabilitados («Ya no se puede cambiar») en el claro del cliente, 360x640
// y 412x915. El botón «Guardar» queda fijo abajo en los dos tamaños.
//
// Se regeneran con
//   flutter test --update-goldens test/cliente/solicitudes/editar_solicitud_goldens_test.dart
// y se revisan a ojo antes de commitear.

import 'dart:io' show Platform;

import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/cliente/solicitudes/presentation/editar_solicitud_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';
import '../solicitar/ayudas_solicitar.dart'
    show cargarFuentes, prepararPantalla;

/// El render de texto difiere entre macOS y Linux: los golden de referencia
/// se generan en macOS y en CI (Linux) se omiten.
final String? _saltar = Platform.isMacOS
    ? null
    : 'golden de referencia generado en macOS';

class _Repo extends Fake implements SolicitudesRepositorio {}

const _todos = [
  'hectareas_solicitadas',
  'cultivo',
  'producto_indicado',
  'ventana_desde',
  'ventana_hasta',
  'observaciones',
  'precio_ha_propuesto',
  'justificacion_precio',
  'terreno_id',
];

Solicitud _solicitud(List<String> campos) => MapeoSolicitud.solicitud({
  ...solicitudJson(id: 7, estado: 'abierta'),
  'acciones': {
    'puede_republicar': false,
    'puede_editar': true,
    'campos_editables': campos,
  },
});

const _escenas = <String, List<String>>{
  'todo_habilitado': _todos,
  'campos_deshabilitados': ['observaciones', 'precio_ha_propuesto'],
};

const _tamanos = <String, Size>{
  'claro_360': Size(360, 640),
  'claro_412': Size(412, 915),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentes);

  group('editar solicitud', () {
    for (final MapEntry(key: escena, value: campos) in _escenas.entries) {
      for (final MapEntry(key: nombre, value: tamano) in _tamanos.entries) {
        testWidgets('$escena · $nombre', (tester) async {
          prepararPantalla(tester, tamano);
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: const Locale('es'),
              theme: AgrocomThemeCampo.construir(
                modo: ModoVisualCampo.claro,
                flavor: Flavor.cliente,
              ),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RepositoryProvider<SolicitudesRepositorio>.value(
                value: _Repo(),
                child: EditarSolicitudPantalla(
                  solicitud: _solicitud(campos),
                  reloj: () => DateTime(2026, 11, 20),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // El botón fijo queda dentro de la pantalla, sin desplazar.
          final boton = tester.getRect(
            find.byKey(const ValueKey('editar-guardar')),
          );
          expect(boton.bottom, lessThanOrEqualTo(tamano.height));

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/editar_${escena}_$nombre.png'),
          );
        }, skip: _saltar != null);
      }
    }
  });
}
