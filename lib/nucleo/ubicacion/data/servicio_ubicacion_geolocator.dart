import 'package:geolocator/geolocator.dart';

import '../../marketplace/dominio/dominio.dart';
import '../domain/servicio_ubicacion.dart';

/// Ubicación del dispositivo con `geolocator`. Solo se consulta cuando la
/// pantalla la necesita: no hay seguimiento en segundo plano ni permiso
/// permanente.
class ServicioUbicacionGeolocator implements ServicioUbicacion {
  PermisoUbicacion _traducir(LocationPermission p, bool servicio) {
    if (!servicio) return PermisoUbicacion.servicioApagado;
    return switch (p) {
      LocationPermission.always ||
      LocationPermission.whileInUse => PermisoUbicacion.concedido,
      LocationPermission.deniedForever => PermisoUbicacion.denegadoParaSiempre,
      _ => PermisoUbicacion.denegado,
    };
  }

  @override
  Future<PermisoUbicacion> estado() async => _traducir(
    await Geolocator.checkPermission(),
    await Geolocator.isLocationServiceEnabled(),
  );

  @override
  Future<PermisoUbicacion> pedir() async => _traducir(
    await Geolocator.requestPermission(),
    await Geolocator.isLocationServiceEnabled(),
  );

  @override
  Future<GeoPunto?> actual() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return GeoPunto(p.latitude, p.longitude);
    } on Object {
      return null;
    }
  }
}
