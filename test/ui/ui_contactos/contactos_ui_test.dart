import 'package:agroya/cliente/solicitar/presentation/campo_detalle_hectareas.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/contactos/data/contactos_demo.dart';
import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:agroya/nucleo/contactos/domain/contactos_repositorio.dart';
import 'package:agroya/nucleo/contactos/presentation/contactos_pantalla.dart';
import 'package:agroya/nucleo/contactos/presentation/hoja_contacto.dart';
import 'package:agroya/nucleo/contactos/presentation/hoja_numero.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/trabajo/presentation/secciones_trabajo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/presentation/observaciones_cliente.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui_negociacion_cliente/ayudas.dart';

const _detalle =
    'Son 3 lotes: dos juntos de 20 ha y uno aparte de 10 ha cruzando el '
    'camino.';

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.cliente,
  Size tamano = Variante.amplio,
  ContactosRepositorio? contactos,
}) async {
  tester.view
    ..physicalSize = tamano
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Árbol nuevo en cada variante.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    RepositoryProvider<ContactosRepositorio>.value(
      value: contactos ?? ContactosDemo(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: pantalla,
      ),
    ),
  );
  await asentar(tester);
}

Widget _trabajo() => Scaffold(
  body: ListView(
    padding: const EdgeInsets.all(16),
    children: const [
      TarjetaOtraParteTrabajo(
        rotulo: 'Cliente',
        nombre: 'Rosario Antelo Vaca',
        telefono: '+59176543210',
        otrosNumeros: [
          PersonaContacto(
            nombre: 'Mario Suárez Rojas',
            telefono: '+59171234567',
          ),
        ],
      ),
      SizedBox(height: 16),
      DetalleHectareas(_detalle),
    ],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentes);

  testWidgets('lista con contador; al máximo no ofrece agregar', (
    tester,
  ) async {
    await _montar(tester, const ContactosPantalla());
    expect(find.text('2 de 5'), findsOneWidget);
    expect(find.byKey(const ValueKey('contacto-agregar')), findsOneWidget);

    await _montar(
      tester,
      const ContactosPantalla(),
      contactos: ContactosDemo(maximo: 2),
    );
    expect(find.byKey(const ValueKey('contacto-agregar')), findsNothing);
    expect(find.byKey(const ValueKey('contactos-lleno')), findsOneWidget);
  });

  testWidgets('vacío orienta; agrega y elimina con confirmación', (
    tester,
  ) async {
    final repo = ContactosDemo(iniciales: const []);
    await _montar(tester, const ContactosPantalla(), contactos: repo);
    expect(find.byKey(const ValueKey('contactos-vacio')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('contacto-agregar')));
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('contacto-guardar')));
    await tester.pump();
    expect(find.text('Escribe el nombre.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('contacto-nombre')),
      'Ana',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-celular')),
      '71234567',
    );
    await tester.tap(find.byKey(const ValueKey('contacto-guardar')));
    await asentar(tester);
    final creado = (await repo.listar()).contactos.single;
    expect(creado.telefono, '+59171234567');

    await tester.tap(find.byKey(ValueKey('contacto-quitar-${creado.id}')));
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('contacto-confirmar-quitar')));
    await asentar(tester);
    expect((await repo.listar()).contactos, isEmpty);
  });

  testWidgets('cada número abre la hoja y se puede copiar', (tester) async {
    final copiados = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiados.add((call.arguments as Map)['text']);
        }
        return null;
      },
    );
    await _montar(tester, _trabajo(), flavor: Flavor.operador);
    for (final clave in ['trabajo-contacto', 'trabajo-otro-0']) {
      await tester.tap(find.byKey(ValueKey(clave)));
      await asentar(tester);
      expect(find.byKey(const ValueKey('numero-llamar')), findsOneWidget);
      expect(find.byKey(const ValueKey('numero-whatsapp')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('numero-copiar')));
      await asentar(tester);
    }
    expect(copiados, ['+59176543210', '+59171234567']);
    expect(find.text('Número copiado'), findsOneWidget);
  });

  testWidgets('si WhatsApp no se abre, lo dice y el número queda', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async => false,
    );
    await _montar(tester, _trabajo());
    await tester.tap(find.byKey(const ValueKey('trabajo-otro-0')));
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('numero-whatsapp')));
    await asentar(tester);
    expect(find.byKey(const ValueKey('numero-fallo')), findsOneWidget);
    expect(find.byKey(const ValueKey('numero-copiar')), findsOneWidget);
  });

  testWidgets('sin otros números no muestra la sección', (tester) async {
    await _montar(
      tester,
      const Scaffold(
        body: TarjetaOtraParteTrabajo(
          rotulo: 'Cliente',
          nombre: 'Ana',
          telefono: '+59171234567',
        ),
      ),
    );
    expect(find.text('Otros números'), findsNothing);
  });

  testWidgets('el detalle de las hectáreas cuenta hasta 500', (tester) async {
    final control = TextEditingController();
    addTearDown(control.dispose);
    await _montar(
      tester,
      Scaffold(body: CampoDetalleHectareas(controller: control)),
    );
    await tester.enterText(find.byType(TextField), 'a' * 600);
    await tester.pump();
    expect(control.text.length, 500);
    expect(find.text('500/500'), findsOneWidget);
  });

  test('WhatsApp no antepone 591 a un número que ya trae «+»', () {
    expect(HojaNumero.paraWhatsApp('+50312345'), '50312345');
    expect(HojaNumero.paraWhatsApp('71234567'), '59171234567');
  });

  testWidgets('editar un número extranjero no muestra el +591', (tester) async {
    for (final (telefono, prefijo) in [
      ('+5491112345678', findsNothing),
      ('+59171234567', findsOneWidget),
    ]) {
      await _montar(
        tester,
        Scaffold(
          body: HojaContacto(
            contacto: ContactoReferencia(
              id: 1,
              nombre: 'Ana',
              telefono: telefono,
            ),
            guardar: (_) => throw StateError('no se guarda'),
          ),
        ),
      );
      expect(find.text('+591'), prefijo, reason: telefono);
    }
  });

  testWidgets('a 200 % y 360 dp: ejemplo aparte y primera tarjeta a la vista', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final control = TextEditingController();
    addTearDown(control.dispose);
    await _montar(
      tester,
      Scaffold(
        body: ListView(children: [CampoDetalleHectareas(controller: control)]),
      ),
      tamano: Variante.compacto,
    );
    final ejemplo = find.textContaining('dos juntos');
    expect(
      tester.getTopLeft(ejemplo).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('0/500')).dy),
    );

    await _montar(tester, const ContactosPantalla(), tamano: Variante.compacto);
    final lista = (await tester.runAsync(() => ContactosDemo().listar()))!;
    expect(
      find.text(lista.contactos.first.nombre).hitTestable(),
      findsOneWidget,
    );
  });

  for (final modo in [ModoVisualCampo.claro, ModoVisualCampo.oscuro]) {
    for (final tamano in [Variante.compacto, Variante.amplio]) {
      final sufijo = '${modo.name}_${tamano.width.toInt()}';
      testWidgets('golden · $sufijo', skip: saltarGolden, (tester) async {
        Future<void> capturar(String nombre) => expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${nombre}_$sufijo.png'),
        );
        await _montar(
          tester,
          const ContactosPantalla(),
          modo: modo,
          tamano: tamano,
        );
        await capturar('lista');
        await tester.tap(find.byKey(const ValueKey('contacto-agregar')));
        await asentar(tester);
        await capturar('hoja_contacto');
        await _montar(
          tester,
          _trabajo(),
          modo: modo,
          tamano: tamano,
          flavor: Flavor.operador,
        );
        await capturar('trabajo');
        await tester.tap(find.byKey(const ValueKey('trabajo-otro-0')));
        await asentar(tester);
        await capturar('hoja_numero');
      });
    }
  }
}
