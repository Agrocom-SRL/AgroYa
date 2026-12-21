// Goldens del Perfil del operador y sus páginas con la plantilla del cliente
// (ADR 0029): cabecera verde, tarjetas sobre el fondo, selección en
// green-100 y el botón principal verde de marca, en los tokens AAA del
// operador. Claro y oscuro, en teléfono chico y grande, y el chico con el
// texto al 200 %; un desborde hace fallar la prueba en cualquier
// plataforma y la comparación solo corre en macOS.
//
// Se regeneran con
// `flutter test --update-goldens test/ui/ui_perfil_operador/goldens_perfil_operador_test.dart`.

import 'dart:io';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/versiones_documentos_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/documento_detalle_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_pantalla.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/perfil/presentation/documentos_pantalla.dart'
    as demo;
import 'package:agroya/operador/perfil/presentation/perfil_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui_negociacion_operador/ayudas.dart'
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

/// Cuenta en revisión con los documentos por subir: la que ve la pestaña
/// Mapa. La lee el `EstadoCuentaCubit` común (ADR 0060, fase 2).
class _CuentaPorCompletar implements EstadoCuentaRepositorio {
  const _CuentaPorCompletar();

  @override
  Future<EstadoCuenta> cargar() async => const EstadoCuenta(
    aprobacion: EstadoAprobacion.pendiente,
    siguientePaso: 'subir_documentos',
    documentosFaltantes: ['selfie', 'cedula_anverso', 'cedula_reverso'],
    documentosPorSubir: ['selfie', 'cedula_anverso', 'cedula_reverso'],
    puedeOfertar: false,
    recibeSolicitudes: false,
  );
}

/// Cuenta en revisión con la selfie en revisión, el anverso de la cédula
/// rechazado con motivo y el reverso por subir. Los enviados muestran su
/// miniatura ([_versionesConVistas]).
CuentaProveedorDemo _cuentaConDocumentos() => CuentaProveedorDemo(
  estado: const EstadoCuentaProveedor(
    proveedorId: 1,
    aprobacion: EstadoAprobacion.pendiente,
    siguientePaso: SiguientePasoProveedor.subirDocumentos,
    documentosFaltantes: [
      TipoDocumentoProveedor.selfie,
      TipoDocumentoProveedor.cedulaAnverso,
      TipoDocumentoProveedor.cedulaReverso,
    ],
    aptoParaOfertas: false,
    disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.disponible),
    disponibilidadEmpresa: EstadoDisponibilidad(
      valor: Disponibilidad.disponible,
    ),
  ),
  documentos: const [
    DocumentoEnviado(
      id: 1,
      tipo: TipoDocumentoProveedor.cedulaAnverso,
      estado: EstadoDocumentoEnviado.rechazado,
      motivoRechazo: 'La foto salió borrosa; tómala con buena luz.',
    ),
    DocumentoEnviado(
      id: 2,
      tipo: TipoDocumentoProveedor.selfie,
      estado: EstadoDocumentoEnviado.enRevision,
    ),
  ],
);

/// Una versión enviada con su miniatura falsa.
VersionDocumento _version(int id, EstadoVersion estado, {String? motivo}) =>
    VersionDocumento(
      id: id,
      estado: estado,
      esVigente: false,
      esReemplazo: false,
      bytes: 180000,
      tipoArchivo: TipoArchivo.imagen,
      puedeReemplazar: true,
      puedeAnular: true,
      motivoRechazo: motivo,
      urlMiniatura: '/vista/$id',
    );

/// El resumen con vista previa de la selfie (en revisión) y del anverso
/// (rechazado): la miniatura es una foto de prueba en memoria.
VersionesDocumentosDemo _versionesConVistas() {
  final bytes = File('assets/imagenes/cultivo_generico.jpg').readAsBytesSync();
  return VersionesDocumentosDemo(
      requisitos: [
        RequisitoDocumento(
          tipo: TipoDocumentoProveedor.selfie,
          pagina: 1,
          obligatorio: true,
          puedeSubir: true,
          versionActual: _version(2, EstadoVersion.pendienteVerificacion),
        ),
        RequisitoDocumento(
          tipo: TipoDocumentoProveedor.cedulaAnverso,
          pagina: 1,
          obligatorio: true,
          puedeSubir: true,
          versionActual: _version(1, EstadoVersion.rechazado),
        ),
      ],
    )
    ..vistas['/vista/1'] = bytes
    ..vistas['/vista/2'] = bytes;
}

/// La pantalla de un documento con su propio cubit, sobre la cuenta con
/// documentos ([_cuentaConDocumentos]).
class _Documento extends StatelessWidget {
  const _Documento(this.tipo);

  final TipoDocumentoProveedor tipo;

  @override
  Widget build(BuildContext context) {
    final versiones = _versionesConVistas();
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => DocumentosCubit(
        _cuentaConDocumentos(),
        context.read<PreparadorFoto>(),
        l10n,
        versiones: versiones,
      )..cargar(),
      child: DocumentoDetallePantalla(tipo: tipo),
    );
  }
}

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
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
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
    'perfil_operador': () => Scaffold(
      body: PerfilPantalla(reloj: _ahora, onVerDrones: () {}, alSalir: () {}),
    ),
    'disponibilidad_operador': () => const _Anfitrion(DisponibilidadPantalla()),
    'drones_operador': () => const _Anfitrion(DronesPantalla()),
    // El repositorio va dentro de la ruta: la página se apila encima.
    'documentos_operador': () => _Anfitrion(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<CuentaProveedorRepositorio>.value(
            value: _cuentaConDocumentos(),
          ),
          RepositoryProvider<VersionesDocumentosRepositorio?>.value(
            value: _versionesConVistas(),
          ),
        ],
        child: const DocumentosPantalla(),
      ),
    ),
    // La pantalla de cada documento: falta (reverso), en revisión con su
    // vista previa (selfie) y rechazado con su motivo (anverso).
    for (final (estado, tipo) in const [
      ('falta', TipoDocumentoProveedor.cedulaReverso),
      ('en_revision', TipoDocumentoProveedor.selfie),
      ('rechazado', TipoDocumentoProveedor.cedulaAnverso),
    ])
      'documento_${estado}_operador': () => _Anfitrion(_Documento(tipo)),
    'documentos_demo_operador': () => _Anfitrion(
      demo.DocumentosPantalla(
        proveedor: DatosDemo(reloj: _ahora).proveedores.first,
      ),
    ),
    'estado_cuenta_operador': () => Scaffold(
      body: PuertaAprobacion(
        cubit: EstadoCuentaCubit(const _CuentaPorCompletar())..cargar(),
        child: const SizedBox(),
      ),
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
