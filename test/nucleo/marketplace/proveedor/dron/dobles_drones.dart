// Doble de prueba del repositorio de drones: una lista en memoria que anota
// cada llamada y puede fallar a pedido.

import 'dart:async';
import 'dart:typed_data';

import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/domain/acceso_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/domain/drones_repositorio.dart';
import 'package:decimal/decimal.dart';

Dron dronDePrueba(
  String id, {
  EstadoAprobacion aprobacion = EstadoAprobacion.aprobado,
  String? motivo,
  String marca = 'DJI',
  String modelo = 'Agras T40',
  List<FotoDelDron> fotos = const [],
}) => Dron(
  id: id,
  matricula: 'SERIE-$id',
  modelo: '$marca $modelo',
  marca: marca,
  nombreModelo: modelo,
  anio: 2024,
  anchoPasadaM: Decimal.parse('11'),
  capacidadLitros: Decimal.parse('40'),
  estado: EstadoDron.disponible,
  propiedad: PropiedadDron.tercero,
  ciclosBateria: 100,
  cicloMaximoBateria: 400,
  aprobacion: aprobacion,
  motivoEstado: motivo,
  fotos: fotos,
);

class DronesFalso implements DronesRepositorio {
  DronesFalso([List<Dron> drones = const []]) : drones = [...drones];

  final List<Dron> drones;
  final llamadas = <String>[];
  final fotosPorDron = <String, List<FotoDelDron>>{};
  DatosDron? ultimosDatos;

  /// Si está, la próxima operación lo lanza (y se limpia).
  Object? falla;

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
  Future<List<FotoDelDron>> fotos(String dronId) async =>
      List.of(fotosPorDron[dronId] ?? const []);

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    llamadas.add('subir:$dronId:${foto.tipo.codigo}');
    _fallarSiToca();
    return FotoDelDron(
      id: _siguiente++,
      tipo: foto.tipo.codigo,
      estado: EstadoFotoDron.enRevision,
    );
  }

  @override
  Future<void> borrarFoto(String dronId, int fotoId) async {
    llamadas.add('borrar:$dronId:$fotoId');
    _fallarSiToca();
  }

  @override
  Future<Uint8List> descargarFoto(FotoDelDron foto) async => Uint8List(0);
}
