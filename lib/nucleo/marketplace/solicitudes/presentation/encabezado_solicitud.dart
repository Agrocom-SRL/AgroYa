import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_abrir_en_maps_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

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
/// inicio. Con [alMensajes] (ya hay con quién conversar) lleva al lado el
/// botón «Mensajes»; si los dos no caben en una fila, se apilan. Vive en un
/// solo lugar para las dos apps.
class PuntoEnMapsSolicitud extends StatelessWidget {
  const PuntoEnMapsSolicitud({required this.punto, this.alMensajes, super.key});

  final GeoPunto punto;
  final VoidCallback? alMensajes;

  @override
  Widget build(BuildContext context) {
    final mapa = BotonAbrirEnMapsCampo(
      punto: punto,
      anchoCompleto: false,
      compacto: alMensajes != null,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: alMensajes == null
          ? mapa
          : OverflowBar(
              spacing: EspaciadoCampo.s,
              overflowSpacing: EspaciadoCampo.s,
              children: [
                mapa,
                BotonSecundarioCampo(
                  key: const ValueKey('trabajo-chat'),
                  texto: AppLocalizations.of(context).trabajoMensajes,
                  icono: Icons.chat_bubble_outline_rounded,
                  enAcento: true,
                  compacto: true,
                  onPressed: alMensajes,
                ),
              ],
            ),
    );
  }
}
