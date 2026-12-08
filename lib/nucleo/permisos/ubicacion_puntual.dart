import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Lo que devuelve una lectura de la ubicación del dispositivo.
sealed class LecturaUbicacion {
  const LecturaUbicacion();
}

/// La posición del dispositivo. Puede ser aproximada (Android 12+ e iOS 14+
/// dejan conceder solo la ubicación aproximada): igual sirve para centrar
/// el mapa, con menos precisión.
final class UbicacionLeida extends LecturaUbicacion {
  const UbicacionLeida(this.latitud, this.longitud);

  final double latitud;
  final double longitud;
}

/// La ubicación del teléfono (el GPS) está apagada: se activa en los ajustes
/// del sistema.
final class UbicacionServicioApagado extends LecturaUbicacion {
  const UbicacionServicioApagado();
}

/// No se pudo leer a tiempo (sin señal, interior de un edificio).
final class UbicacionSinLectura extends LecturaUbicacion {
  const UbicacionSinLectura();
}

/// Una lectura de la ubicación del dispositivo, solo para centrar el mapa.
/// No se guarda, no se envía al servidor y no se escribe en logs ni
/// analíticas: vive en memoria de la pantalla que la pidió. El permiso se
/// asegura antes (`asegurarPermiso`); esto solo lee.
abstract interface class UbicacionPuntual {
  /// La que usan las pantallas. Las pruebas la reemplazan por una
  /// [UbicacionPuntualFalsa].
  static UbicacionPuntual instancia = const UbicacionPuntualGeolocator();

  Future<LecturaUbicacion> leer();

  /// Abre los ajustes de ubicación del teléfono (en iOS, los de la app).
  Future<void> abrirAjustesDeUbicacion();
}

/// Lectura con `geolocator`. Precisión media: alcanza para centrar el mapa y
/// funciona igual con la ubicación aproximada. Si no llega una lectura nueva
/// en 15 s, usa la última conocida del sistema, si hay.
class UbicacionPuntualGeolocator implements UbicacionPuntual {
  const UbicacionPuntualGeolocator();

  @override
  Future<LecturaUbicacion> leer() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const UbicacionServicioApagado();
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return UbicacionLeida(p.latitude, p.longitude);
    } on LocationServiceDisabledException {
      return const UbicacionServicioApagado();
    } on Object {
      return _ultimaConocida();
    }
  }

  Future<LecturaUbicacion> _ultimaConocida() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (p == null) return const UbicacionSinLectura();
      return UbicacionLeida(p.latitude, p.longitude);
    } on Object {
      return const UbicacionSinLectura();
    }
  }

  @override
  Future<void> abrirAjustesDeUbicacion() async {
    try {
      await Geolocator.openLocationSettings();
    } on Object {
      // Sin canal de plataforma: no hay ajustes que abrir.
    }
  }
}

/// Ubicación en memoria para pruebas: cada [leer] responde [lectura].
@visibleForTesting
class UbicacionPuntualFalsa implements UbicacionPuntual {
  UbicacionPuntualFalsa([this.lectura = const UbicacionSinLectura()]);

  LecturaUbicacion lectura;
  int lecturas = 0;
  int ajustesAbiertos = 0;

  @override
  Future<LecturaUbicacion> leer() async {
    lecturas++;
    return lectura;
  }

  @override
  Future<void> abrirAjustesDeUbicacion() async => ajustesAbiertos++;
}
