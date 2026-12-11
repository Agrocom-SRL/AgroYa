import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';

part 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo_google.dart';

/// Un pin de [MapaPuntosCampo]: un lugar con nombre (una propiedad es un
/// punto, no un contorno).
class PuntoMapaCampo {
  const PuntoMapaCampo({
    required this.id,
    required this.punto,
    required this.etiqueta,
  });

  final String id;
  final GeoPunto punto;

  /// Nombre que anuncia el lector de pantalla al llegar al pin.
  final String etiqueta;
}

/// Mapa con un pin por lugar, encuadrado para que se vean todos. Se dibuja
/// sobre Google Maps; sin Google Maps (sin clave, fuera de Android e iOS, en
/// pruebas) muestra la tarjeta «Mapa no disponible». Los pines no se anuncian
/// uno por uno: la lista que acompaña al mapa (la hoja de `MapaConHojaCampo`)
/// dice lo mismo y elige lo mismo.
///
/// Con [alTocar] cada pin es un botón de 48; el [seleccionado] va más grande
/// en el acento y la cámara lo centra cuando cambia. Con [interactivo] en
/// falso el mapa no se mueve (vista previa dentro de una lista). No guarda
/// ninguna posición: pinta lo que recibe.
class MapaPuntosCampo extends StatelessWidget {
  const MapaPuntosCampo({
    required this.puntos,
    required this.etiqueta,
    this.seleccionado,
    this.alTocar,
    this.interactivo = true,
    this.relleno = rellenoPorDefecto,
    super.key,
  });

  final List<PuntoMapaCampo> puntos;

  /// Descripción del mapa para el lector de pantalla.
  final String etiqueta;

  /// Id del punto resaltado.
  final String? seleccionado;
  final ValueChanged<PuntoMapaCampo>? alTocar;
  final bool interactivo;

  /// Margen del encuadre inicial: los pines quedan dentro. Un mapa a sangre
  /// lo agranda arriba para que no queden bajo la barra de estado ni bajo
  /// los controles flotantes.
  final EdgeInsets relleno;

  /// Encuadre de un mapa en un bloque (sin controles encima).
  static const EdgeInsets rellenoPorDefecto = EdgeInsets.fromLTRB(
    36,
    56,
    36,
    28,
  );

  /// Centro del área agrícola de Santa Cruz, para un mapa sin puntos.
  static const GeoPunto centroPorDefecto = GeoPunto(-17.2, -62.65);

  static const double _zoomMaximo = 13;

  @override
  Widget build(BuildContext context) {
    if (!ConfiguracionMapa.usaGoogle()) return const MapaNoDisponibleCampo();
    return Semantics(
      container: true,
      label: etiqueta,
      child: ClipRect(
        child: _MapaPuntosGoogle(
          puntos: puntos,
          seleccionado: seleccionado,
          alTocar: alTocar,
          interactivo: interactivo,
          relleno: relleno,
        ),
      ),
    );
  }
}
