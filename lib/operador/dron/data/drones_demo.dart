import 'dart:async';
import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    show DatosDron, FotoDronLista;
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Los drones de la demo, en memoria: el alta, la corrección, el reenvío y
/// las fotos funcionan como contra la API, sin red. La aprobación no la
/// decide la demo: un dron nuevo queda «En revisión».
class DronesDemo implements DronesRepositorio {
  DronesDemo(AlmacenDemoProveedor almacen)
    : _drones = [...almacen.operador.drones];

  final List<Dron> _drones;
  final _fotos = <String, List<FotoDelDron>>{};
  final _cambios = StreamController<List<Dron>>.broadcast();
  var _siguiente = 100;

  @override
  Stream<List<Dron>> observar() async* {
    yield _vista();
    yield* _cambios.stream;
  }

  List<Dron> _vista() => [
    for (final d in _drones)
      d.copiarCon(fotos: List.of(_fotos[d.id] ?? d.fotos)),
  ];

  void _publicar() => _cambios.add(_vista());

  Dron _armar(String id, DatosDron d, EstadoAprobacion aprobacion) => Dron(
    id: id,
    matricula: d.numeroSerie.trim(),
    modelo: '${d.marca.trim()} ${d.modelo.trim()}',
    marca: d.marca.trim(),
    nombreModelo: d.modelo.trim(),
    anio: d.anio,
    anchoPasadaM: d.anchoPasadaM,
    capacidadLitros: d.capacidadTanqueL,
    estado: EstadoDron.disponible,
    propiedad: PropiedadDron.tercero,
    ciclosBateria: 0,
    cicloMaximoBateria: 1000,
    aprobacion: aprobacion,
  );

  @override
  Future<Dron> registrar(DatosDron datos) async {
    final id = 'dron-${_siguiente++}';
    final dron = _armar(id, datos, EstadoAprobacion.pendiente);
    _drones.add(dron);
    _publicar();
    return dron;
  }

  @override
  Future<Dron> actualizar(String dronId, DatosDron datos) async {
    final i = _drones.indexWhere((d) => d.id == dronId);
    if (i < 0) throw const OperacionRechazada('No encontramos ese dron.');
    final nuevo = _armar(dronId, datos, _drones[i].aprobacion);
    _drones[i] = nuevo;
    _publicar();
    return nuevo;
  }

  @override
  Future<void> reenviar(String dronId) async {
    final i = _drones.indexWhere((d) => d.id == dronId);
    if (i < 0) return;
    _drones[i] = _drones[i].copiarCon(
      aprobacion: EstadoAprobacion.pendiente,
      motivoEstado: () => null,
    );
    _publicar();
  }

  @override
  Future<List<FotoDelDron>> fotos(String dronId) async =>
      List.of(_fotos[dronId] ?? const []);

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    final nueva = FotoDelDron(
      id: _siguiente++,
      tipo: foto.tipo.codigo,
      estado: EstadoFotoDron.enRevision,
    );
    (_fotos[dronId] ??= []).add(nueva);
    return nueva;
  }

  @override
  Future<void> borrarFoto(String dronId, int fotoId) async {
    _fotos[dronId]?.removeWhere((f) => f.id == fotoId);
  }

  @override
  Future<Uint8List> descargarFoto(FotoDelDron foto) async => Uint8List(0);
}
