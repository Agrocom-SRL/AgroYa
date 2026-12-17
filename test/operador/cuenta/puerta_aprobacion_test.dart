import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cuenta cuántas veces se leyó el estado.
class _RepoContado extends CuentaProveedorDemo {
  _RepoContado({super.estado});

  int lecturas = 0;

  @override
  Future<EstadoCuentaProveedor> estado() {
    lecturas++;
    return super.estado();
  }
}

/// Un repositorio que todavía no responde.
class _RepoLento extends CuentaProveedorDemo {
  @override
  Future<EstadoCuentaProveedor> estado() => Future.any([]);
}

Future<void> _montar(
  WidgetTester tester,
  CuentaProveedorRepositorio repo, {
  double escala = 1,
  bool asentar = true,
  BusDeCambios? bus,
}) async {
  tester.view.physicalSize = const Size(720, 1440);
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CuentaProveedorRepositorio>.value(value: repo),
        RepositoryProvider<BusDeCambios?>.value(value: bus),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: const Scaffold(
          body: PuertaAprobacion(child: Text('MAPA-DE-SOLICITUDES')),
        ),
      ),
    ),
  );
  if (asentar) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

EstadoCuentaProveedor _con(
  EstadoAprobacion a, {
  String? motivo,
  SiguientePasoProveedor? siguientePaso,
  List<TipoDocumentoProveedor> faltantes = const [
    TipoDocumentoProveedor.cedulaAnverso,
  ],
  List<TipoDocumentoProveedor>? porSubir,
}) => EstadoCuentaProveedor(
  proveedorId: 1,
  aprobacion: a,
  motivo: motivo,
  siguientePaso: siguientePaso,
  documentosFaltantes: faltantes,
  documentosPorSubir: porSubir,
  aptoParaOfertas: a == EstadoAprobacion.aprobado,
  disponibilidad: const EstadoDisponibilidad(valor: Disponibilidad.disponible),
  disponibilidadEmpresa: const EstadoDisponibilidad(
    valor: Disponibilidad.disponible,
  ),
);

void main() {
  testWidgets('aprobado: deja pasar al mapa', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(estado: _con(EstadoAprobacion.aprobado)),
    );
    expect(find.text('MAPA-DE-SOLICITUDES'), findsOneWidget);
  });

  testWidgets('en revisión: no hay mapa, dice qué falta y ofrece subirlo', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(estado: _con(EstadoAprobacion.pendiente)),
    );
    expect(find.text('MAPA-DE-SOLICITUDES'), findsNothing);
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);
    expect(find.text('Cédula de identidad, anverso'), findsOneWidget);
    // Lo que falta se toca para completarlo: no hay botones de más.
    expect(
      find.byKey(const Key('cuenta-falta-cedula_anverso')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('cuenta-subir-documentos')), findsNothing);
    expect(find.byKey(const Key('cuenta-actualizar')), findsNothing);
  });

  testWidgets('un documento enviado (en revisión) ya no es un pendiente', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _con(
          EstadoAprobacion.pendiente,
          siguientePaso: SiguientePasoProveedor.subirDocumentos,
          faltantes: const [
            TipoDocumentoProveedor.selfie,
            TipoDocumentoProveedor.cedulaAnverso,
          ],
          porSubir: const [TipoDocumentoProveedor.selfie],
        ),
      ),
    );
    expect(find.byKey(const Key('cuenta-falta-selfie')), findsOneWidget);
    expect(find.byKey(const Key('cuenta-falta-cedula_anverso')), findsNothing);
  });

  testWidgets('sin dron: la fila «Tu dron» se toca para registrarlo', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _con(
          EstadoAprobacion.pendiente,
          siguientePaso: SiguientePasoProveedor.registrarDron,
          faltantes: const [],
        ),
      ),
    );
    expect(find.byKey(const Key('cuenta-falta-dron')), findsOneWidget);
    expect(find.text('Tu dron'), findsOneWidget);
  });

  testWidgets('en revisión sin pendientes: lleva al mapa (ADR 0058)', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _con(
          EstadoAprobacion.pendiente,
          siguientePaso: SiguientePasoProveedor.enRevision,
          faltantes: const [TipoDocumentoProveedor.selfie],
          porSubir: const [],
        ),
      ),
    );
    expect(find.text('MAPA-DE-SOLICITUDES'), findsOneWidget);
  });

  testWidgets('rechazado: sigue en el Estado de cuenta para corregir', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _con(
          EstadoAprobacion.rechazado,
          siguientePaso: SiguientePasoProveedor.corregir,
        ),
      ),
    );
    expect(find.text('MAPA-DE-SOLICITUDES'), findsNothing);
  });

  testWidgets('el aviso del servidor de que la cuenta cambió la relee sola', (
    tester,
  ) async {
    final bus = BusDeCambios();
    addTearDown(bus.cerrar);
    final repo = _RepoContado(estado: _con(EstadoAprobacion.pendiente));
    await _montar(tester, repo, bus: bus);
    final antes = repo.lecturas;
    bus.publicarCuentaActualizada();
    await tester.pumpAndSettle();
    expect(repo.lecturas, antes + 1);
  });

  testWidgets('rechazado: muestra el motivo y permite reenviar', (
    tester,
  ) async {
    await _montar(
      tester,
      CuentaProveedorDemo(
        estado: _con(EstadoAprobacion.rechazado, motivo: 'Foto ilegible'),
      ),
    );
    expect(find.text('Motivo: Foto ilegible'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cuenta-reenviar')));
    await tester.pumpAndSettle();
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);
  });

  testWidgets('al 200 % no desborda', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(estado: _con(EstadoAprobacion.pendiente)),
      escala: 2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pendiente: el paso a paso marca Documentos y la pastilla no '
      'es ámbar', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(estado: _con(EstadoAprobacion.pendiente)),
    );
    final pasos = tester.widget<IndicadorPasosCampo>(
      find.byKey(const Key('cuenta-pasos')),
    );
    expect(pasos.pasos, ['Registro', 'Documentos', 'Revisión']);
    expect(pasos.actual, 1);
    for (final chip in tester.widgetList<ChipEstadoMarketplace>(
      find.byType(ChipEstadoMarketplace),
    )) {
      expect(chip.tono, isNot(TonoEstado.alerta));
    }
  });

  testWidgets('rechazada: sin paso a paso', (tester) async {
    await _montar(
      tester,
      CuentaProveedorDemo(estado: _con(EstadoAprobacion.rechazado)),
    );
    expect(find.byKey(const Key('cuenta-pasos')), findsNothing);
  });

  testWidgets('cargando: la página con su cabecera y un esqueleto', (
    tester,
  ) async {
    await _montar(tester, _RepoLento(), asentar: false);
    expect(find.byType(PaginaPerfilCampo), findsOneWidget);
    expect(find.byKey(const Key('cuenta-cargando')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
