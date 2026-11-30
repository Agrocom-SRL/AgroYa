import 'dart:convert';

import 'package:flutter/services.dart';

import '../../marketplace/dominio/geo.dart';
import '../domain/buscador_lugares.dart';
import '../domain/lugar.dart';

/// [BuscadorLugares] sobre el índice empaquetado en
/// `assets/datos/lugares_bolivia.json` (provincias, municipios y localidades
/// pobladas de Bolivia, de GeoNames, CC BY 4.0; ver `assets/datos/FUENTES.md`).
///
/// Lee el archivo una sola vez, la primera vez que se busca, y lo deja en
/// memoria. Sin red: no consulta geocodificadores de terceros.
class BuscadorLugaresAsset implements BuscadorLugares {
  BuscadorLugaresAsset({AssetBundle? bundle, this.ruta = rutaPorDefecto})
    : _bundle = bundle;

  final AssetBundle? _bundle;
  final String ruta;

  static const String rutaPorDefecto = 'assets/datos/lugares_bolivia.json';

  /// Instancia de la app: el índice se lee una vez y lo comparten todos los
  /// buscadores.
  static final BuscadorLugaresAsset compartido = BuscadorLugaresAsset();

  Future<IndiceLugares>? _indice;

  /// El índice, leído y armado la primera vez.
  Future<IndiceLugares> indice() =>
      _indice ??= _cargar().catchError((Object e) {
        // Si falla la lectura, el próximo intento vuelve a leer.
        _indice = null;
        throw e;
      });

  Future<IndiceLugares> _cargar() async {
    // `load` y no `loadString`: este pasa a otro isolate los archivos de más
    // de 50 KB, y el índice se decodifica igual de rápido aquí.
    final datos = await (_bundle ?? rootBundle).load(ruta);
    final texto = utf8.decode(
      datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
    );
    return IndiceLugares(leerLugares(texto));
  }

  @override
  Future<List<Lugar>> buscar(
    String texto, {
    int limite = IndiceLugares.limite,
  }) async => (await indice()).buscar(texto, limite: limite);

  /// Lee el JSON compacto del índice: `departamentos` (nombres),
  /// `provincias` (`[nombre, departamento]`) y `lugares` (`[nombre, tipo
  /// (0 provincia, 1 municipio, 2 localidad), latitud, longitud, provincia
  /// o -1, departamento, población]`).
  static List<Lugar> leerLugares(String json) {
    final raiz = jsonDecode(json) as Map<String, dynamic>;
    final departamentos = [
      for (final d in raiz['departamentos'] as List) d as String,
    ];
    final provincias = [
      for (final p in raiz['provincias'] as List) (p as List).first as String,
    ];
    const tipos = [
      TipoLugar.provincia,
      TipoLugar.municipio,
      TipoLugar.localidad,
    ];
    return [
      for (final l in raiz['lugares'] as List)
        if (l case [
          final String nombre,
          final int tipo,
          final num latitud,
          final num longitud,
          final int provincia,
          final int departamento,
          final int poblacion,
        ])
          Lugar(
            nombre: nombre,
            tipo: tipos[tipo],
            punto: GeoPunto(latitud.toDouble(), longitud.toDouble()),
            provincia: provincia < 0 ? null : provincias[provincia],
            departamento: departamentos[departamento],
            poblacion: poblacion,
          ),
    ];
  }
}
