// Las páginas de edición del perfil usan el campo limpio (sin caja); el
// ingreso, la recuperación y la verificación conservan la caja.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/presentation/cambiar_contrasena_pantalla.dart'
    as seguridad;
import 'package:agrocom_field/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agrocom_field/nucleo/cuenta/data/contrasena_demo.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agrocom_field/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart';
import 'package:agrocom_field/nucleo/cuenta/domain/contrasena_repositorio.dart';
import 'package:agrocom_field/nucleo/cuenta/presentation/cambiar_contrasena_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _datos = DatosPersonales(
  nombre: 'Hugo Antelo',
  correo: 'hugo@ejemplo.com',
  telefono: '+591 77123456',
  empresa: 'Los Tajibos',
  documento: '1234567',
);

Future<void> _montar(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(412, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<DatosPersonalesRepositorio>.value(
          value: DatosPersonalesDemo(
            _datos,
            latencia: Duration.zero,
            reloj: () => DateTime(2026, 11, 27),
          ),
        ),
        RepositoryProvider<ContrasenaRepositorio>.value(
          value: ContrasenaDemo(latencia: Duration.zero),
        ),
        RepositoryProvider<CuentaSeguridadRepositorio>.value(
          value: CuentaSeguridadDemo(),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

List<CampoFormularioMarketplace> _campos(WidgetTester tester) => tester
    .widgetList<CampoFormularioMarketplace>(
      find.byType(CampoFormularioMarketplace),
    )
    .toList();

void _todosLimpiosConIcono(WidgetTester tester, {required int cantidad}) {
  final campos = _campos(tester);
  expect(campos, hasLength(cantidad));
  for (final c in campos) {
    expect(c.estilo, EstiloCampo.limpio, reason: c.etiqueta);
    expect(c.icono, isNotNull, reason: c.etiqueta);
  }
}

void main() {
  testWidgets('Datos personales: los cinco campos son limpios y con ícono', (
    tester,
  ) async {
    await _montar(tester, const DatosPersonalesPantalla());
    _todosLimpiosConIcono(tester, cantidad: 5);
  });

  testWidgets('Cambiar contraseña con código: campos limpios', (tester) async {
    await _montar(tester, const CambiarContrasenaPantalla());
    await tester.tap(find.byKey(const Key('contrasena-enviar-codigo')));
    await tester.pumpAndSettle();
    _todosLimpiosConIcono(tester, cantidad: 3);
  });

  testWidgets('Cambiar contraseña de la seguridad: campos limpios', (
    tester,
  ) async {
    await _montar(tester, const seguridad.CambiarContrasenaPantalla());
    await tester.tap(find.byKey(const Key('canal-sms')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    _todosLimpiosConIcono(tester, cantidad: 2);
  });

  testWidgets('Recuperar acceso conserva la caja', (tester) async {
    await _montar(
      tester,
      const RecuperarAccesoPantalla(app: AppCuenta.proveedor),
    );
    final campos = _campos(tester);
    expect(campos, isNotEmpty);
    for (final c in campos) {
      expect(c.estilo, EstiloCampo.caja, reason: c.etiqueta);
    }
  });
}
