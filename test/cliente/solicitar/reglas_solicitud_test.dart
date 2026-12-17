import 'package:agroya/cliente/solicitar/domain/reglas_solicitud.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_solicitar.dart';

void main() {
  group('polígono a hectáreas decimales', () {
    test('un cuadrado de 1.000 m de lado da 100 ha', () {
      final hectareas = hectareasDePoligono(contornoDePrueba);
      expect(hectareas, isA<Decimal>());
      expect(hectareas.scale, lessThanOrEqualTo(1));
      expect(hectareas, greaterThan(Decimal.parse('99')));
      expect(hectareas, lessThan(Decimal.parse('101')));
    });

    test('el sentido en que se marcan las esquinas no cambia el área', () {
      expect(
        hectareasDePoligono(contornoDePrueba.reversed.toList()),
        hectareasDePoligono(contornoDePrueba),
      );
    });

    test('menos de tres esquinas no encierran superficie', () {
      expect(hectareasDePoligono(const []), Decimal.zero);
      expect(hectareasDePoligono(contornoDePrueba.sublist(0, 2)), Decimal.zero);
    });

    test('el área calculada de un lote demo se acerca a la declarada', () {
      final repo = RepositorioEspia();
      for (final lote in repo.almacen.datos.lotes) {
        final calculada = hectareasDePoligono(lote.poligono);
        final diferencia = (calculada - lote.hectareas).abs();
        expect(
          diferencia < lote.hectareas * Decimal.parse('0.1'),
          isTrue,
          reason: '${lote.nombre}: $calculada vs ${lote.hectareas}',
        );
      }
    });

    test('un punto adentro y uno afuera del contorno', () {
      expect(
        poligonoContiene(contornoDePrueba, const GeoPunto(-16.935, -62.625)),
        isTrue,
      );
      expect(
        poligonoContiene(contornoDePrueba, const GeoPunto(-16.90, -62.625)),
        isFalse,
      );
    });
  });

  group('hectáreas escritas por el cliente', () {
    test('acepta coma o punto y nunca pasa por double', () {
      expect(ReglasSolicitud.parsearHectareas('85,5'), Decimal.parse('85.5'));
      expect(ReglasSolicitud.parsearHectareas('85.5'), Decimal.parse('85.5'));
      expect(ReglasSolicitud.parsearHectareas(' 120 '), Decimal.fromInt(120));
      // 0,1 + 0,2 en double no es 0,3; en decimal sí.
      expect(
        ReglasSolicitud.parsearHectareas('0,1')! +
            ReglasSolicitud.parsearHectareas('0,2')!,
        Decimal.parse('0.3'),
      );
    });

    test('rechaza vacío, texto, cero, exceso de decimales y de superficie', () {
      expect(ReglasSolicitud.errorDeHectareas(''), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('abc'), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('1,2,3'), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('0'), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('10,123'), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('5001'), isNotNull);
      expect(ReglasSolicitud.errorDeHectareas('85,5'), isNull);
      expect(ReglasSolicitud.errorDeHectareas('5000'), isNull);
    });
  });

  group('fecha deseada', () {
    test('se ofrece de hoy a la anticipación máxima de 365 días', () {
      final fechas = ReglasSolicitud.fechasDisponibles(ahoraDePrueba);
      expect(fechas, hasLength(366));
      expect(fechas.first, DateTime(2026, 11, 23));
      expect(fechas.last, DateTime(2027, 11, 23));
    });

    test('hoy es válida; ayer y más allá de 365 días son inválidas', () {
      String? error(DateTime f) =>
          ReglasSolicitud.errorDeFecha(f, ahoraDePrueba);
      expect(error(DateTime(2026, 11, 23, 23, 59)), isNull);
      expect(error(DateTime(2026, 11, 23)), isNull);
      expect(error(DateTime(2026, 11, 22, 23, 59)), isNotNull);
      expect(error(DateTime(2026, 11, 22)), isNotNull);
      expect(error(DateTime(2027, 11, 24)), isNotNull);
      expect(error(DateTime(2026, 11, 24)), isNull);
      expect(
        error(DateTime(2027, 2, 9)),
        isNull,
        reason: 'se pide hoy para las lluvias de febrero',
      );
      expect(error(DateTime(2027, 11, 23)), isNull);
    });

    test('solo un pedido para mañana sugiere marcarla urgente', () {
      expect(
        ReglasSolicitud.sugerirUrgente(DateTime(2026, 11, 24), ahoraDePrueba),
        isTrue,
      );
      expect(
        ReglasSolicitud.sugerirUrgente(DateTime(2026, 11, 25), ahoraDePrueba),
        isFalse,
      );
    });
  });

  group('fecha límite de una urgente', () {
    ErrorFechaLimite? error(DateTime? f, {DateTime? deseada}) =>
        ReglasSolicitud.errorDeFechaLimite(
          f,
          ahoraDePrueba,
          fechaDeseada: deseada,
        );

    test('se ofrece de hoy hasta el tope', () {
      final fechas = ReglasSolicitud.fechasLimiteDisponibles(ahoraDePrueba);
      expect(fechas.first, DateTime(2026, 11, 23));
      expect(fechas.last, DateTime(2026, 12, 7));
    });

    test(
      'obligatoria, no pasada, dentro del tope y no antes de la deseada',
      () {
        expect(error(null), ErrorFechaLimite.requerida);
        expect(error(DateTime(2026, 11, 22)), ErrorFechaLimite.pasada);
        expect(error(DateTime(2026, 12, 8)), ErrorFechaLimite.fueraDeRango);
        expect(
          error(DateTime(2026, 11, 24), deseada: DateTime(2026, 11, 26)),
          ErrorFechaLimite.anteriorAFechaDeseada,
        );
        expect(error(DateTime(2026, 11, 23)), isNull);
        expect(
          error(DateTime(2026, 11, 26), deseada: DateTime(2026, 11, 26)),
          isNull,
        );
      },
    );
  });

  group('ventana del periodo', () {
    test('termina tres días después de la fecha deseada', () {
      final v = ReglasSolicitud.ventanaPara(DateTime(2026, 12, 29, 15));
      expect(v.desde, DateTime(2026, 12, 29));
      expect(v.hasta, DateTime(2027, 1, 1));
    });

    test('una urgente no pasa de su fecha límite', () {
      final v = ReglasSolicitud.ventanaPara(
        DateTime(2026, 12, 10),
        fechaLimite: DateTime(2026, 12, 11),
      );
      expect(v.hasta, DateTime(2026, 12, 11));
    });

    test('una fecha límite lejana o anterior a la fecha se ignora', () {
      final f = DateTime(2026, 12, 10);
      expect(
        ReglasSolicitud.ventanaPara(
          f,
          fechaLimite: DateTime(2026, 12, 20),
        ).hasta,
        DateTime(2026, 12, 13),
      );
      expect(
        ReglasSolicitud.ventanaPara(
          f,
          fechaLimite: DateTime(2026, 12, 9),
        ).hasta,
        DateTime(2026, 12, 13),
      );
    });
  });
}
