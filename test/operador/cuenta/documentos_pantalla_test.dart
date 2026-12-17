// «Mis documentos» del operador como página del perfil: una lista sin botones
// (selfie, cédula anverso y cédula reverso) con el estado en texto chico, el
// avance «N de 3», y la pantalla dedicada de cada documento con sus
// instrucciones, la vista previa en grande y una sola acción. La selfie solo
// con cámara frontal y sin galería, la vista previa con «Repetir» y «Usar
// foto», y los estados de carga y sin red. El cubit (tipos, orígenes,
// reintentos) lo prueba `cuenta_proveedor_test.dart`.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show DocumentoProveedor, EstadoAprobacion, EstadoDocumento, SinConexion;
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/versiones_documentos_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/documento_detalle_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_pantalla.dart';
import 'package:agroya/operador/perfil/presentation/documentos_pantalla.dart'
    show FilaDocumentoProveedor;
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';

EstadoCuentaProveedor _pendiente() => const EstadoCuentaProveedor(
  proveedorId: 1,
  aprobacion: EstadoAprobacion.pendiente,
  documentosFaltantes: [],
  aptoParaOfertas: false,
  disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.disponible),
  disponibilidadEmpresa: EstadoDisponibilidad(valor: Disponibilidad.disponible),
);

CuentaProveedorDemo _cuenta({List<DocumentoEnviado> documentos = const []}) =>
    CuentaProveedorDemo(estado: _pendiente(), documentos: documentos);

/// El anverso rechazado con motivo; la selfie y el reverso sin enviar.
CuentaProveedorDemo _conRechazo() => _cuenta(
  documentos: const [
    DocumentoEnviado(
      id: 1,
      tipo: TipoDocumentoProveedor.cedulaAnverso,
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
  SelectorImagenFalso? selector,
  Size tamano = const Size(412, 915),
  bool asentar = true,
  VersionesDocumentosRepositorio? versiones,
  Widget home = const DocumentosPantalla(),
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CuentaProveedorRepositorio>.value(value: repo),
        RepositoryProvider<VersionesDocumentosRepositorio?>.value(
          value: versiones,
        ),
        RepositoryProvider<PreparadorFoto>.value(
          value: preparadorDePrueba(selector),
        ),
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
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.operador),
        home: home,
      ),
    ),
  );
  if (asentar) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

const _selfie = Key('documento-selfie-accion');
const _anverso = Key('documento-cedula_anverso-accion');
const _reverso = Key('documento-cedula_reverso-accion');

Future<void> _tocar(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    // La lista es perezosa: con el texto grande la fila aún no se armó.
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Cierra la pantalla del documento y vuelve a la lista.
Future<void> _volver(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(DocumentoDetallePantalla))).pop();
  await tester.pumpAndSettle();
}

/// Toca la fila del documento en la lista y abre su pantalla.
Future<void> _abrir(WidgetTester tester, TipoDocumentoProveedor tipo) =>
    _tocar(tester, find.byKey(Key('documento-${tipo.codigo}')));

/// El anverso en revisión, con su vista previa y reemplazable.
VersionesDocumentosDemo _versionesAnverso() {
  const version = VersionDocumento(
    id: 7,
    estado: EstadoVersion.pendienteVerificacion,
    esVigente: false,
    esReemplazo: false,
    bytes: 1000,
    tipoArchivo: TipoArchivo.imagen,
    puedeReemplazar: true,
    puedeAnular: true,
    urlMiniatura: '/mini/7',
  );
  return VersionesDocumentosDemo(
    requisitos: const [
      RequisitoDocumento(
        tipo: TipoDocumentoProveedor.cedulaAnverso,
        pagina: 1,
        obligatorio: true,
        puedeSubir: true,
        versionActual: version,
      ),
    ],
  );
}

