import '../../marketplace/dominio/dominio.dart';
import '../domain/servicio_ubicacion.dart';

/// Ubicación ficticia para el modo demo y las pruebas.
class ServicioUbicacionDemo implements ServicioUbicacion {
  ServicioUbicacionDemo({this.permiso = PermisoUbicacion.denegado});

  PermisoUbicacion permiso;

  @override
  Future<PermisoUbicacion> estado() async => permiso;

  @override
  Future<PermisoUbicacion> pedir() async =>
      permiso = PermisoUbicacion.concedido;

  @override
  Future<GeoPunto?> actual() async => permiso == PermisoUbicacion.concedido
      ? const GeoPunto(-17.5341, -63.1968)
      : null;
}
