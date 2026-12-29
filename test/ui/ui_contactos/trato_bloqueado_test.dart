import 'package:agroya/cliente/ofertas/data/ofertas_red.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/ofertar_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

class _Mercado extends Fake implements MercadoRepositorio {
  _Mercado(this.motivo);

  final String motivo;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<OfertaNegociada>.error(
    OperacionRechazada('Del servidor.', motivo: motivo),
  );
}

Future<OperacionRechazada> _rechazoAlAceptar(
  int codigo,
  String motivo,
  String mensaje,
) async {
  final red = EntornoRed();
  red.servidor.responder(
    'POST',
    '/api/ofertas/7/aceptar',
    codigo: codigo,
    cuerpo: {'codigo': motivo, 'message': mensaje},
  );
  try {
    await OfertasRed(red.http, red.fuente).aceptar('7');
  } on OperacionRechazada catch (e) {
    return e;
  }
  fail('no se rechazó');
}

void main() {
  test('el cliente recibe el motivo de los rechazos de cuenta', () async {
    final otra = await _rechazoAlAceptar(409, 'otra_parte_no_disponible', 'x');
    expect(otra.motivo, 'otra_parte_no_disponible');
    final restringida = await _rechazoAlAceptar(
      403,
      'cuenta_restringida',
      'Tu cuenta está suspendida.',
    );
    expect(restringida.mensaje, 'Tu cuenta está suspendida.');
    expect(esBloqueoDeCuenta(restringida.motivo), isTrue);
    expect(esBloqueoDeCuenta('proveedor_no_habilitado'), isTrue);
    expect(esBloqueoDeCuenta('otra_parte_no_disponible'), isFalse);
  });

  test('al ofertar, «otra parte» sale con el texto neutro', () async {
    final l10n = AppLocalizationsEs();
    final cubit = OfertarCubit(_Mercado('otra_parte_no_disponible'), l10n);
    await cubit.ofertar(solicitudId: 1, tipo: TipoOferta.contraoferta);
    expect(cubit.state.mensaje, l10n.tratoNoDisponible);
    expect(cubit.state.motivo, 'otra_parte_no_disponible');
  });

  testWidgets('la cuenta bloqueada ofrece la salida a Soporte', (tester) async {
    await tester.pumpWidget(
      RepositoryProvider<SoporteRepositorio>.value(
        value: SoporteDemo(),
        child: MaterialApp(
          theme: AgrocomThemeCampo.construir(
            modo: ModoVisualCampo.claro,
            flavor: Flavor.cliente,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  mostrarCuentaBloqueada(context, 'Cuenta suspendida.'),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta suspendida.'), findsOneWidget);
    expect(find.byKey(const ValueKey('bloqueo-soporte')), findsOneWidget);
  });
}
