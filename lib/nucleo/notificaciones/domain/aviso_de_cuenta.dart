import 'categoria_aviso.dart';

/// Recursos de un aviso que no son la cuenta: el servidor los abre en su
/// propia pantalla y no cambian `mis-datos`.
const _recursosAjenosALaCuenta = {
  'solicitud',
  'oferta',
  'trabajo',
  'reclamo',
  'ticket',
};

/// Si un aviso pudo cambiar la cuenta (`GET /api/cuenta/mis-datos`): la única
/// regla de las dos apps, para el push y para la bandeja.
///
/// Se reconoce por el recurso (`cliente`, `operador`, `proveedor`, `dron`,
/// `documento`, `solicitud_cambio_datos`... todo lo que no es una solicitud,
/// un reclamo o un ticket) o por la categoría «cuenta» (una restricción llega
/// con la solicitud que la originó), nunca por una lista de tipos: un tipo o
/// un recurso que el servidor agregue después también hace releer. De más
/// cuesta una lectura; de menos deja la cuenta vieja en pantalla.
bool avisoCambiaLaCuenta({
  required String recursoTipo,
  required CategoriaAviso categoria,
}) =>
    categoria == CategoriaAviso.cuenta ||
    (recursoTipo.isNotEmpty && !_recursosAjenosALaCuenta.contains(recursoTipo));
