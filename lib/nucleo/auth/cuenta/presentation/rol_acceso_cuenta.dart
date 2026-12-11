import '../../../ui/componentes/encabezado_de_marca.dart';
import '../domain/cuenta_seguridad.dart';

/// El rol de marca de cada app para la página de acceso: «Cliente» u
/// «Operador». Lo comparten el ingreso, el registro y la recuperación.
extension RolAccesoCuenta on AppCuenta {
  RolApp get rol => switch (this) {
    AppCuenta.cliente => RolApp.cliente,
    AppCuenta.proveedor => RolApp.operador,
  };
}
