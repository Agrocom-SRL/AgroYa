import 'package:flutter/material.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_abrir_en_maps_campo.dart';

/// El nombre de la propiedad como encabezado del detalle de una solicitud.
/// Vive en un solo lugar para las dos apps.
class TituloPropiedadSolicitud extends StatelessWidget {
  const TituloPropiedadSolicitud({
    required this.nombre,
    required this.estilo,
    this.claveTexto,
    super.key,
  });

  final String nombre;
  final TextStyle estilo;
  final Key? claveTexto;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(nombre, key: claveTexto, style: estilo),
  );
}

/// El punto del lote que abre la app de mapas del teléfono, alineado al
/// inicio. Vive en un solo lugar para las dos apps.
class PuntoEnMapsSolicitud extends StatelessWidget {
  const PuntoEnMapsSolicitud({required this.punto, super.key});

  final GeoPunto punto;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: BotonAbrirEnMapsCampo(punto: punto, anchoCompleto: false),
  );
}
