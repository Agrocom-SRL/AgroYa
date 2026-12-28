// Doble de prueba del repositorio de drones: una lista en memoria que anota
// cada llamada y puede fallar a pedido.

import 'dart:async';
import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:decimal/decimal.dart';

Dron dronDePrueba(
  String id, {
  EstadoAprobacion aprobacion = EstadoAprobacion.aprobado,
  String? motivo,
  String marca = 'DJI',
  String modelo = 'Agras T40',
  List<FotoDelDron> fotos = const [],
  bool fotosLeidas = true,
  bool principal = false,
}) => Dron(
  id: id,
  modelo: '$marca $modelo',
  marca: marca,
  nombreModelo: modelo,
  capacidadLitros: Decimal.parse('40'),
  estado: EstadoDron.disponible,
  propiedad: PropiedadDron.tercero,
  ciclosBateria: 100,
  cicloMaximoBateria: 400,
  aprobacion: aprobacion,
  motivoEstado: motivo,
  fotos: fotos,
  fotosLeidas: fotosLeidas,
  principal: principal,
);

class DronesFalso implements DronesRepositorio {
  DronesFalso([List<Dron> drones = const []]) : drones = [...drones];

  final List<Dron> drones;
  final llamadas = <String>[];
  final fotosPorDron = <String, List<FotoDelDron>>{};
  DatosDron? ultimosDatos;

  /// Si está, la próxima operación lo lanza (y se limpia).
  Object? falla;

  /// Si está, leer las fotos lo lanza siempre.
  Object? fallaFotos;

  /// Con `true`, la lectura de la lista falla.
  bool fallaLectura = false;

  var _siguiente = 50;

  void _fallarSiToca() {
    final f = falla;
    if (f != null) {
      falla = null;
      throw f;
    }
  }

  @override
  Stream<List<Dron>> observar() {
    if (fallaLectura) return Stream.error(StateError('sin red'));
    return Stream.value(List.of(drones));
  }

  @override
  Future<Dron> registrar(DatosDron datos) async {
    llamadas.add('registrar');
    _fallarSiToca();
    ultimosDatos = datos;
    final d = dronDePrueba(
      'n${_siguiente++}',
      aprobacion: EstadoAprobacion.pendiente,
      marca: datos.marca,
      modelo: datos.modelo,
    );
    drones.add(d);
    return d;
  }

  @override
  Future<Dron> actualizar(String dronId, DatosDron datos) async {
    llamadas.add('actualizar:$dronId');
    _fallarSiToca();
    ultimosDatos = datos;
    return drones.firstWhere((d) => d.id == dronId);
  }

  @override
  Future<void> reenviar(String dronId) async {
    llamadas.add('reenviar:$dronId');
    _fallarSiToca();
  }

  @override
  Future<Dron> elegirPrincipal(String dronId) async {
    llamadas.add('principal:$dronId');
    _fallarSiToca();
    for (var i = 0; i < drones.length; i++) {
      drones[i] = drones[i].copiarCon(principal: drones[i].id == dronId);
    }
    return drones.firstWhere((d) => d.id == dronId);
  }

  @override
  Future<List<FotoDelDron>> fotos(String dronId) async {
    final f = fallaFotos;
    if (f != null) throw f;
    return List.of(fotosPorDron[dronId] ?? const []);
  }

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    llamadas.add('subir:$dronId');
    _fallarSiToca();
    final nueva = FotoDelDron(
      id: _siguiente++,
      estado: EstadoFotoDron.enRevision,
      urlMiniatura: '/miniatura',
    );
    fotosPorDron[dronId] = [...?fotosPorDron[dronId], nueva];
    return nueva;
  }

  @override
  Future<void> borrarFoto(String dronId, int fotoId) async {
    llamadas.add('borrar:$dronId:$fotoId');
    _fallarSiToca();
    fotosPorDron[dronId] = [
      for (final f in fotosPorDron[dronId] ?? const <FotoDelDron>[])
        if (f.id != fotoId) f,
    ];
  }

  @override
  Future<Uint8List> descargarFoto(FotoDelDron foto) async => Uint8List(0);
}
