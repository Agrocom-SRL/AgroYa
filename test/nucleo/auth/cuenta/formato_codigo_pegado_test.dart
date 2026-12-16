// Pegar el código (ADR 0049): del SMS o del correo completo se toma el primer
// grupo de 6 dígitos; escribir a mano sigue dejando solo dígitos.

import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_vista.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toma el código de un texto pegado', () {
    expect(
      FormatoCodigoPegado.extraer('Tu código de AgroYa es 123456.'),
      '123456',
    );
    expect(FormatoCodigoPegado.extraer('123 456'), '123456');
    expect(
      FormatoCodigoPegado.extraer('Código: 123-456. Vence en 10 min'),
      '123456',
    );
    expect(FormatoCodigoPegado.extraer('12a3'), '123');
  });

  test('el formateador reemplaza lo pegado por el código', () {
    const f = FormatoCodigoPegado();
    final r = f.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: 'AgroYa: 987 654'),
    );
    expect(r.text, '987654');
    expect(r.selection.baseOffset, 6);
  });
}
