import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Lo que se eligió en [mostrarHojaOrigenFotoCampo].
enum EleccionHojaFoto { ver, camara, galeria, quitar }

/// Hoja inferior para sumar una foto: asa arriba y dos filas con ícono en el
/// acento, «Tomar una foto» y «Elegir de la galería». Con [textoQuitar] suma
/// una última fila en el tono de peligro, y con [textoVer] una primera para ver
/// la foto que ya hay.
///
/// Las filas llevan la clave `<prefijoClave>-ver`, `<prefijoClave>-camara`,
/// `<prefijoClave>-galeria` y `<prefijoClave>-quitar-hoja`. Devuelve la elección, o `null` si la hoja
/// se cerró sin elegir; el permiso de cámara lo pide quien llama.
Future<EleccionHojaFoto?> mostrarHojaOrigenFotoCampo(
  BuildContext context, {
  required String prefijoClave,
  String? textoQuitar,
  String? textoVer,
}) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<EleccionHojaFoto>(
    context: context,
    showDragHandle: true,
    builder: (hoja) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (textoVer != null)
            OpcionHojaFotoCampo(
              key: Key('$prefijoClave-ver'),
              icono: Icons.visibility_outlined,
              texto: textoVer,
              alToque: () => Navigator.pop(hoja, EleccionHojaFoto.ver),
            ),
          OpcionHojaFotoCampo(
            key: Key('$prefijoClave-camara'),
            icono: Icons.photo_camera_outlined,
            texto: l10n.fotoPerfilTomarUnaFoto,
            alToque: () => Navigator.pop(hoja, EleccionHojaFoto.camara),
          ),
          OpcionHojaFotoCampo(
            key: Key('$prefijoClave-galeria'),
            icono: Icons.photo_library_outlined,
            texto: l10n.fotoPerfilElegirGaleria,
            alToque: () => Navigator.pop(hoja, EleccionHojaFoto.galeria),
          ),
          if (textoQuitar != null)
            OpcionHojaFotoCampo(
              key: Key('$prefijoClave-quitar-hoja'),
              icono: Icons.delete_outline_rounded,
              peligro: true,
              texto: textoQuitar,
              alToque: () => Navigator.pop(hoja, EleccionHojaFoto.quitar),
            ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
      ),
    ),
  );
}

/// Una fila de [mostrarHojaOrigenFotoCampo]: ícono en el acento (o en el tono
/// de error si es [peligro]) y el texto, con objetivo de 56 dp.
class OpcionHojaFotoCampo extends StatelessWidget {
  const OpcionHojaFotoCampo({
    required this.icono,
    required this.texto,
    required this.alToque,
    this.peligro = false,
    super.key,
  });

  final IconData icono;
  final String texto;
  final VoidCallback alToque;
  final bool peligro;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: ObjetivoTactilCampo.guantes,
    leading: Icon(
      icono,
      color: peligro ? context.paleta.error : context.paleta.acentoTexto,
    ),
    title: Text(texto),
    onTap: alToque,
  );
}
