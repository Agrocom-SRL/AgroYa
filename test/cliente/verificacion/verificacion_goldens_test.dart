// Goldens de la verificación de identidad del cliente, en claro (el flavor
// cliente es claro), con la fuente real: teléfono chico (360), grande (412) y
// el chico con el texto al 200 %. Un desborde hace fallar la prueba en
// cualquier plataforma; la comparación de píxeles solo corre en macOS.
//
// Se regeneran con
// `flutter test --update-goldens test/cliente/verificacion/verificacion_goldens_test.dart`.

import 'package:agroya/cliente/verificacion/data/verificacion_demo.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';
import '../../ui/ui_negociacion_operador/ayudas.dart'
    show cargarFuentes, conGoldens, telefonoChico, telefonoGrande;

const _variantes = [
  (telefonoChico, 1.0),
  (telefonoChico, 2.0),
  (telefonoGrande, 1.0),
];

String _sufijo(Size t, double escala) =>
    '${t.width.toInt()}x${t.height.toInt()}_x${escala.toInt()}';

final _estados = <String, VerificacionIdentidad>{
  // Cuenta nueva: las dos fotos por tomar.
  'por_subir': const VerificacionIdentidad(
    estado: EstadoVerificacion.pendiente,
    siguientePaso: SiguientePasoVerificacion.subirDocumentos,
    documentosFaltantes: [
      TipoFotoVerificacion.selfie,
      TipoFotoVerificacion.documentoIdentidad,
    ],
  ),
  // Rechazada: motivo de la cuenta y de la selfie; el documento, aprobado.
  'rechazada': const VerificacionIdentidad(
    estado: EstadoVerificacion.rechazado,
    siguientePaso: SiguientePasoVerificacion.corregir,
    motivoRechazo: 'La selfie no coincide con tu documento',
    documentosFaltantes: [TipoFotoVerificacion.selfie],
    fotos: [
      FotoVerificacion(
        id: 2,
        tipo: TipoFotoVerificacion.selfie,
        estado: EstadoFotoVerificacion.rechazado,
        motivoRechazo: 'Sales con lentes oscuros',
      ),
      FotoVerificacion(
        id: 1,
        tipo: TipoFotoVerificacion.documentoIdentidad,
        estado: EstadoFotoVerificacion.aprobado,
      ),
    ],
  ),
  // Todo enviado: espera a un administrador.
  'en_revision': const VerificacionIdentidad(
    estado: EstadoVerificacion.pendiente,
    siguientePaso: SiguientePasoVerificacion.enRevision,
    fotos: [
      FotoVerificacion(
        id: 2,
        tipo: TipoFotoVerificacion.selfie,
        estado: EstadoFotoVerificacion.enRevision,
      ),
      FotoVerificacion(
        id: 1,
        tipo: TipoFotoVerificacion.documentoIdentidad,
        estado: EstadoFotoVerificacion.enRevision,
      ),
    ],
  ),
  // Aprobada por la oficina en persona: se le pide completar las fotos.
  'oficina': const VerificacionIdentidad(
    estado: EstadoVerificacion.aprobado,
    siguientePaso: SiguientePasoVerificacion.listo,
    verificadaPorOficina: true,
    documentosFaltantes: [
      TipoFotoVerificacion.selfie,
      TipoFotoVerificacion.documentoIdentidad,
    ],
  ),
};

/// Abre la pantalla encima de una ruta vacía, como la abre el Perfil: así la
/// cabecera muestra la flecha de volver.
class _Anfitrion extends StatefulWidget {
  const _Anfitrion();

  @override
  State<_Anfitrion> createState() => _AnfitrionState();
}

class _AnfitrionState extends State<_Anfitrion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const VerificacionPantalla()),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _montar(
  WidgetTester tester,
  VerificacionRepositorio repo, {
  required Size tamano,
  required double escala,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VerificacionRepositorio>.value(value: repo),
        RepositoryProvider<SelectorArchivos>.value(value: _SinArchivos()),
        RepositoryProvider<PreparadorFoto>.value(value: preparadorDePrueba()),
        RepositoryProvider<GestorPermisos>.value(
          value: GestorPermisosEnMemoria(),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const _Anfitrion(),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _SinArchivos implements SelectorArchivos {
  @override
  Future<List<ArchivoPorSubir>> elegirVarios({bool varios = true}) async =>
      const [];
}

void main() {
  setUpAll(cargarFuentes);

  for (final MapEntry(key: nombre, value: estado) in _estados.entries) {
    for (final (tamano, escala) in _variantes) {
      final id = 'verificacion_${nombre}_claro_${_sufijo(tamano, escala)}';
      testWidgets(id, (tester) async {
        await _montar(
          tester,
          VerificacionDemo(inicial: estado),
          tamano: tamano,
          escala: escala,
        );
        expect(tester.takeException(), isNull);
        if (conGoldens) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$id.png'),
          );
        }
      });
    }
  }
}
