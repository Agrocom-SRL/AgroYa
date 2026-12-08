import 'package:decimal/decimal.dart';

/// Dinero y hectáreas viajan como string decimal en el contrato de API
/// (invariante 9 de CLAUDE.md; ver docs/decisiones/0002 de este repo). Los
/// DTO se mapean a mano (ADR 0001): este convertidor es la lectura y la
/// escritura de ese string.
class DecimalJsonConverter {
  const DecimalJsonConverter();

  Decimal fromJson(String json) => Decimal.parse(json);

  String toJson(Decimal object) => object.toString();
}
