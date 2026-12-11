import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';

/// Los datos propios de la cuenta del proveedor, tal como los entrega el
/// servidor, para la página «Mis datos» (solo lectura).
abstract interface class MisDatosProveedorRepositorio {
  Future<MisDatos> cargar();
}
