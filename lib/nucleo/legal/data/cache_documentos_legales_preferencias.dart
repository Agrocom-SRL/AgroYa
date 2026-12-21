import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/legal.dart';

/// Guarda en las preferencias del teléfono el último cuerpo leído de cada
/// documento legal, para mostrarlo sin conexión. Son textos públicos: no hay
/// datos de la cuenta.
class CacheDocumentosLegalesPreferencias implements CacheDocumentosLegales {
  CacheDocumentosLegalesPreferencias({Future<SharedPreferences>? preferencias})
    : _preferencias = preferencias;

  final Future<SharedPreferences>? _preferencias;

  static String _llave(String clave) => 'legal.documento.$clave';

  Future<SharedPreferences> get _prefs =>
      _preferencias ?? SharedPreferences.getInstance();

  @override
  Future<Object?> leer(String clave) async {
    final crudo = (await _prefs).getString(_llave(clave));
    if (crudo == null) return null;
    try {
      return jsonDecode(crudo);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> guardar(String clave, Object cuerpo) async {
    await (await _prefs).setString(_llave(clave), jsonEncode(cuerpo));
  }
}
