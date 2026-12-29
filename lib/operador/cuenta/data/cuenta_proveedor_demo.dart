import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// En memoria (modo demo y pruebas). Por defecto: aprobado y disponible.
class CuentaProveedorDemo implements CuentaProveedorRepositorio {
  CuentaProveedorDemo({
    EstadoCuentaProveedor? estado,
    this.conEncargado = false,
  }) : _estado =
           estado ??
           const EstadoCuentaProveedor(
             proveedorId: 1,
             aprobacion: EstadoAprobacion.aprobado,
             documentosFaltantes: [],
             aptoParaOfertas: true,
             disponibilidad: EstadoDisponibilidad(
               valor: Disponibilidad.disponible,
             ),
             disponibilidadProveedor: EstadoDisponibilidad(
               valor: Disponibilidad.disponible,
             ),
           );

  EstadoCuentaProveedor _estado;

  /// Operador vinculado a un proveedor; por defecto, el titular.
  final bool conEncargado;

  @override
  Future<bool> tieneEncargado() async => conEncargado;

  @override
  Future<EstadoCuentaProveedor> estado() async => _estado;

  @override
  Future<void> reenviarARevision() async {
    _estado = EstadoCuentaProveedor(
      proveedorId: _estado.proveedorId,
      aprobacion: EstadoAprobacion.pendiente,
      documentosFaltantes: _estado.documentosFaltantes,
      aptoParaOfertas: false,
      disponibilidad: _estado.disponibilidad,
      disponibilidadProveedor: _estado.disponibilidadProveedor,
    );
  }

  @override
  Future<EstadoDisponibilidad> cambiarDisponibilidad(
    Disponibilidad valor,
  ) async {
    final nueva = EstadoDisponibilidad(
      valor: valor,
      cambiadaEn: DateTime(2026, 11, 27, 9),
      cambiadaPorPropia: true,
    );
    _estado = EstadoCuentaProveedor(
      proveedorId: _estado.proveedorId,
      aprobacion: _estado.aprobacion,
      motivo: _estado.motivo,
      documentosFaltantes: _estado.documentosFaltantes,
      aptoParaOfertas: _estado.aptoParaOfertas,
      disponibilidad: nueva,
      // El titular es su propio proveedor: el servidor manda el mismo
      // registro en los dos campos.
      disponibilidadProveedor: conEncargado
          ? _estado.disponibilidadProveedor
          : nueva,
    );
    return nueva;
  }
}
