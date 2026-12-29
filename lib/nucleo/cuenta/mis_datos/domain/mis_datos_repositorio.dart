import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';

/// Los datos propios de la cuenta (cliente u operador), tal como los entrega
/// el servidor, para la página «Mis datos». Las dos apps hablan con el mismo `/api/cuenta/mis-datos`.
abstract interface class MisDatosRepositorio {
  Future<MisDatos> cargar();
}
