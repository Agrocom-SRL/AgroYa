// «Mis documentos» del piloto como página del perfil: resumen de lo que
// falta, grupos «Por enviar» y «Enviados», una tarjeta por documento con su
// pastilla de estado, la acción principal verde al pie para el siguiente y
// los estados de carga, vacío, error y sin red. Solo presentación: la
// captura y el envío los prueba `cuenta_proveedor_test.dart`.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart'
    show DocumentoProveedor, EstadoAprobacion, EstadoDocumento, SinConexion;
import 'package:agrocom_field/nucleo/marketplace/foto_preparador.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/domain/cuenta_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/cuenta/presentation/documentos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/presentation/documentos_pantalla.dart'
    show FilaDocumentoProveedor;
import 'package:agrocom_field/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agrocom_field/nucleo/permisos/domain/permiso.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dobles_foto.dart';

EstadoCuentaProveedor _pendiente(List<TipoDocumentoProveedor> faltan) =>
    EstadoCuentaProveedor(
      proveedorId: 1,
      aprobacion: EstadoAprobacion.pendiente,
      documentosFaltantes: faltan,
      aptoParaOfertas: false,
      disponibilidad: const EstadoDisponibilidad(
        valor: Disponibilidad.disponible,
      ),
      disponibilidadEmpresa: const EstadoDisponibilidad(
        valor: Disponibilidad.disponible,
      ),
    );

CuentaProveedorDemo _cuenta({
  List<TipoDocumentoProveedor> faltan = const [
    TipoDocumentoProveedor.cedulaIdentidad,
  ],
}) => CuentaProveedorDemo(
  estado: _pendiente(faltan),
  documentos: const [
    DocumentoEnviado(
      id: 1,
      tipo: TipoDocumentoProveedor.licenciaConducir,
      estado: EstadoDocumentoEnviado.rechazado,
      motivoRechazo: 'No se lee el número',
    ),
  ],
);

/// Un repositorio que no responde (carga) o falla sin red.
class _RepoFalla extends CuentaProveedorDemo {
  _RepoFalla({this.nunca = false});

  final bool nunca;

  @override
  Future<EstadoCuentaProveedor> estado() {
    if (nunca) return Future.any([]);
    return Future.error(const SinConexion());
  }
}

