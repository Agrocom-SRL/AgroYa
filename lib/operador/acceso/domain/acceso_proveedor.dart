import 'dart:typed_data';

import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Quién está dentro: lo mínimo para saludar y saber con qué rol opera.
class SesionProveedor {
  const SesionProveedor({
    required this.nombre,
    required this.usuario,
    required this.rol,
    this.enEliminacion = false,
  });

  final String nombre;
  final String usuario;

  /// `operador` o `proveedor`.
  final String rol;

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión es
  /// restringida (solo ve el estado, conserva la cuenta o cierra sesión).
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

/// Acceso del operador contra la API: entrada y alta con el celular
/// verificado por código, y cierre. Requiere red (ADR 0016).
abstract interface class AccesoProveedorRepositorio {
  /// La sesión guardada en el dispositivo, o `null`.
  Future<SesionProveedor?> sesionActual();

  /// Crea la cuenta con el celular ya verificado (sin usuario ni contraseña)
  /// y deja la sesión iniciada. Lanza una [RegistroConCelularFalla].
  Future<RegistroProveedorResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  );

  /// Entra a la cuenta existente del celular ya verificado, sin usuario ni
  /// contraseña (ADR 0045, etapa 2). No lanza: devuelve la sesión abierta,
  /// [EntradaConCelularSinCuenta] (seguir al registro con el mismo [token])
  /// o [EntradaConCelularFallida] con su motivo.
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  );

  /// Revoca el dispositivo, borra el token y descarta lo que el próximo
  /// usuario no debe ver (lo pendiente de subir se conserva).
  Future<void> cerrarSesion();
}

/// Alta de drones y de sus fotos para el proveedor de la sesión.
abstract interface class RegistroDronesRepositorio {
  /// Devuelve el id del dron creado.
  Future<int> registrarDron(DatosDron datos);

  Future<void> subirFoto(int dronId, FotoDronLista foto);
}
