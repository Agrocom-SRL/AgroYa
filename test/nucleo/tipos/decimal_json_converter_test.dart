import 'package:agroya/nucleo/tipos/decimal_json_converter.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const conversor = DecimalJsonConverter();

  test('lee el string decimal del contrato sin pasar por double', () {
    expect(conversor.fromJson('12.50'), Decimal.parse('12.5'));
    expect(
      conversor.fromJson('0.1') + conversor.fromJson('0.2'),
      Decimal.parse('0.3'),
    );
  });

  test('escribe el decimal como string', () {
    expect(conversor.toJson(Decimal.parse('1234.5')), '1234.5');
  });
}
