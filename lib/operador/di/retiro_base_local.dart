import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clave de la marca que indica que el archivo viejo ya se borró.
const claveBaseLocalRetirada = 'base_local_retirada';

/// Sufijos de los archivos que dejaba la base local SQLite (`agroya`).
const _sufijos = ['.sqlite', '.sqlite-wal', '.sqlite-shm', '.sqlite-journal'];

/// Borra, una sola vez, la base SQLite que versiones anteriores dejaron en el
/// teléfono. Ya no se usa ni guardaba datos útiles (ADR 0030 y 0033).
///
/// No toca la sesión (almacenamiento seguro) ni las demás preferencias. Un
/// fallo no impide abrir la app: se reintenta en el próximo arranque.
Future<void> retirarBaseLocalVieja({
  Future<Directory> Function()? carpeta,
  Future<SharedPreferences>? preferencias,
}) async {
  try {
    final prefs = await (preferencias ?? SharedPreferences.getInstance());
    if (prefs.getBool(claveBaseLocalRetirada) ?? false) return;
    final dir = await (carpeta ?? getApplicationDocumentsDirectory)();
    for (final sufijo in _sufijos) {
      final archivo = File('${dir.path}/agroya$sufijo');
      if (archivo.existsSync()) await archivo.delete();
    }
    await prefs.setBool(claveBaseLocalRetirada, true);
  } on Object {
    // Se reintenta en el próximo arranque.
  }
}