void main() {
  testWidgets('la lista no tiene botones: cada fila dice su estado y abre '
      'la pantalla del documento', (tester) async {
    await _montar(tester, _conRechazo());
    expect(find.byType(TarjetaDocumentoMarketplace), findsNothing);
    expect(find.byType(BotonPrimarioCampo), findsNothing);
    expect(find.byType(BotonSecundarioCampo), findsNothing);
    final y = [
      for (final t in TipoDocumentoProveedor.values)
        tester.getTopLeft(find.byKey(Key('documento-${t.codigo}'))).dy,
    ];
    expect(y, orderedEquals([...y]..sort()));
    expect(find.text('Selfie'), findsOneWidget);
    expect(find.text('Cédula de identidad, anverso'), findsOneWidget);
    expect(find.text('Cédula de identidad, reverso'), findsOneWidget);
    expect(find.text('Falta'), findsNWidgets(2));
    expect(find.text('Rechazado'), findsOneWidget);
    // Ni licencia, matrícula, seguro ni certificado; ningún aviso.
    expect(find.textContaining('Licencia'), findsNothing);
    expect(find.textContaining('Matrícula'), findsNothing);
    expect(find.textContaining('Seguro'), findsNothing);
    expect(find.byType(AvisoMarketplace), findsNothing);
    expect(find.text('Te faltan 3 documentos'), findsOneWidget);
    // La fila entera es un botón que anuncia el documento, su estado y qué
    // hace.
    expect(
      tester.getSemantics(find.byKey(const Key('documento-cedula_anverso'))),
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Cédula de identidad, anverso, Rechazado',
        hint: 'Abre el documento para verlo o enviarlo',
      ),
    );
    await _abrir(tester, TipoDocumentoProveedor.cedulaAnverso);
    expect(find.byType(DocumentoDetallePantalla), findsOneWidget);
    expect(
      find.text('Foto del frente de tu cédula, legible y sin reflejos.'),
      findsOneWidget,
    );
  });

  testWidgets('lo enviado se ve en grande y, sin aprobar, se cambia', (
    tester,
  ) async {
    await _montar(
      tester,
      _cuenta(
        documentos: const [
          DocumentoEnviado(
            id: 7,
            tipo: TipoDocumentoProveedor.cedulaAnverso,
            estado: EstadoDocumentoEnviado.enRevision,
          ),
        ],
      ),
      versiones: _versionesAnverso(),
    );
    await _abrir(tester, TipoDocumentoProveedor.cedulaAnverso);
    expect(find.byKey(const Key('documento-cedula_anverso-vista')), findsOne);
    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('Cambiar foto'), findsOneWidget);
    expect(find.byType(BotonPrimarioCampo), findsOneWidget);
  });

  testWidgets('al enviar, la pantalla dice «En revisión» y la lista sube a '
      '«1 de 3»', (tester) async {
    final repo = _cuenta();
    await _montar(tester, repo);
    expect(find.text('0 de 3 enviados'), findsOneWidget);
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    await _tocar(tester, find.byKey(_selfie));
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidos.single.tipo, TipoDocumentoProveedor.selfie);
    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('Volver a tomar la selfie'), findsOneWidget);
    await _volver(tester);
    expect(find.text('1 de 3 enviados'), findsOneWidget);
    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('Te faltan 2 documentos'), findsOneWidget);
  });

  testWidgets('con las tres enviadas lo dice y cada una se puede cambiar', (
    tester,
  ) async {
    await _montar(
      tester,
      _cuenta(
        documentos: [
          for (final t in TipoDocumentoProveedor.values)
            DocumentoEnviado(
              id: t.index,
              tipo: t,
              estado: EstadoDocumentoEnviado.enRevision,
            ),
        ],
      ),
    );
    expect(find.text('3 de 3 enviados'), findsOneWidget);
    expect(find.text('Enviaste todos tus documentos'), findsOneWidget);
    await _abrir(tester, TipoDocumentoProveedor.cedulaReverso);
    expect(find.byKey(_reverso), findsOneWidget);
    expect(find.text('Cambiar foto'), findsOneWidget);
  });

  testWidgets('aprobado sin permiso del servidor: sin acción', (tester) async {
    await _montar(
      tester,
      _cuenta(
        documentos: const [
          DocumentoEnviado(
            id: 1,
            tipo: TipoDocumentoProveedor.selfie,
            estado: EstadoDocumentoEnviado.aprobado,
          ),
        ],
      ),
    );
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    expect(find.text('Aprobado'), findsOneWidget);
    expect(find.byKey(_selfie), findsNothing);
  });

  testWidgets('desde «Estado de tu cuenta» abre directo el documento', (
    tester,
  ) async {
    await _montar(
      tester,
      _conRechazo(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                abrirDocumento(context, TipoDocumentoProveedor.cedulaAnverso),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await _tocar(tester, find.text('abrir'));
    expect(find.byType(DocumentosPantalla), findsNothing);
    expect(find.byType(DocumentoDetallePantalla), findsOneWidget);
    expect(find.text('Motivo: No se lee el número'), findsOneWidget);
    expect(find.byKey(_anverso), findsOneWidget);
  });

  testWidgets('la selfie es solo cámara frontal: sin galería ni archivo', (
    tester,
  ) async {
    final selector = SelectorImagenFalso();
    await _montar(tester, _cuenta(), selector: selector);
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    await _tocar(tester, find.byKey(_selfie));
    // Va directo a la vista previa: no hay hoja con origen que elegir.
    expect(find.byKey(const Key('documento-origen-galeria')), findsNothing);
    expect(find.text('Elegir de la galería'), findsNothing);
    expect(find.text('Revisa tu foto'), findsOneWidget);
    expect(selector.selfies, 1);
    expect(selector.galeria, 0);
  });

  testWidgets('la vista previa deja repetir la selfie y usar la foto', (
    tester,
  ) async {
    final repo = _cuenta();
    final selector = SelectorImagenFalso();
    await _montar(tester, repo, selector: selector);
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    await _tocar(tester, find.byKey(_selfie));
    expect(find.byKey(const Key('documento-vista-previa')), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('documento-repetir')));
    expect(selector.selfies, 2);
    expect(repo.subidos, isEmpty);
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidos, hasLength(1));
    expect(selector.galeria, 0);
  });

  testWidgets('la cédula va directo a la cámara, sin galería, y pasa por la '
      'vista previa', (tester) async {
    final repo = _cuenta();
    final selector = SelectorImagenFalso();
    await _montar(tester, repo, selector: selector);
    await _abrir(tester, TipoDocumentoProveedor.cedulaAnverso);
    await _tocar(tester, find.byKey(_anverso));
    expect(find.byKey(const Key('documento-origen-galeria')), findsNothing);
    expect(find.text('Elegir de la galería'), findsNothing);
    expect(find.text('Revisa tu foto'), findsOneWidget);
    expect(selector.galeria, 0);
    expect(selector.llamadas, 1);
    await _tocar(tester, find.byKey(const Key('documento-usar-foto')));
    expect(repo.subidos.single.tipo, TipoDocumentoProveedor.cedulaAnverso);
  });

  testWidgets('sin permiso de cámara la selfie no cae a la galería y guía a '
      'los ajustes', (tester) async {
    final selector = SelectorImagenFalso();
    final permisos = GestorPermisosEnMemoria(
      estados: {PermisoApp.camara: EstadoPermiso.denegadoParaSiempre},
    );
    await _montar(tester, _cuenta(), selector: selector, permisos: permisos);
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    await _tocar(tester, find.byKey(_selfie));
    expect(
      find.textContaining('Sin la cámara no podemos tomar tu selfie'),
      findsOneWidget,
    );
    expect(
      find.textContaining('galería'),
      findsOneWidget,
    ); // «no se puede elegir de la galería»
    expect(find.byKey(const Key('permiso-abrir-ajustes')), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('permiso-abrir-ajustes')));
    expect(permisos.ajustesAbiertos, [PermisoApp.camara]);
    expect(selector.llamadas, 0);
    expect(find.text('Revisa tu foto'), findsNothing);
  });

  testWidgets('el rechazo dice por qué y se puede volver a enviar', (
    tester,
  ) async {
    await _montar(tester, _conRechazo());
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    await _abrir(tester, TipoDocumentoProveedor.cedulaAnverso);
    expect(find.text('Rechazado'), findsOneWidget);
    expect(find.text('Motivo: No se lee el número'), findsOneWidget);
    expect(find.text('Cambiar foto'), findsOneWidget);
    await _volver(tester);
    await _abrir(tester, TipoDocumentoProveedor.selfie);
    expect(find.text('Tomar selfie'), findsOneWidget);
    await _volver(tester);
    await _abrir(tester, TipoDocumentoProveedor.cedulaReverso);
    expect(find.text('Agregar foto'), findsOneWidget);
  });

  testWidgets('ninguna pastilla de estado es ámbar', (tester) async {
    await _montar(tester, _conRechazo());
    await _abrir(tester, TipoDocumentoProveedor.cedulaAnverso);
    final chips = tester.widgetList<ChipEstadoMarketplace>(
      find.byType(ChipEstadoMarketplace),
    );
    expect(chips, isNotEmpty);
    for (final chip in chips) {
      expect(chip.tono, isNot(TonoEstado.alerta), reason: chip.etiqueta);
    }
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

  testWidgets('en el oscuro de campo las filas y la acción miden 72', (
    tester,
  ) async {
    await _montar(tester, _cuenta(), modo: ModoVisualCampo.oscuro);
    for (final t in TipoDocumentoProveedor.values) {
      final fila = find.byKey(Key('documento-${t.codigo}'));
      await tester.ensureVisible(fila);
      expect(
        tester.getSize(fila).height,
        greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
      );
    }
    await _abrir(tester, TipoDocumentoProveedor.cedulaReverso);
    expect(
      tester.getSize(find.byKey(_reverso)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
    );
  });

  testWidgets('en claro miden 56', (tester) async {
    await _montar(tester, _cuenta());
    final fila = find.byKey(const Key('documento-cedula_reverso'));
    expect(
      tester.getSize(fila).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
    );
    await _abrir(tester, TipoDocumentoProveedor.cedulaReverso);
    expect(
      tester.getSize(find.byKey(_reverso)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
    );
  });

  for (final modo in ModoVisualCampo.values) {
    testWidgets('360x640 al 200 % no desborda (${modo.name}), ni la pantalla '
        'del documento ni la vista previa', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _montar(
        tester,
        _conRechazo(),
        modo: modo,
        tamano: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await _abrir(tester, TipoDocumentoProveedor.selfie);
      expect(tester.takeException(), isNull);
      await _tocar(tester, find.byKey(_selfie));
      expect(find.text('Revisa tu foto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Documentos (demo): por vencer es el único ámbar, el rechazo '
      'trae su motivo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.operador,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              FilaDocumentoProveedor(
                documento: DocumentoProveedor(
                  nombre: 'Cédula de identidad, anverso',
                  estado: EstadoDocumento.porVencer,
                  vence: DateTime(2026, 12, 11),
                ),
              ),
              const FilaDocumentoProveedor(
                documento: DocumentoProveedor(
                  nombre: 'Cédula de identidad, reverso',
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
