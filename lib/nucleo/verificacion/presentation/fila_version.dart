import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Pastilla y fila de una versión de documento, comunes al operador y al
/// cliente (ADR 0043). Solo muestran lo que dice el servidor.

class EtiquetaVersion extends StatelessWidget {
  const EtiquetaVersion({
    super.key,
    required this.texto,
    required this.tono,
    required this.icono,
    this.clave,
  });

  final String texto;
  final TonoEstado tono;
  final IconData icono;
  final Key? clave;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ChipEstadoMarketplace(
      key: clave,
      etiqueta: texto,
      tono: tono,
      icono: icono,
    ),
  );
}

/// Una versión: pastilla de estado, tipo y peso, motivo si lo hay y «Anular»
/// cuando el servidor lo permite.
class FilaVersionDocumento extends StatelessWidget {
  const FilaVersionDocumento({
    super.key,
    required this.clave,
    required this.version,
    required this.etiqueta,
    this.onAnular,
  });

  final String clave;
  final VersionDocumento version;
  final Widget etiqueta;

  /// Nulo si el servidor no permite anular (`acciones.puede_anular`).
  final VoidCallback? onAnular;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final mb = (version.bytes / (1024 * 1024)).toStringAsFixed(1);
    final tipo = version.tipoArchivo == TipoArchivo.pdf
        ? l10n.versionesPdf
        : l10n.versionesImagen;
    final motivo = version.motivoRechazo;
    return Column(
      key: Key(clave),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        etiqueta,
        const SizedBox(height: EspaciadoCampo.xs),
        Row(
          children: [
            Icon(
              version.tipoArchivo == TipoArchivo.pdf
                  ? Icons.picture_as_pdf_outlined
                  : Icons.image_outlined,
              size: 18,
              color: paleta.textoSecundario,
            ),
            const SizedBox(width: EspaciadoCampo.xs),
            Expanded(
              child: Text(
                '$tipo · ${l10n.versionesTamano(mb)}',
                style: TipografiaCampo.metadato.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ),
            if (version.puedeAnular && onAnular != null)
              TextButton(
                key: Key('anular-${version.id}'),
                onPressed: onAnular,
                child: Text(l10n.versionesAnular),
              ),
          ],
        ),
        if (motivo != null)
          Text(
            l10n.versionesMotivo(motivo),
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
      ],
    );
  }
}

/// La pastilla según el estado de la versión.
Widget etiquetaDeVersion(
  AppLocalizations l10n,
  VersionDocumento v, {
  required bool vigente,
}) => switch (v.estado) {
  EstadoVersion.aprobado when vigente => EtiquetaVersion(
    texto: l10n.versionesVigente,
    tono: TonoEstado.exito,
    icono: Icons.verified_outlined,
  ),
  EstadoVersion.rechazado => EtiquetaVersion(
    texto: l10n.versionesRechazado,
    tono: TonoEstado.error,
    icono: Icons.cancel_outlined,
  ),
  EstadoVersion.vencido => EtiquetaVersion(
    texto: l10n.versionesVencido,
    tono: TonoEstado.error,
    icono: Icons.event_busy_outlined,
  ),
  _ => EtiquetaVersion(
    texto: l10n.versionesSinRevisar,
    tono: TonoEstado.alerta,
    icono: Icons.hourglass_top_rounded,
  ),
};
