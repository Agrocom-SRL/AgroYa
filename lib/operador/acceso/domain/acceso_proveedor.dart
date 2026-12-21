import 'dart:typed_data';

import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Quién está dentro: lo mínimo para saludar y saber con qué rol opera.
class SesionProveedor implements SesionDeAcceso {
  const SesionProveedor({
    required this.nombre,
    required this.usuario,
    required this.rol,
    this.enEliminacion = false,
  });

  @override
  final String nombre;
  @override
  final String usuario;

  /// `operador` o `proveedor`.
  final String rol;

  @override
  final bool enEliminacion;

  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;

  @override
  bool operator ==(Object other) =>
      other is SesionProveedor &&
      other.nombre == nombre &&
      other.usuario == usuario &&
      other.rol == rol &&
      other.enEliminacion == enEliminacion;

  @override
  int get hashCode => Object.hash(nombre, usuario, rol, enEliminacion);
}

/// Registro del proveedor completado: su sesión y el `siguiente_paso` del
/// servidor (`null` si esta versión no lo conoce).
typedef RegistroProveedorResultado =
    RegistroConCelularResultado<SesionProveedor, SiguientePasoProveedor?>;

/// Datos del dron del alta o de «Agregar dron»: marca, modelo y capacidad del
/// tanque (decimal exacto, ADR 0002). Sin número de serie, año ni ancho de
/// pasada (ADR 0054).
class DatosDron {
  const DatosDron({
    required this.marca,
    required this.modelo,
    required this.capacidadTanqueL,
  });

  final String marca;
  final String modelo;
  final Decimal capacidadTanqueL;
}

/// Una foto del dron ya comprimida a menos de 300 KB. Las fotos son libres:
/// sin tipo ni etiqueta (ADR 0054).
class FotoDronLista {
  const FotoDronLista(this.bytes);

  final Uint8List bytes;
}

/// Acceso del operador: el repositorio común de las dos apps (ADR 0060,
/// fase 1b) con la sesión del proveedor y el `siguiente_paso` del registro.
/// Las pantallas del operador solo conocen este alias.
typedef AccesoOperador =
    AccesoRepositorio<SesionProveedor, SiguientePasoProveedor?>;

/// Alta de drones y de sus fotos para el proveedor de la sesión.
abstract interface class RegistroDronesRepositorio {
  /// Devuelve el id del dron creado.
  Future<int> registrarDron(DatosDron datos);

  Future<void> subirFoto(int dronId, FotoDronLista foto);
}
