import 'package:flutter/painting.dart';

import '../../../ui/imagenes_campo.dart';
import '../domain/cuenta_seguridad.dart';

/// La foto de fondo de las pantallas de acceso de cada app: el productor en su
/// cultivo para el cliente y el dron fumigando para el proveedor. La
/// comparten el ingreso, el registro y la recuperación de acceso.
extension ImagenAccesoCuenta on AppCuenta {
  String get imagenAcceso => switch (this) {
    AppCuenta.cliente => ImagenesCampo.perfilCliente,
    AppCuenta.proveedor => ImagenesCampo.portadaOperador,
  };

  /// Qué parte de la foto queda a la vista en la franja de arriba.
  Alignment get alineacionImagenAcceso => switch (this) {
    AppCuenta.cliente => const Alignment(-0.5, 0),
    AppCuenta.proveedor => const Alignment(0, -0.2),
  };
}
