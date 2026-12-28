import 'dart:typed_data';

import '../../marketplace/dominio/falla.dart';
import '../domain/trabajo.dart';
import '../domain/avances.dart';

/// Las fotos del avance del modo demo (ADR 0010) y de las pruebas: en memoria
/// y con las reglas del servidor.
class AvancesDemo implements AvancesRepositorio {
  AvancesDemo({
    this.parte = ParteTrabajo.cliente,
    this.maximo = 20,
    List<Avance> fotos = const [],
    this.enMarcha,
  }) : _iniciales = fotos;

  /// Con dos fotos de ejemplo en cada trabajo.
  AvancesDemo.conFotos({
    ParteTrabajo parte = ParteTrabajo.cliente,
    Future<bool> Function(int solicitudId)? enMarcha,
  }) : this(
         parte: parte,
         enMarcha: enMarcha,
         fotos: [
           Avance(
             id: 2,
             url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
             comentario: 'Terminamos el lote norte.',
             creadoEn: DateTime(2026, 11, 23, 8, 40),
             puedeQuitar: true,
           ),
           Avance(
             id: 1,
             url: 'assets/imagenes/fondo_equipo_dron.jpg',
             creadoEn: DateTime(2026, 11, 23, 7, 5),
             puedeQuitar: true,
           ),
         ],
       );

  final ParteTrabajo parte;
  final int maximo;

  /// Si el trabajo sigue en curso; sin él, siempre.
  final Future<bool> Function(int solicitudId)? enMarcha;
  final List<Avance> _iniciales;
  final _porTrabajo = <int, List<Avance>>{};
  final _porUuid = <String, Avance>{};
  var _siguienteId = 100;

  /// Lanza esto en la siguiente llamada (y la consume).
  Object? falla;

  /// Las fotos subidas, por `uuid`, para las pruebas.
  Iterable<String> get subidas => _porUuid.keys;

  List<Avance> _de(int id) =>
      _porTrabajo.putIfAbsent(id, () => [..._iniciales]);

  void _fallar() {
    final f = falla;
    if (f == null) return;
    falla = null;
    throw f;
  }

  Future<bool> _abierto(int id) async =>
      parte == ParteTrabajo.proveedor && (await enMarcha?.call(id) ?? true);

  Future<void> _exigirAbierto(int id) async {
    if (await _abierto(id)) return;
    throw const OperacionRechazada(
      'Solo puedes subir o quitar fotos del avance mientras el trabajo está '
      'en curso.',
      codigo: 409,
      motivo: 'estado_no_permite_avances',
    );
  }

  @override
  Future<AvancesDelTrabajo> listar(int solicitudId) async {
    _fallar();
    final abierto = await _abierto(solicitudId);
    final fotos = _de(solicitudId);
    return AvancesDelTrabajo(
      fotos: [
        for (final f in fotos)
          Avance(
            id: f.id,
            url: f.url,
            urlMiniatura: f.urlMiniatura,
            comentario: f.comentario,
            creadoEn: f.creadoEn,
            puedeQuitar: f.puedeQuitar && abierto,
          ),
      ],
      puedeSubir: abierto && fotos.length < maximo,
      maximo: maximo,
    );
  }

  @override
  Future<Avance> subir(
    int solicitudId, {
    required String uuid,
    required Uint8List bytes,
    String? comentario,
    void Function(double avance)? alAvanzar,
  }) async {
    _fallar();
    await _exigirAbierto(solicitudId);
    final existente = _porUuid[uuid];
    if (existente != null) return existente;
    final texto = comentario?.trim() ?? '';
    final nueva = Avance(
      id: _siguienteId++,
      url: 'assets/imagenes/fondo_dron_agras_t50.jpg',
      comentario: texto.isEmpty ? null : texto,
      creadoEn: DateTime.now(),
      puedeQuitar: true,
    );
    _de(solicitudId).insert(0, nueva);
    return _porUuid[uuid] = nueva;
  }

  @override
  Future<void> quitar(int solicitudId, int avanceId) async {
    _fallar();
    await _exigirAbierto(solicitudId);
    _de(solicitudId).removeWhere((f) => f.id == avanceId);
  }
}
