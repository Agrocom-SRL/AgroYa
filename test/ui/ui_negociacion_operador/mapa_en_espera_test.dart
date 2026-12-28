// Inicio del operador con la cuenta en espera (ADR 0041): en lugar de la lista
// de solicitudes nuevas, el motivo, lo que falta y el acceso a los documentos.
// El servidor decide: `permisos.recibe_solicitudes` o `403 cuenta_en_espera`.

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_pantalla.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../operador/dron/dobles_drones.dart';
import 'ayudas.dart';

class _Repo implements EstadoCuentaRepositorio {
  _Repo(this.valor);
  EstadoCuenta valor;
  @override
  Future<EstadoCuenta> cargar() async => valor;
}

class _Rechaza extends MercadoDemo {
  _Rechaza(super.almacen);

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
  }) {
    throw const OperacionRechazada(
      'Tu cuenta está en espera.',
      codigo: 403,
      motivo: 'cuenta_en_espera',
      detalle: {'codigo': 'cuenta_en_espera', 'motivo': 'Falta tu selfie'},
    );
  }
}

const _espera = EstadoCuenta(
  enEspera: true,
  motivoEspera: 'Faltan tus documentos de identidad.',
  documentosFaltantes: ['selfie', 'documento_identidad'],
  puedePublicar: false,
  recibeSolicitudes: false,
  veSolicitudes: false,
  puedeOfertar: false,
);

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<EstadoCuentaCubit> cubit(EstadoCuenta e) async =>
      EstadoCuentaCubit(_Repo(e))..cargar();

  Future<void> montarMapa(
    WidgetTester tester,
    EstadoCuentaCubit? estado, {
    List<Widget Function(Widget)> envoltorios = const [],
  }) => montar(
    tester,
    Scaffold(
      body: MapaSolicitudesPantalla(reloj: relojFijo, estadoCuenta: estado),
    ),
    dependencias: entorno.dependencias,
    envolverEnScaffold: false,
    envoltorios: envoltorios,
  );

  testWidgets('ve_solicitudes falso: motivo y acceso, sin la lista', (
    tester,
  ) async {
    final c = await cubit(_espera);
    addTearDown(c.close);
    await montarMapa(tester, c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('mercado-en-espera')), findsOneWidget);
    expect(find.textContaining('Tu cuenta está en espera'), findsOneWidget);
    expect(
      find.textContaining('Faltan tus documentos de identidad.'),
      findsOneWidget,
    );
    expect(find.textContaining('tu selfie'), findsOneWidget);
    expect(find.text('Verificar identidad'), findsOneWidget);
    expect(find.byType(MapaSolicitudes), findsNothing);
    await golden(tester, 'mapa_en_espera_412x915_x1');
  });

  testWidgets('sin dato del servidor no bloquea: sigue el mapa', (
    tester,
  ) async {
    await montarMapa(tester, null);
    expect(find.byKey(const Key('mercado-en-espera')), findsNothing);
    expect(find.byType(MapaSolicitudes), findsOneWidget);
  });

  testWidgets('cuenta con permiso y sin documentos: aviso bajo el mapa', (
    tester,
  ) async {
    final c = await cubit(const EstadoCuenta(documentosFaltantes: ['selfie']));
    addTearDown(c.close);
    await montarMapa(tester, c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsOne);
    expect(find.byType(MapaSolicitudes), findsOneWidget);
  });

  testWidgets('en revisión con todo enviado: lo dice y no pide nada', (
    tester,
  ) async {
    final c = await cubit(
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.pendiente,
        documentosFaltantes: ['selfie'],
        documentosPorSubir: [],
        siguientePaso: 'en_revision',
        puedeOfertar: false,
      ),
    );
    addTearDown(c.close);
    await montarMapa(tester, c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);
    // Un solo mensaje corto, en la hoja bajo el mapa y antes de los filtros.
    final aviso = find.text(
      'Ya enviaste todo. Te avisamos cuando puedas ofertar.',
    );
    expect(aviso, findsOneWidget);
    expect(find.textContaining('En revisión:'), findsNothing);
    expect(find.byKey(const Key('aviso-cuenta-explicacion')), findsNothing);
    expect(
      tester.getTopLeft(aviso).dy,
      greaterThan(tester.getTopLeft(find.byType(MapaSolicitudes)).dy + 100),
    );
    expect(
      tester.getTopLeft(aviso).dy,
      lessThan(tester.getTopLeft(find.byType(TextField)).dy),
    );
    expect(find.byKey(const Key('aviso-cuenta-abrir')), findsNothing);
    expect(find.byType(MapaSolicitudes), findsOneWidget);
    await golden(tester, 'mapa_cuenta_en_revision_412x915_x1');
  });

  testWidgets('aprobada con un dron sin fotos: solo un aviso que lleva a '
      'subirlas (ADR 0063)', (tester) async {
    final c = await cubit(
      EstadoCuenta(
        aprobacion: EstadoAprobacion.aprobado,
        drones: [dronDePrueba('7')],
      ),
    );
    addTearDown(c.close);
    await montarMapa(tester, c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MapaSolicitudes), findsOneWidget);
    expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsNothing);
    expect(find.text('Falta subir fotos de tu dron'), findsOneWidget);
    await golden(tester, 'mapa_faltan_fotos_dron_412x915_x1');
    await tester.tap(find.byKey(const Key('aviso-fotos-dron-subir')));
    await tester.pumpAndSettle();
    expect(find.byType(FotosDronPantalla), findsOneWidget);
  });

  testWidgets('403 cuenta_en_espera al listar muestra el motivo', (
    tester,
  ) async {
    await montarMapa(
      tester,
      null,
      envoltorios: [
        (w) => RepositoryProvider<MercadoRepositorio>.value(
          value: _Rechaza(entorno.almacenNegociacion),
          child: w,
        ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('mercado-en-espera')), findsOneWidget);
    expect(find.textContaining('Falta tu selfie'), findsOneWidget);
    expect(find.byType(MapaSolicitudes), findsNothing);
  });
}
