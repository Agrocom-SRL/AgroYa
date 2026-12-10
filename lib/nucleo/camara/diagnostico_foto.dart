import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;

/// Deja en el log del sistema (logcat / consola de iOS) por qué falló una
/// captura, compresión o envío de foto, para diagnosticar en producción. El
/// proyecto no tiene reportador de errores remoto: este es el único rastro.
///
/// Escribe solo el contexto, el tipo y, si es una [PlatformException], su
/// código: nunca los bytes de la foto, el mensaje del sistema ni datos de la
/// persona (CLAUDE.md, «Selfie y documento de identidad»).
void registrarFalloFoto(String contexto, Object error, [StackTrace? pila]) {
  final codigo = error is PlatformException ? ' codigo=${error.code}' : '';
  // `debugPrint` también escribe en builds de producción.
  debugPrint('[foto] $contexto: ${error.runtimeType}$codigo');
  if (pila != null && kDebugMode) debugPrint(pila.toString());
}
