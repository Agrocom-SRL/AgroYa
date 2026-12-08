import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    show DatosDron, FotoDronLista;

abstract interface class DronesRepositorio {
  /// Los drones del proveedor, con su estado y los ciclos de batería.
  Stream<List<Dron>> observar();

  /// Registra un dron del titular (`POST /api/proveedores/drones`): queda
  /// `pendiente` hasta que un administrador lo aprueba. Lanza
  /// [OperacionRechazada] con `errores` por campo en un `422`.
  Future<Dron> registrar(DatosDron datos);

  /// Corrige un dron `pendiente` o `rechazado` (`PUT .../{id}`).
  Future<Dron> actualizar(String dronId, DatosDron datos);

  /// Devuelve a revisión un dron rechazado (`POST .../{id}/reenviar`).
  Future<void> reenviar(String dronId);

  /// Las fotos del dron con su estado de revisión.
  Future<List<FotoDelDron>> fotos(String dronId);

  /// Sube una foto ya comprimida a menos de 300 KB.
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto);

  /// Borra una foto propia, mientras no esté aprobada.
  Future<void> borrarFoto(String dronId, int fotoId);

  /// Los bytes de una foto (derivado chico), con la sesión de la cuenta.
  Future<Uint8List> descargarFoto(FotoDelDron foto);
}
