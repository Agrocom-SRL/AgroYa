// El aviso de la cuenta, uno solo para las dos apps (ADR 0063): qué falta
// enviar, qué se rechazó y qué está en revisión, con el camino al Estado de
// cuenta. Con goldens del cliente y del operador, y al 200 %.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/hoja_cuenta_en_revision.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_operador/ayudas.dart'
    show cargarFuentes, conGoldens;

class _Repo implements EstadoCuentaRepositorio {
  const _Repo(this.valor);

  final EstadoCuenta valor;

  @override
  Future<EstadoCuenta> cargar() async => valor;
}

/// Una de cada: sin enviar, rechazada con motivo y en revisión.
const _mezcla = EstadoCuenta(
  aprobacion: EstadoAprobacion.pendiente,
  documentosFaltantes: ['selfie', 'cedula_anverso', 'cedula_reverso'],
  documentosPorSubir: ['cedula_anverso', 'cedula_reverso'],
  rechazos: {'cedula_reverso': 'Se ve borrosa'},
  puedePublicar: false,
  puedeOfertar: false,
);

const _enviado = EstadoCuenta(
  aprobacion: EstadoAprobacion.pendiente,
  documentosFaltantes: ['selfie'],
  documentosPorSubir: [],
  puedePublicar: false,
  puedeOfertar: false,
);

Future<void> _montar(
  WidgetTester tester,
  EstadoCuenta estado, {
  bool operador = false,
  double escala = 1,
  Widget? cuerpo,
  VoidCallback? alVolver,
}) async {
  tester.view.physicalSize = const Size(720, 1280);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<EstadoCuentaRepositorio>.value(
      value: _Repo(estado),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: operador ? Flavor.operador : Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child:
                  cuerpo ??
                  AvisoAncladoCuenta(
                    child: AvisoEstadoCuenta(
                      estado: estado,
                      paraOperador: operador,
                      alVolver: alVolver,
                    ),
                  ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(cargarFuentes);

  testWidgets('dice qué falta, qué se rechazó y qué está en revisión', (
    tester,
  ) async {
    var vueltas = 0;
    await _montar(tester, _mezcla, alVolver: () => vueltas++);
    expect(find.text('Falta enviar: el anverso de tu cédula.'), findsOneWidget);
    expect(
      find.text('Rechazado: el reverso de tu cédula. Motivo: Se ve borrosa'),
      findsOneWidget,
    );
    expect(find.text('En revisión: tu selfie.'), findsOneWidget);
    expect(find.textContaining('podrás publicar solicitudes'), findsOneWidget);
    await tester.tap(find.text('Verificar identidad'));
    await tester.pumpAndSettle();
    expect(find.byType(EstadoCuentaPantalla), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(vueltas, 1);
  });

  testWidgets('con todo enviado: en revisión, sin pedir nada', (tester) async {
    await _montar(tester, _enviado, operador: true);
    expect(find.text('Tu cuenta está en revisión'), findsOneWidget);
    expect(find.textContaining('Falta enviar'), findsNothing);
    expect(find.textContaining('Ya enviaste todo'), findsOneWidget);
    expect(find.byKey(const Key('aviso-cuenta-abrir')), findsNothing);
  });

  testWidgets('sin la lectura del servidor no afirma que ya envió todo', (
    tester,
  ) async {
    await _montar(
      tester,
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.pendiente,
        lectura: LecturaEstadoCuenta.sinRed,
      ),
    );
    expect(find.textContaining('Ya enviaste todo'), findsNothing);
    expect(find.text('Ver estado de cuenta'), findsOneWidget);
  });

  testWidgets('sin dron: lo dice y lleva al estado de cuenta', (tester) async {
    await _montar(
      tester,
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.pendiente,
        documentosPorSubir: [],
        siguientePaso: 'registrar_dron',
      ),
      operador: true,
    );
    expect(find.text('Falta registrar tu dron.'), findsOneWidget);
    expect(find.text('Ver estado de cuenta'), findsOneWidget);
  });

  testWidgets('aprobada sin equipo apto: dice por qué no puede ofertar', (
    tester,
  ) async {
    await _montar(
      tester,
      const EstadoCuenta(
        aprobacion: EstadoAprobacion.aprobado,
        aptitud: AptitudCuenta(
          apto: false,
          motivos: [MotivoNoApto.dronNoAprobado, 'motivo_futuro'],
        ),
      ),
      operador: true,
    );
    expect(find.text('Todavía no puedes ofertar'), findsOneWidget);
    expect(
      find.text('Todavía no tienes un dron aprobado para ofertar.'),
      findsOneWidget,
    );
    expect(
      find.text('Falta algo en tu cuenta. Escribe a soporte.'),
      findsOneWidget,
    );
    expect(find.text('Ver estado de cuenta'), findsOneWidget);
  });

  testWidgets('la hoja al publicar u ofertar es el mismo aviso y siempre '
      'lleva al estado de cuenta', (tester) async {
    await _montar(
      tester,
      _enviado,
      cuerpo: Builder(
        builder: (context) => TextButton(
          onPressed: () => mostrarHojaCuentaEnRevision(
            context,
            estado: _enviado,
            paraOperador: false,
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(AvisoEstadoCuenta), findsOneWidget);
    await tester.tap(find.byKey(const Key('aviso-cuenta-abrir')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hoja-cuenta-en-revision')), findsNothing);
    expect(find.byType(EstadoCuentaPantalla), findsOneWidget);
  });

  for (final operador in [false, true]) {
    for (final escala in [1.0, 2.0]) {
      final id =
          'aviso_cuenta_${operador ? 'operador' : 'cliente'}_360x640'
          '_x${escala.toInt()}';
      testWidgets(id, (tester) async {
        await _montar(tester, _mezcla, operador: operador, escala: escala);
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
