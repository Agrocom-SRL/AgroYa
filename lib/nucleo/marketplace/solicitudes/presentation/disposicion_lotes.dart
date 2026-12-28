import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/fila_dato_solicitud.dart';

/// La etiqueta de un código de `disposicion_lotes` (`continuos`,
/// `separados`, `distantes`); `null` si no vino o es otro código.
String? etiquetaDisposicionLotes(AppLocalizations l10n, String? codigo) =>
    switch (codigo) {
      'continuos' => l10n.solicitarLotesContinuos,
      'separados' => l10n.solicitarLotesSeparados,
      'distantes' => l10n.solicitarLotesDistantes,
      _ => null,
    };

/// La etiqueta de un código de `limpieza` (`limpio`, `algunos_obstaculos`,
/// `muchos_obstaculos`); `null` si no vino o es otro código.
String? etiquetaObstaculos(AppLocalizations l10n, String? codigo) =>
    switch (codigo) {
      'limpio' => l10n.detalleObstaculosNinguno,
      'algunos_obstaculos' => l10n.detalleObstaculosAlgunos,
      'muchos_obstaculos' => l10n.detalleObstaculosMuchos,
      _ => null,
    };

/// La fila «Obstáculos: Algunos» del detalle de una solicitud; `null` si
/// el cliente no los declaró.
FilaDatoSolicitud? filaObstaculos(AppLocalizations l10n, String? codigo) {
  final valor = etiquetaObstaculos(l10n, codigo);
  if (valor == null) return null;
  final limpio = codigo == 'limpio';
  return FilaDatoSolicitud(
    key: const ValueKey('detalle-obstaculos'),
    icono: limpio
        ? Icons.check_circle_outline_rounded
        : Icons.warning_amber_rounded,
    etiqueta: l10n.detalleSolicitudObstaculos,
    valor: valor,
    aviso: !limpio,
  );
}

/// La fila «Lotes: Continuos» del detalle de una solicitud, en las dos apps;
/// `null` si el cliente no declaró la disposición de los lotes.
FilaDatoSolicitud? filaDisposicionLotes(AppLocalizations l10n, String? codigo) {
  final valor = etiquetaDisposicionLotes(l10n, codigo);
  if (valor == null) return null;
  return FilaDatoSolicitud(
    key: const ValueKey('detalle-disposicion-lotes'),
    icono: Icons.grid_view_rounded,
    etiqueta: l10n.detalleSolicitudLotes,
    valor: valor,
  );
}
