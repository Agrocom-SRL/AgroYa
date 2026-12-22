import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';

export 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';

part 'mapa_lote_google.dart';

/// Mapa con el marcador de una o más propiedades: un pin en el punto que
/// puso el cliente, nunca el contorno del lote. Se dibuja sobre Google Maps
/// ([_MapaLoteGoogle]); sin Google Maps (sin clave, fuera de Android e iOS,
/// bajo `flutter test`) muestra la tarjeta [MapaNoDisponibleCampo].
class MapaLote extends StatelessWidget {
  const MapaLote({
    required this.lotes,
    this.seleccionado,
    this.interactivo = true,
    super.key,
  });

  final List<Lote> lotes;

  /// Propiedad elegida: su pin va en el rojo de ubicación
  /// (`paleta.pinUbicacion`) y más grande; el resto, en ámbar. Sin elegida,
  /// todos los pines van en `pinUbicacion`.
  final Lote? seleccionado;
  final bool interactivo;

  @override
  Widget build(BuildContext context) {
    if (!ConfiguracionMapa.usaGoogle()) return const MapaNoDisponibleCampo();
    final l10n = AppLocalizations.of(context);
    final etiqueta = seleccionado != null
        ? l10n.uiMapaDelLote(seleccionado!.nombre, seleccionado!.ubicacion)
        : l10n.uiMapaLotes;
    return Semantics(
      label: etiqueta,
      child: ClipRect(
        child: _MapaLoteGoogle(
          lotes: lotes,
          seleccionado: seleccionado,
          interactivo: interactivo,
        ),
      ),
    );
  }
}
