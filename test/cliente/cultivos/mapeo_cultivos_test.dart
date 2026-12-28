import 'package:agroya/cliente/cultivos/data/mapeo_cultivos.dart';
import 'package:agroya/cliente/cultivos/domain/cultivo_sugerido.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee nombres sin repetidos, con su categoría', () {
    expect(
      MapeoCultivos.sugeridos([
        {'id': 1, 'nombre': 'Soya', 'categoria': 'cultivo'},
        {'id': 2, 'nombre': ' Maíz '},
        {'id': 3, 'nombre': 'soya'},
        {'id': 4, 'nombre': 'Pasto', 'categoria': 'pastura'},
        {'id': 5, 'nombre': ' '},
      ]),
      const [
        CultivoSugerido('Soya'),
        CultivoSugerido('Maíz'),
        CultivoSugerido('Pasto', categoria: CategoriaDeCultivo.pastura),
      ],
    );
    expect(MapeoCultivos.sugeridos(null), isEmpty);
  });
}
