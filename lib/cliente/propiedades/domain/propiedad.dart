import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/paginacion/pagina_de.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';

/// Una propiedad del cliente: el terreno donde pide servicios, marcado con
/// un punto (la entrada del campo), con su nombre y sus hectáreas en [lote], y
/// cómo se llega. El cultivo y los obstáculos son de cada solicitud
/// (ADR 0062).
class Propiedad {
  const Propiedad({required this.lote, this.accesos});

  final Lote lote;
  final String? accesos;

  String get id => lote.id;
  String get nombre => lote.nombre;
  Decimal get hectareas => lote.hectareas;

  /// El punto de la propiedad en el mapa.
  GeoPunto get ubicacion => lote.centro;

  /// La misma propiedad con otras [fotos].
  Propiedad conFotos(List<FotoTerreno> fotos) =>
      Propiedad(lote: lote.conFotos(fotos), accesos: accesos);
}

/// Campos del formulario de una propiedad que el servidor puede rechazar
/// (`422` por campo de `POST /api/terrenos`).
enum CampoPropiedad {
  nombre,
  hectareas,
  accesos,
  departamento,
  provincia,
  municipio,
}

/// El servidor rechazó la propiedad: [porCampo] trae el motivo de cada campo
/// y [mensaje] el general, ambos escritos por el servidor.
class PropiedadRechazada implements Exception {
  const PropiedadRechazada({this.mensaje, this.porCampo = const {}});

  final String? mensaje;
  final Map<CampoPropiedad, String> porCampo;

  @override
  String toString() => 'PropiedadRechazada($mensaje, $porCampo)';
}

/// Las propiedades del cliente. Online-first: se leen y se guardan contra la
/// red, sin copia local.
///
/// Lanzan `SinConexion` sin red, [PropiedadRechazada] si el servidor no
/// acepta los datos y `OperacionRechazada` ante cualquier otro rechazo.
abstract interface class PropiedadesRepositorio {
  /// Una página de las propiedades registradas; [desde] es `null` para la
  /// primera y el `siguiente` de la página anterior después.
  Future<PaginaDe<Propiedad>> propiedades({Object? desde});

  /// Una propiedad por su id, con sus fotos y su ubicación al día.
  Future<Propiedad> propiedad(String id);

  /// Los departamentos y provincias para elegir la ubicación. Sin catálogo
  /// (no cargó, sin red) devuelve [CatalogoUbicaciones.vacio]: el formulario
  /// lo dice y deja reintentar.
  Future<CatalogoUbicaciones> catalogoUbicaciones();

  /// Registra una propiedad nueva y la devuelve con el id del servidor.
  Future<Propiedad> guardar(PropiedadNueva nueva);

  /// Corrige los datos de la propiedad [id] y la devuelve ya actualizada. Las
  /// solicitudes que ya se publicaron conservan sus propias hectáreas.
  Future<Propiedad> actualizar(String id, PropiedadNueva datos);
}
