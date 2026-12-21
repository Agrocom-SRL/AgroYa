import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Textos de los enums de la cuenta, con `switch` exhaustivo (ADR 0022).
extension TextosDisponibilidad on Disponibilidad {
  String etiqueta(AppLocalizations l10n) => switch (this) {
    Disponibilidad.disponible => l10n.disponibilidadDisponible,
    Disponibilidad.ocupado => l10n.disponibilidadOcupado,
    Disponibilidad.enTrabajo => l10n.disponibilidadEnTrabajo,
  };

  String detalle(AppLocalizations l10n) => switch (this) {
    Disponibilidad.disponible => l10n.disponibilidadDisponibleDetalle,
    Disponibilidad.ocupado => l10n.disponibilidadOcupadoDetalle,
    Disponibilidad.enTrabajo => l10n.disponibilidadEnTrabajoDetalle,
  };

  IconData get icono => switch (this) {
    Disponibilidad.disponible => Icons.notifications_active_outlined,
    Disponibilidad.ocupado => Icons.do_not_disturb_on_outlined,
    Disponibilidad.enTrabajo => Icons.flight_takeoff_outlined,
  };
}