Future<void> _montar(
  WidgetTester tester,
  CuentaProveedorRepositorio repo, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  GestorPermisos? permisos,
  bool asentar = true,
}) async {
  tester.view.physicalSize = const Size(824, 1830);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CuentaProveedorRepositorio>.value(value: repo),
        RepositoryProvider<PreparadorFoto>.value(value: preparadorDePrueba()),
        RepositoryProvider<GestorPermisos>.value(
          value:
              permisos ??
              GestorPermisosEnMemoria(
                estados: {PermisoApp.camara: EstadoPermiso.concedido},
              ),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.piloto),
        home: const DocumentosPantalla(),
      ),
    ),
  );
  if (asentar) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('muestra solo la cédula (obligatoria) y la licencia (opcional) '
      'con su subtexto y sin alerta', (tester) async {
    await _montar(tester, CuentaProveedorDemo(estado: _pendiente(const [])));
    // Sin enviar nada y sin faltantes del servidor, igual salen los dos.
    expect(find.byKey(const Key('documento-cedula_identidad')), findsOneWidget);
    expect(
      find.byKey(const Key('documento-licencia_conducir')),
      findsOneWidget,
    );
    expect(find.byType(TarjetaDocumentoMarketplace), findsNWidgets(2));
    expect(find.text('Cédula de identidad'), findsOneWidget);
    expect(find.text('Licencia de conducir'), findsOneWidget);
    expect(
      find.text('Foto de frente y de dorso, legible y sin reflejos.'),
      findsOneWidget,
    );
    expect(
      find.text('Opcional. Foto de frente de tu licencia vigente.'),
      findsOneWidget,
    );
    // Ni matrícula, seguro ni certificado; y ningún aviso de alerta.
    expect(find.textContaining('Matrícula'), findsNothing);
    expect(find.textContaining('Seguro'), findsNothing);
    expect(find.textContaining('Certificado'), findsNothing);
    expect(find.byType(AvisoMarketplace), findsNothing);
    // Solo la cédula cuenta como pendiente.
    expect(find.text('Te falta 1 documento'), findsOneWidget);
    expect(find.text('0 de 1 enviados'), findsOneWidget);
  });

  testWidgets('resume lo que falta y el rechazo dice por qué', (tester) async {
    await _montar(tester, _cuenta());
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Te falta 1 documento'), findsOneWidget);
    expect(find.text('Por enviar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Motivo: No se lee el número'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rechazado'), findsOneWidget);
  });

  testWidgets('el siguiente va en el pie, verde de marca; la licencia en '
      'verde secundario', (tester) async {
    await _montar(tester, _cuenta());
    final pie = find.byKey(const Key('documentos-siguiente'));
    expect(pie, findsOneWidget);
    expect(find.text('Tomar foto: Cédula de identidad'), findsOneWidget);
    expect(tester.widget<BotonPrimarioCampo>(pie).tono, TonoBotonCampo.marca);
    expect(
      find.byKey(const Key('documento-cedula_identidad-accion')),
      findsNothing,
    );
    final boton = tester.widget<BotonSecundarioCampo>(
      find.byKey(const Key('documento-licencia_conducir-accion')),
    );
    expect(boton.enAcento, isTrue);
  });

  testWidgets('ninguna pastilla de estado es ámbar', (tester) async {
    await _montar(tester, _cuenta());
    for (final chip in tester.widgetList<ChipEstadoMarketplace>(
      find.byType(ChipEstadoMarketplace),
    )) {
      expect(chip.tono, isNot(TonoEstado.alerta), reason: chip.etiqueta);
    }
  });

  testWidgets('tomar la foto la envía sin pedir fecha y pasa a enviados', (
    tester,
  ) async {
    final repo = _cuenta();
    await _montar(tester, repo);
    await tester.tap(find.byKey(const Key('documentos-siguiente')));
    await tester.pumpAndSettle();
    expect(repo.subidos.single.tipo, TipoDocumentoProveedor.cedulaIdentidad);
    expect(find.text('En revisión'), findsOneWidget);
    // Lo obligatorio ya está enviado: el pie pasa a la licencia rechazada.
    expect(find.text('Volver a tomar: Licencia de conducir'), findsOneWidget);
  });

  testWidgets('todo enviado: lo dice y no hay pie', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _pendiente(const []),
        documentos: const [
          DocumentoEnviado(
            id: 1,
            tipo: TipoDocumentoProveedor.cedulaIdentidad,
            estado: EstadoDocumentoEnviado.enRevision,
          ),
        ],
      ),
    );
    expect(find.text('Enviaste todos tus documentos'), findsOneWidget);
    expect(find.byKey(const Key('documentos-siguiente')), findsNothing);
  });

  testWidgets('cargando: esqueleto bajo la cabecera verde', (tester) async {
    await _montar(tester, _RepoFalla(nunca: true), asentar: false);
    expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
    expect(find.byType(EsqueletoCampo), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('sin red: dice qué pasa y ofrece volver a intentarlo', (
    tester,
  ) async {
    await _montar(tester, _RepoFalla());
    expect(find.byType(EstadoErrorMarketplace), findsOneWidget);
    expect(
      find.text('Sin conexión. Necesitamos señal para revisar tu cuenta.'),
      findsOneWidget,
    );
  });

  testWidgets('en el oscuro de campo las acciones miden 72', (tester) async {
    await _montar(tester, _cuenta(), modo: ModoVisualCampo.oscuro);
    expect(
      tester.getSize(find.byKey(const Key('documentos-siguiente'))).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
    );
    expect(
      tester
          .getSize(find.byKey(const Key('documento-licencia_conducir-accion')))
          .height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
    );
  });

  testWidgets('en claro miden 56', (tester) async {
    await _montar(tester, _cuenta());
    expect(
      tester
          .getSize(find.byKey(const Key('documento-licencia_conducir-accion')))
          .height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
    );
  });

  testWidgets('al 200 % no desborda y el pie se acorta', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _montar(tester, _cuenta());
    expect(tester.takeException(), isNull);
    expect(find.text('Tomar foto'), findsOneWidget);
  });

  testWidgets('Documentos (demo): por vencer es el único ámbar, el rechazo '
      'trae su motivo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.piloto,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              FilaDocumentoProveedor(
                documento: DocumentoProveedor(
                  nombre: 'Cédula de identidad',
                  estado: EstadoDocumento.porVencer,
                  vence: DateTime(2026, 12, 11),
                ),
              ),
              const FilaDocumentoProveedor(
                documento: DocumentoProveedor(
                  nombre: 'Licencia de conducir',
                  estado: EstadoDocumento.rechazado,
                  motivoRechazo: 'Foto borrosa',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tonos = tester
        .widgetList<ChipEstadoMarketplace>(find.byType(ChipEstadoMarketplace))
        .map((c) => c.tono)
        .toList();
    expect(tonos, [TonoEstado.alerta, TonoEstado.error]);
    expect(find.text('Motivo: Foto borrosa'), findsOneWidget);
    expect(find.text('Vence el 11 dic 2026'), findsOneWidget);
  });
}
