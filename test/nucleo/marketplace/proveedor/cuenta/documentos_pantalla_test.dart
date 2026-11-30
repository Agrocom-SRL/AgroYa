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
    TipoDocumentoProveedor.licenciaPiloto,
    TipoDocumentoProveedor.identidad,
  ],
}) => CuentaProveedorDemo(
  estado: _pendiente(faltan),
  documentos: [
    const DocumentoEnviado(
      id: 1,
      tipo: TipoDocumentoProveedor.registroDron,
      estado: EstadoDocumentoEnviado.rechazado,
      motivoRechazo: 'No se lee la serie',
    ),
    DocumentoEnviado(
      id: 2,
      tipo: TipoDocumentoProveedor.seguroResponsabilidad,
      estado: EstadoDocumentoEnviado.aprobado,
      venceEn: DateTime(2027, 8, 30),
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
  testWidgets('resume lo que falta y agrupa por enviar y enviados', (
    tester,
  ) async {
    await _montar(tester, _cuenta());
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Te faltan 3 documentos'), findsOneWidget);
    expect(find.text('1 de 4 enviados'), findsOneWidget);
    expect(find.text('Por enviar'), findsOneWidget);
    // El rechazo dice por qué, con su pastilla de texto.
    await tester.scrollUntilVisible(
      find.text('Motivo: No se lee la serie'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rechazado'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Vence el 30 ago 2027'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Enviados'), findsOneWidget);
    expect(find.text('Aprobado'), findsOneWidget);
  });

  testWidgets('el siguiente va en el pie, verde de marca; el resto en verde '
      'secundario', (tester) async {
    await _montar(tester, _cuenta());
    final pie = find.byKey(const Key('documentos-siguiente'));
    expect(pie, findsOneWidget);
    expect(find.text('Tomar foto: Licencia de piloto'), findsOneWidget);
    expect(tester.widget<BotonPrimarioCampo>(pie).tono, TonoBotonCampo.marca);
    // La licencia no repite su acción en la tarjeta; la identidad y la
    // matrícula rechazada sí la llevan, en verde.
    expect(
      find.byKey(const Key('documento-licencia_piloto-accion')),
      findsNothing,
    );
    for (final clave in ['identidad', 'registro_dron']) {
      final boton = tester.widget<BotonSecundarioCampo>(
        find.byKey(Key('documento-$clave-accion')),
      );
      expect(boton.enAcento, isTrue, reason: clave);
    }
    // Lo aprobado no ofrece acción.
    expect(
      find.byKey(const Key('documento-seguro_responsabilidad-accion')),
      findsNothing,
    );
  });

  testWidgets('ninguna pastilla de estado es ámbar', (tester) async {
    await _montar(tester, _cuenta());
    for (final chip in tester.widgetList<ChipEstadoMarketplace>(
      find.byType(ChipEstadoMarketplace),
    )) {
      expect(chip.tono, isNot(TonoEstado.alerta), reason: chip.etiqueta);
    }
  });

  testWidgets('sin vencimiento, tomar la foto la envía y pasa a enviados', (
    tester,
  ) async {
    final repo = _cuenta(faltan: const [TipoDocumentoProveedor.identidad]);
    await _montar(tester, repo);
    expect(find.text('Tomar foto: Documento de identidad'), findsOneWidget);
    await tester.tap(find.byKey(const Key('documentos-siguiente')));
    await tester.pumpAndSettle();
    expect(repo.subidos.single.tipo, TipoDocumentoProveedor.identidad);
    expect(find.text('En revisión'), findsOneWidget);
    // Ya no queda nada por tomar por primera vez: el pie pasa a la
    // matrícula rechazada.
    expect(find.text('Volver a tomar: Matrícula del dron'), findsOneWidget);
  });

  testWidgets('con vencimiento, pide la fecha en una hoja y sin ella no '
      'envía', (tester) async {
    final repo = _cuenta();
    await _montar(tester, repo);
    await tester.tap(find.byKey(const Key('documentos-siguiente')));
    await tester.pumpAndSettle();
    expect(find.text('¿Cuándo vence este documento?'), findsOneWidget);
    expect(find.byType(SelectorFechaTresCuadrosCampo), findsOneWidget);
    expect(find.byType(DatePickerDialog), findsNothing);
    final enviar = tester.widget<BotonPrimarioCampo>(
      find.byKey(const Key('documentos-vence-enviar')),
    );
    expect(enviar.onPressed, isNull);
    expect(enviar.tono, TonoBotonCampo.marca);
    // Cerrar la hoja cancela el envío.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(repo.subidos, isEmpty);
  });

  testWidgets('todo enviado: lo dice y no hay pie', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _pendiente(const []),
        documentos: const [
          DocumentoEnviado(
            id: 1,
            tipo: TipoDocumentoProveedor.identidad,
            estado: EstadoDocumentoEnviado.enRevision,
          ),
        ],
      ),
    );
    expect(find.text('Enviaste todos tus documentos'), findsOneWidget);
    expect(find.byKey(const Key('documentos-siguiente')), findsNothing);
  });

  testWidgets('vacío: orienta y no hay pie', (tester) async {
    await _montar(tester, CuentaProveedorDemo(estado: _pendiente(const [])));
    expect(find.byType(EstadoVacioMarketplace), findsOneWidget);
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
          .getSize(find.byKey(const Key('documento-identidad-accion')))
          .height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
    );
  });

  testWidgets('en claro miden 56', (tester) async {
    await _montar(tester, _cuenta());
    expect(
      tester
          .getSize(find.byKey(const Key('documento-identidad-accion')))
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
                  nombre: 'Seguro',
                  estado: EstadoDocumento.porVencer,
                  vence: DateTime(2026, 12, 11),
                ),
              ),
              const FilaDocumentoProveedor(
                documento: DocumentoProveedor(
                  nombre: 'Matrícula',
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
