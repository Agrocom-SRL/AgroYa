// «Hectáreas» del operador contra la API: suma por mes los trabajos
// terminados de `GET /api/proveedores/mi/servicios`.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/operador/perfil/data/perfil_red.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../cliente/red/dobles_red.dart';

Map<String, Object?> _servicio(
  String estado,
  String? hectareas, {
  String? iniciada,
  String? ventana,
}) => {
  'id': 1,
  'estado': estado,
  'hectareas_ejecutadas': hectareas,
  'iniciada_en': iniciada,
  'ventana_desde': ventana,
  'updated_at': '2026-12-20T12:00:00+00:00',
};

void main() {
  Future<List<(String, Decimal)>> leer(List<Object?> servicios) async {
    final e = EntornoRed();
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      cuerpo: {'servicios': servicios},
    );
    final repo = PerfilRed(
      MarketplaceHttp(e.api),
      reloj: () => DateTime(2026, 12, 28),
    );
    return [
      for (final m in await repo.hectareasPorMes()) (m.etiqueta, m.hectareas),
    ];
  }

  test('suma los terminados en el mes en que se hicieron', () async {
    final meses = await leer([
      _servicio('finalizada', '80.5000', iniciada: '2026-12-10T12:00:00+00:00'),
      _servicio('calificada', '20.0000', ventana: '2026-12-02'),
      _servicio('calificada', '30.0000', ventana: '2026-11-15'),
      _servicio('en_ejecucion', '99.0000', ventana: '2026-12-02'),
      _servicio('cancelada', '99.0000', ventana: '2026-12-02'),
      _servicio('finalizada', '99.0000', ventana: '2025-12-02'),
      _servicio('finalizada', null, ventana: '2026-12-02'),
    ]);
    expect(meses, hasLength(6));
    expect(meses.last.$2, Decimal.parse('100.5'));
    expect(meses[4].$2, Decimal.parse('30'));
    expect(meses.take(4).every((m) => m.$2 == Decimal.zero), isTrue);
  });

  test('sin trabajos deja los seis meses en cero', () async {
    final meses = await leer([]);
    expect(meses, hasLength(6));
    expect(meses.every((m) => m.$2 == Decimal.zero), isTrue);
  });
}
