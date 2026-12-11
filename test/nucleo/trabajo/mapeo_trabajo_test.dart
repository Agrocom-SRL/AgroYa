import 'package:agroya/nucleo/trabajo/data/mapeo_trabajo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _cruda(String causa, {String estado = 'firme'}) => {
  'tramo': 'cercana',
  'peso': 2,
  'puntos': 2,
  'causa': causa,
  'estado': estado,
  'promedio_actual': '4.60',
  'promedio_resultante': '4.30',
  'puntos_90d_actual': 1,
  'puntos_90d_resultante': 3,
  'nivel_actual': 'aviso',
  'nivel_resultante': 'prioridad_baja',
  'propone_suspension': false,
  'horas_para_evidencia': 0,
  'version_consecuencia': 'abc',
};

void main() {
  test('mapea la consecuencia por causa con decimales exactos', () {
    final c = MapeoTrabajo.consecuencias({
      'parte': 'proveedor',
      'inicio_desde': '2026-12-15',
      'inicio_hasta': '2026-12-31',
      'trabajo_iniciado': false,
      'consecuencias': {
        'propia': _cruda('propia'),
        'fuerza_mayor': _cruda('fuerza_mayor', estado: 'provisional')
          ..['horas_para_evidencia'] = 72,
      },
    });
    expect(c.parte, ParteTrabajo.proveedor);
    expect(c.inicioDesde, DateTime(2026, 12, 15));
    expect(c.trabajoIniciado, isFalse);
    expect(c.causas, [CausaRescision.propia, CausaRescision.fuerzaMayor]);
    final propia = c.de(CausaRescision.propia)!;
    expect(propia.tramo, TramoRescision.cercana);
    expect(propia.promedioResultante, Decimal.parse('4.30'));
    expect(propia.nivelResultante, NivelReincidencia.prioridadBaja);
    expect(propia.provisional, isFalse);
    expect(propia.version, 'abc');
    final provisional = c.de(CausaRescision.fuerzaMayor)!;
    expect(provisional.provisional, isTrue);
    expect(provisional.horasParaEvidencia, 72);
  });

  test(
    'un tramo desconocido cae en sin_tramo; sin penalización se detecta',
    () {
      final c = MapeoTrabajo.consecuencia({
        ..._cruda('propia'),
        'tramo': 'nuevo',
        'peso': 0,
        'puntos': 0,
      });
      expect(c.tramo, TramoRescision.sinTramo);
      expect(c.sinPenalizacion, isTrue);
    },
  );

  test('toma la consecuencia vigente de un 409 consecuencia_cambio', () {
    final c = MapeoTrabajo.consecuenciaDeConflicto({
      'codigo': 'consecuencia_cambio',
      'consecuencia': _cruda('propia'),
    });
    expect(c?.version, 'abc');
    expect(MapeoTrabajo.consecuenciaDeConflicto({'codigo': 'x'}), isNull);
    expect(MapeoTrabajo.consecuenciaDeConflicto(null), isNull);
  });

  test('con() reemplaza solo la consecuencia de esa causa', () {
    final c = MapeoTrabajo.consecuencias({
      'parte': 'cliente',
      'trabajo_iniciado': true,
      'consecuencias': {'propia': _cruda('propia')},
    });
    final nueva = MapeoTrabajo.consecuencia({
      ..._cruda('propia'),
      'version_consecuencia': 'nueva',
    });
    expect(c.con(nueva).de(CausaRescision.propia)!.version, 'nueva');
    expect(c.con(nueva).trabajoIniciado, isTrue);
  });
}
