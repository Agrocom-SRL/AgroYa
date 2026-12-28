import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    show DatosDron, FotoDronLista;
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Vida útil de batería con la que se dibuja el desgaste mientras el
/// contrato no la informe por dron.
const cicloMaximoBateriaPorDefecto = 1000;

/// Los drones del proveedor contra la API (`/api/proveedores/drones` y
/// `/{id}/fotos`). Una cuenta sin proveedor recibe `403`: se muestra la lista
/// vacía, no un error.
class DronesRed implements DronesRepositorio {
  DronesRed(this._http);

  final MarketplaceHttp _http;

  @override
  Stream<List<Dron>> observar() => Stream.fromFuture(leer());

  Future<List<Dron>> leer() async {
    final Map<String, dynamic> cuerpo;
    try {
      cuerpo = await _http.obtener('/api/proveedores/drones');
    } on OperacionRechazada catch (e) {
      if (e.codigo == 403 || e.codigo == 404) return const [];
      rethrow;
    }
    final drones = <Dron>[];
    for (final d in (cuerpo['data'] as List? ?? const [])) {
      final j = Map<String, dynamic>.from(d as Map);
      List<FotoDelDron>? fotos;
      try {
        fotos = await this.fotos('${j['id']}');
      } on OperacionRechazada {
        // Solo el titular las lee: sin ellas igual se muestra el dron.
      }
      drones.add(_aDominio(j, fotos));
    }
    return drones;
  }

  @override
  Future<Dron> registrar(DatosDron datos) async {
    final cuerpo = await _http.enviar(
      '/api/proveedores/drones',
      datos: _json(datos),
    );
    return _aDominio(
      Map<String, dynamic>.from(cuerpo['dron'] as Map),
      const [],
    );
  }

  @override
  Future<Dron> actualizar(String dronId, DatosDron datos) async {
    final cuerpo = await _http.guardar(
      '/api/proveedores/drones/$dronId',
      datos: _json(datos),
    );
    return _aDominio(
      Map<String, dynamic>.from(cuerpo['dron'] as Map),
      const [],
    );
  }

  @override
  Future<void> reenviar(String dronId) async {
    await _http.enviar('/api/proveedores/drones/$dronId/reenviar');
  }

  @override
  Future<Dron> elegirPrincipal(String dronId) async {
    final cuerpo = await _http.guardar(
      '/api/proveedores/drones/$dronId/principal',
    );
    return _aDominio(Map<String, dynamic>.from(cuerpo['dron'] as Map), null);
  }

  @override
  Future<List<FotoDelDron>> fotos(String dronId) async {
    final f = await _http.obtener('/api/proveedores/drones/$dronId/fotos');
    return [
      for (final x in (f['fotos'] as List? ?? const []))
        _foto(Map<String, dynamic>.from(x as Map)),
    ];
  }

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    final cuerpo = await _http.subir(
      '/api/proveedores/drones/$dronId/fotos',
      campos: const {},
      campoArchivo: 'archivo',
      bytes: foto.bytes,
      nombreArchivo: 'foto.jpg',
    );
    return _foto(Map<String, dynamic>.from(cuerpo['foto'] as Map));
  }

  @override
  Future<void> borrarFoto(String dronId, int fotoId) =>
      _http.borrar('/api/proveedores/drones/$dronId/fotos/$fotoId');

  @override
  Future<Uint8List> descargarFoto(FotoDelDron foto) async {
    final ruta = foto.urlMiniatura ?? '/api/drones/fotos/${foto.id}/archivo';
    return Uint8List.fromList(await _http.descargar(ruta));
  }

  static Map<String, Object?> _json(DatosDron d) => {
    'marca': d.marca.trim(),
    'modelo': d.modelo.trim(),
    'capacidad_tanque_l': d.capacidadTanqueL.toString(),
  };

  static FotoDelDron _foto(Map<String, dynamic> x) => FotoDelDron(
    id: x['id'] as int,
    estado: switch (x['estado']) {
      'aprobada' => EstadoFotoDron.aprobada,
      'rechazada' => EstadoFotoDron.rechazada,
      _ => EstadoFotoDron.enRevision,
    },
    motivo: x['motivo'] as String?,
    urlMiniatura: (x['url_miniatura'] ?? x['url']) as String?,
    urlMedia: (x['url_media'] ?? x['url']) as String?,
  );

  static Dron _aDominio(Map<String, dynamic> j, List<FotoDelDron>? fotos) {
    return Dron(
      id: '${j['id']}',
      modelo: '${j['marca']} ${j['modelo']}',
      marca: '${j['marca']}',
      nombreModelo: '${j['modelo']}',
      motivoEstado: j['motivo_estado'] as String?,
      // Un servidor anterior no lo manda: ninguno es el principal.
      principal: j['principal'] == true,
      capacidadLitros: MapeoNegociacion.decimal(j['capacidad_tanque_l']),
      estado: EstadoDron.disponible,
      propiedad: j['origen'] == 'externo'
          ? PropiedadDron.tercero
          : PropiedadDron.agrocom,
      ciclosBateria: (j['ciclos_bateria'] as num?)?.toInt() ?? 0,
      cicloMaximoBateria: cicloMaximoBateriaPorDefecto,
      aprobacion: switch (j['estado']) {
        'aprobado' => EstadoAprobacion.aprobado,
        'suspendido' || 'baja' => EstadoAprobacion.suspendido,
        'rechazado' => EstadoAprobacion.rechazado,
        _ => EstadoAprobacion.pendiente,
      },
      fotos: fotos ?? const [],
      fotosLeidas: fotos != null,
    );
  }
}
