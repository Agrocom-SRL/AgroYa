import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/ui/saludo_por_hora.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime a(int hora, [int minuto = 0]) => DateTime(2026, 12, 1, hora, minuto);

  group('FranjaDelDia.de', () {
    test('de 5:00 a 11:59 es mañana', () {
      expect(FranjaDelDia.de(a(5)), FranjaDelDia.manana);
      expect(FranjaDelDia.de(a(9)), FranjaDelDia.manana);
      expect(FranjaDelDia.de(a(11, 59)), FranjaDelDia.manana);
    });

    test('de 12:00 a 18:59 es tarde', () {
      expect(FranjaDelDia.de(a(12)), FranjaDelDia.tarde);
      expect(FranjaDelDia.de(a(15)), FranjaDelDia.tarde);
      expect(FranjaDelDia.de(a(18, 59)), FranjaDelDia.tarde);
    });

    test('de 19:00 a 4:59 es noche', () {
      expect(FranjaDelDia.de(a(19)), FranjaDelDia.noche);
      expect(FranjaDelDia.de(a(23, 59)), FranjaDelDia.noche);
      expect(FranjaDelDia.de(a(0)), FranjaDelDia.noche);
      expect(FranjaDelDia.de(a(4, 59)), FranjaDelDia.noche);
    });
  });

  test('cada franja tiene su texto', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    expect(FranjaDelDia.manana.saludo(l10n), 'Buenos días');
    expect(FranjaDelDia.tarde.saludo(l10n), 'Buenas tardes');
    expect(FranjaDelDia.noche.saludo(l10n), 'Buenas noches');
  });
}
