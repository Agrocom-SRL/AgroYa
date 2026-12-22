import 'package:flutter/material.dart';

import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart'
    show DisposicionLotes;
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';

/// Las opciones de «Disposición de los lotes» para el selector segmentado,
/// igual al de los obstáculos del terreno. La usan el paso de solicitar y la
/// edición.
List<OpcionCampo<DisposicionLotes>> opcionesDisposicionLotes(
  AppLocalizations l10n,
) => [
  OpcionCampo(
    DisposicionLotes.continuos,
    l10n.solicitarLotesContinuos,
    icono: Icons.crop_square_rounded,
  ),
  OpcionCampo(
    DisposicionLotes.separados,
    l10n.solicitarLotesSeparados,
    icono: Icons.grid_view_rounded,
  ),
  OpcionCampo(
    DisposicionLotes.distantes,
    l10n.solicitarLotesDistantes,
    icono: Icons.scatter_plot_rounded,
  ),
];
