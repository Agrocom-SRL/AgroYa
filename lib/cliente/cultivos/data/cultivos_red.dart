import 'package:uuid/uuid.dart';

import '../../../nucleo/api/api_client.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../propiedades/domain/propiedad.dart';
import '../../red/cliente_http.dart';
import '../../red/mapeo_solicitud.dart';
import '../domain/cultivos_repositorio.dart';

/// Cultivos contra la API: lee las propiedades de `GET /api/terrenos`, las
/// sugerencias de `GET /api/catalogos/cultivos` (`{cultivos: [{id, nombre}]}`)
/// y cambia el cultivo con `PUT /api/terrenos/{id}` (`cultivo`, máximo 80, o
/// `null` para quitarlo). El `PUT` lleva el resto de los datos de la propiedad
/// tal como están, así no se pierde nada.
class CultivosRed implements CultivosRepositorio {
  CultivosRed(this._api, this._http, this._propiedades, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final ApiClient _api;
  final ClienteHttp _http;
  final PropiedadesRepositorio _propiedades;
  final Uuid _uuid;

  @override
  Future<List<Propiedad>> propiedades() async {
    final todas = <Propiedad>[];
    Object? desde;
    do {
      final pagina = await _propiedades.propiedades(desde: desde);
      todas.addAll(pagina.items);
      desde = pagina.siguiente;
    } while (desde != null);
    return todas;
  }

  @override
  Future<List<String>> sugerencias() async {
    try {
      final r = await _http.obtener('/api/catalogos/cultivos');
      final lista = r['cultivos'];
      if (lista is! List) return const [];
      final vistos = <String>{};
      return [
        for (final c in lista)
          if (c is Map && c['nombre'] is String)
            if (cultivoLimpio(c['nombre'] as String) case final n?)
              if (vistos.add(n.toLowerCase())) n,
      ];
    } on FallaMarketplace {
      // Sin catálogo (404) o sin respuesta: solo texto libre.
      return const [];
    }
  }

  @override
  Future<Propiedad> asignar(Propiedad propiedad, String? cultivo) async {
    final nuevo = cultivoLimpio(cultivo);
    final cuerpo = MapeoSolicitud.terrenoNuevo(
      uuidCliente: _uuid.v4(),
      lote: propiedad.lote,
      limpieza: propiedad.terreno,
      distanciaKm: propiedad.distanciaKm,
      accesos: propiedad.accesos,
    )..['cultivo'] = nuevo;
    final r = await ClienteHttp.proteger(
      () async =>
          (await _api.put('/api/terrenos/${propiedad.id}', data: cuerpo)).data,
    );
    final terreno = r is Map ? r['terreno'] : null;
    final guardado = terreno is Map && terreno['cultivo'] is String
        ? cultivoLimpio(terreno['cultivo'] as String)
        : nuevo;
    return propiedad.conCultivo(guardado);
  }
}
