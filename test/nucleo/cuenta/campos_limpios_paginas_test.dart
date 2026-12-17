// Las páginas de edición del perfil usan el campo limpio (sin caja); el
// ingreso, la recuperación y la verificación conservan la caja.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _datos = DatosPersonales(
  nombres: 'Hugo',
  apellidos: 'Antelo',
  nombreCompleto: 'Hugo Antelo',
  documento: DocumentoIdentidad(
    tipo: TipoDocumentoIdentidad.ci,
    numero: '1234567',
  ),
  correo: 'hugo@ejemplo.com',
  correoVerificado: true,
  telefono: '+591 77123456',
  telefonoVerificado: true,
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
  testWidgets('Datos personales: los tres campos son limpios y con ícono', (
    tester,
  ) async {
    await _montar(tester, const DatosPersonalesPantalla());
    _todosLimpiosConIcono(tester, cantidad: 3);
  });
}
