import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el día es el de Bolivia (UTC-4), sin importar la zona', () {
    expect(
      DiaBolivia.de(DateTime.utc(2026, 11, 24, 3, 59)),
      DateTime(2026, 11, 23),
    );
    expect(
      DiaBolivia.de(DateTime.utc(2026, 11, 24, 4)),
      DateTime(2026, 11, 24),
    );
    // El mismo instante en la zona del equipo da el mismo día.
    expect(
      DiaBolivia.de(DateTime.utc(2026, 11, 24, 3, 59).toLocal()),
      DateTime(2026, 11, 23),
    );
    expect(DiaBolivia.de(DateTime.utc(2027)), DateTime(2026, 12, 31));
  });
}
