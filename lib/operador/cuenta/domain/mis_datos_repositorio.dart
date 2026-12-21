import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';

/// Los datos propios de la cuenta del proveedor, tal como los entrega el
/// servidor, para la página «Mis datos» (la empresa de referencia se edita).
abstract interface class MisDatosProveedorRepositorio {
  Future<MisDatos> cargar();

  /// Cambia la empresa de referencia (`PATCH /api/cuenta/mis-datos`);
  /// `null` la borra.
  Future<void> guardarEmpresa(String? empresa);
}
