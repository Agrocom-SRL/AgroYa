import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import 'tarjeta_documento_marketplace.dart';

/// La foto recién tomada, antes de enviarla (selfie y documentos de las dos
/// apps): `true` para usarla, `false` para repetirla y `null` si se cierra la
/// hoja. La imagen vive solo en memoria: no se escribe en disco.
/// [descripcion] es lo que anuncia el lector de pantalla («Selfie»).
Future<bool?> mostrarVistaPreviaFoto(
  BuildContext context, {
  required Uint8List bytes,
  required String descripcion,
}) {
  final l10n = AppLocalizations.of(context);
  final paleta = context.paleta;
  return mostrarHojaInferiorCampo<bool>(
    context: context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.documentosVistaPreviaTitulo,
          style: EscalaPaginaCampo.tituloSeccion(ctx),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Flexible(
          child: Semantics(
            image: true,
            label: l10n.documentosVistaPreviaSemantica(descripcion),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(RadioCampo.cuadro),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: paleta.borde),
                  borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                ),
                child: Image.memory(
                  bytes,
                  key: const Key('documento-vista-previa'),
                  height: 280,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        BotonPrimarioCampo(
          key: const Key('documento-usar-foto'),
          texto: l10n.documentosUsarFoto,
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          anchoCompleto: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        TextButton(
          key: const Key('documento-repetir'),
          style: TextButton.styleFrom(
            foregroundColor: paleta.acentoTexto,
            minimumSize: Size.fromHeight(ladoTactilDocumentos(ctx)),
          ),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.documentosRepetir),
        ),
      ],
    ),
  );
}
