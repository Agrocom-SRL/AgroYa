// Goldens del Perfil del piloto y sus páginas con la plantilla del cliente
// (ADR 0029): cabecera verde, tarjetas sobre el fondo, selección en
// green-100 y el botón principal verde de marca, en los tokens AAA del
// piloto. Claro y oscuro, en teléfono chico y grande, y el chico con el
// texto al 200 %; un desborde hace fallar la prueba en cualquier
// plataforma y la comparación solo corre en macOS.
//
// Se regeneran con
// `flutter test --update-goldens test/ui/ui_perfil_piloto/goldens_perfil_piloto_test.dart`.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/domain/cuenta_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/presentation/disponibilidad_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/presentation/documentos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/presentation/estado_cuenta_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/demo/almacen_demo_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/di/dependencias_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/presentation/drones_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/presentation/documentos_pantalla.dart'
    as demo;
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/presentation/perfil_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui_negociacion_piloto/ayudas.dart'
    show cargarFuentes, conGoldens, telefonoChico, telefonoGrande;

DateTime _ahora() => DateTime(2026, 11, 23, 9);

/// Teléfono chico y grande, y el chico con el texto al 200 %.
const _variantes = [
  (telefonoChico, 1.0),
  (telefonoChico, 2.0),
  (telefonoGrande, 1.0),
];

String _sufijo(Size t, double escala) =>
    '${t.width.toInt()}x${t.height.toInt()}_x${escala.toInt()}';

/// Cuenta en revisión con la licencia por subir: la que ve la pestaña Mapa.
final _cuentaPorCompletar = CuentaProveedorDemo(
  estado: const EstadoCuentaProveedor(
    proveedorId: 1,
    aprobacion: EstadoAprobacion.pendiente,
    siguientePaso: SiguientePasoProveedor.subirDocumentos,
    documentosFaltantes: [
      TipoDocumentoProveedor.licenciaPiloto,
      TipoDocumentoProveedor.seguroResponsabilidad,
    ],
    aptoParaOfertas: false,
    disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.disponible),
    disponibilidadEmpresa: EstadoDisponibilidad(
      valor: Disponibilidad.disponible,
    ),
  ),
);

/// Cuenta en revisión con un documento en cada estado: lo que falta, en
/// revisión, aprobado con vigencia, rechazado con motivo y vencido. Ninguno
/// trae foto: la página muestra solo su estado.
CuentaProveedorDemo _cuentaConDocumentos() => CuentaProveedorDemo(
  estado: const EstadoCuentaProveedor(
    proveedorId: 1,
    aprobacion: EstadoAprobacion.pendiente,
    siguientePaso: SiguientePasoProveedor.subirDocumentos,
    documentosFaltantes: [TipoDocumentoProveedor.licenciaPiloto],
    aptoParaOfertas: false,
    disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.disponible),
    disponibilidadEmpresa: EstadoDisponibilidad(
      valor: Disponibilidad.disponible,
    ),
  ),
  documentos: [
    DocumentoEnviado(
      id: 1,
      tipo: TipoDocumentoProveedor.identidad,
      estado: EstadoDocumentoEnviado.aprobado,
    ),
    DocumentoEnviado(
      id: 2,
      tipo: TipoDocumentoProveedor.seguroResponsabilidad,
      estado: EstadoDocumentoEnviado.enRevision,
      venceEn: DateTime(2027, 8, 30),
    ),
    const DocumentoEnviado(
      id: 3,
      tipo: TipoDocumentoProveedor.registroDron,
      estado: EstadoDocumentoEnviado.rechazado,
      motivoRechazo: 'La foto salió borrosa; tómala con buena luz.',
    ),
    DocumentoEnviado(
      id: 4,
      tipo: TipoDocumentoProveedor.habilitacionDron,
      estado: EstadoDocumentoEnviado.vencido,
      venceEn: DateTime(2026, 10, 2),
    ),
  ],
);

/// Abre [pantalla] encima de una ruta vacía, como la abre el Perfil: así la
/// cabecera muestra la flecha de volver.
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
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => widget.pantalla));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  required ModoVisualCampo modo,
  required Size tamano,
  required double escala,
}) async {
  ConfiguracionMapa.teselas = false;
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    ConfiguracionMapa.teselas = true;
  });
  final deps = DependenciasProveedor.demo(
    AlmacenDemoProveedor(datos: DatosDemo(reloj: _ahora)),
  );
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
        child: deps.proveer(child: child!),
      ),
      home: pantalla,
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Las fotos (cabecera, tarjetas de dron) se decodifican fuera del reloj
  // de la prueba: se esperan antes de comparar.
  await tester.runAsync(() async {
    for (final elemento in find.byType(Image).evaluate()) {
      final imagen = elemento.widget as Image;
      await precacheImage(imagen.image, elemento);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(cargarFuentes);

  final pantallas = <String, Widget Function()>{
    'perfil_piloto': () => Scaffold(
      body: PerfilPantalla(reloj: _ahora, onVerDrones: () {}, alSalir: () {}),
    ),
    'disponibilidad_piloto': () => const _Anfitrion(DisponibilidadPantalla()),
    'drones_piloto': () => const _Anfitrion(DronesPantalla()),
    // El repositorio va dentro de la ruta: la página se apila encima.
    'documentos_piloto': () => _Anfitrion(
      RepositoryProvider<CuentaProveedorRepositorio>.value(
        value: _cuentaConDocumentos(),
        child: const DocumentosPantalla(),
      ),
    ),
    'documentos_demo_piloto': () => _Anfitrion(
      demo.DocumentosPantalla(
        proveedor: DatosDemo(reloj: _ahora).proveedores.first,
      ),
    ),
    'estado_cuenta_piloto': () =>
        RepositoryProvider<CuentaProveedorRepositorio>.value(
          value: _cuentaPorCompletar,
          child: const Scaffold(body: PuertaAprobacion(child: SizedBox())),
        ),
  };

  for (final MapEntry(key: nombre, value: pantalla) in pantallas.entries) {
    for (final modo in ModoVisualCampo.values) {
      for (final (tamano, escala) in _variantes) {
        final id = '${nombre}_${modo.name}_${_sufijo(tamano, escala)}';
        testWidgets(id, (tester) async {
          await _montar(
            tester,
            pantalla(),
            modo: modo,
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
}
