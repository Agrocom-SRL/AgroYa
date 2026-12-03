// La letra estable de cada operador antes de adjudicar y la hoja de
// contraoferta (1j): punto de partida, total en vivo y lo que devuelve.

import 'package:agrocom_field/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agrocom_field/cliente/ofertas/presentation/alias_operadores.dart';
import 'package:agrocom_field/cliente/ofertas/presentation/hoja_contraoferta.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal _d(String v) => Decimal.parse(v);

OfertaRecibida _oferta(String id, String proveedor) => OfertaRecibida(
  id: id,
  solicitudId: '1',
  numero: 1,
  autor: AutorOferta.proveedor,
  precioHa: _d('100'),
  montoEstimado: _d('1000'),
  estado: EstadoOferta.vigente,
  proveedor: ProveedorOfertante(
    id: proveedor,
    nombre: 'Nombre de $proveedor',
    calificacion: 4.5,
    calificaciones: 3,
    tasaCancelacion: 0,
  ),
);

void main() {
  group('AliasOperadores', () {
    test('asigna letras en orden de llegada y no las cambia', () {
      final alias = AliasOperadores()
        ..registrar([_oferta('o1', 'p1'), _oferta('o2', 'p2')]);
      expect(alias.letra('p1'), 'A');
      expect(alias.letra('p2'), 'B');
      // Reordenar o una contraoferta (otro id, mismo operador) no cambia nada.
      alias.registrar([
        _oferta('o3', 'p2'),
        _oferta('o4', 'p1'),
        _oferta('o5', 'p3'),
      ]);
      expect(alias.letra('p1'), 'A');
      expect(alias.letra('p2'), 'B');
      expect(alias.letra('p3'), 'C');
    });

    test('un operador que no estaba recibe la siguiente letra', () {
      final alias = AliasOperadores()..registrar([_oferta('o1', 'p1')]);
      expect(alias.letra('nuevo'), 'B');
      expect(alias.letra('nuevo'), 'B');
    });

    test('después de la Z sigue con números', () {
      expect(AliasOperadores.deIndice(0), 'A');
      expect(AliasOperadores.deIndice(25), 'Z');
      expect(AliasOperadores.deIndice(26), '27');
    });
  });

  group('HojaContraoferta', () {
    test('parte del punto medio, hacia abajo, en Bs enteros', () {
      expect(HojaContraoferta.precioInicial(_d('85'), _d('80')), _d('82'));
      expect(HojaContraoferta.precioInicial(_d('121'), _d('110')), _d('115'));
      expect(HojaContraoferta.precioInicial(_d('90'), _d('90')), _d('90'));
      expect(HojaContraoferta.precioInicial(_d('0.5'), _d('0.5')), Decimal.one);
    });

    testWidgets('total en vivo y devuelve precio y mensaje', (tester) async {
      ContraofertaEscrita? resultado;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(
            modo: ModoVisualCampo.claro,
            flavor: Flavor.cliente,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async =>
                      resultado = await mostrarHojaContraoferta(
                        context,
                        alias: 'Operador A',
                        ronda: 2,
                        suOferta: _d('85'),
                        tuPrecioInicial: _d('80'),
                        hectareas: _d('210'),
                      ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Contraofertar a Operador A'), findsOneWidget);
      expect(
        find.text('Ronda 2 · tu respuesta reemplaza la oferta vigente'),
        findsOneWidget,
      );
      expect(find.text('Bs 85/ha'), findsOneWidget);
      expect(find.text('Tu precio inicial: Bs 80/ha'), findsOneWidget);
      expect(find.text('82'), findsOneWidget);
      // 210 ha × Bs 82.
      expect(find.text('Bs 17.220'), findsOneWidget);
      expect(find.text('Contraofertar Bs 82/ha'), findsOneWidget);
      expect(find.text('Aceptar Bs 85/ha'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-menos')));
      await tester.pump();
      expect(find.text('81'), findsOneWidget);
      expect(find.text('Bs 17.010'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('contraoferta-mensaje')),
          matching: find.byType(TextField),
        ),
        '  Incluye   dos pasadas  ',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('contraoferta-enviar')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('contraoferta-enviar')));
      await tester.pumpAndSettle();
      expect(resultado?.precio, _d('81'));
      expect(resultado?.mensaje, 'Incluye dos pasadas');
      expect(resultado?.aceptar, isFalse);
    });

    testWidgets('con su mismo precio la principal es aceptar', (tester) async {
      ContraofertaEscrita? resultado;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(
            modo: ModoVisualCampo.claro,
            flavor: Flavor.cliente,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async =>
                      resultado = await mostrarHojaContraoferta(
                        context,
                        alias: 'Operador A',
                        ronda: 2,
                        suOferta: _d('85'),
                        tuPrecioInicial: _d('84'),
                        hectareas: _d('10'),
                      ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      // Parte de 84: contraofertar es la principal.
      expect(find.byKey(const ValueKey('contraoferta-enviar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selector-mas')));
      await tester.pump();
      // Con 85, su mismo precio, solo queda aceptar.
      expect(find.byKey(const ValueKey('contraoferta-enviar')), findsNothing);
      expect(
        find.byKey(const ValueKey('contraoferta-ayuda-precio')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('contraoferta-aceptar')),
      );
      await tester.tap(find.byKey(const ValueKey('contraoferta-aceptar')));
      await tester.pumpAndSettle();
      expect(resultado?.aceptar, isTrue);
      expect(resultado?.precio, _d('85'));
    });
  });
}
