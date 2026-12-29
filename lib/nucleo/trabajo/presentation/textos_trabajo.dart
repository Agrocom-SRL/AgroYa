import '../../../l10n/app_localizations.dart';
import '../domain/trabajo.dart';
import 'rescision_cubit.dart';

/// Textos de las pantallas del trabajo adjudicado: traducen lo que decide el
/// servidor (códigos, tramos, niveles) a español para la persona. No deciden
/// nada: solo nombran.
abstract final class TextosTrabajo {
  /// Qué hacer cuando una acción no salió, según el `codigo` del servidor;
  /// un código desconocido muestra el mensaje del servidor o uno genérico.
  static String fallo(AppLocalizations t, FalloTrabajo fallo) {
    if (fallo.sinRed) return t.trabajoFalloSinRed;
    return switch (fallo.motivo) {
      'estado_no_permite_rescindir' => t.trabajoFalloRescisionEstado,
      'usar_rescindir' => t.trabajoFalloUsarRescindir,
      _ => fallo.mensaje.isEmpty ? t.trabajoFalloGenerico : fallo.mensaje,
    };
  }

  static String causa(AppLocalizations t, CausaRescision causa) =>
      switch (causa) {
        CausaRescision.propia => t.trabajoCausaPropia,
        CausaRescision.fuerzaMayor => t.trabajoCausaFuerzaMayor,
        CausaRescision.incumplimientoContraparte =>
          t.trabajoCausaIncumplimiento,
      };

  static String tramo(AppLocalizations t, TramoRescision tramo) =>
      switch (tramo) {
        TramoRescision.gracia => t.trabajoTramoGracia,
        TramoRescision.anticipada => t.trabajoTramoAnticipada,
        TramoRescision.cercana => t.trabajoTramoCercana,
        TramoRescision.iniciada => t.trabajoTramoIniciada,
        TramoRescision.sinTramo => t.trabajoTramoSinTramo,
      };

  static String nivel(AppLocalizations t, NivelReincidencia nivel) =>
      switch (nivel) {
        NivelReincidencia.ninguno => t.trabajoNivelNinguno,
        // `prioridad_baja` ya no tiene efecto propio (ADR 0113 de
        // `agroya-web`): se nombra como la advertencia.
        NivelReincidencia.aviso ||
        NivelReincidencia.prioridadBaja => t.trabajoNivelAviso,
        NivelReincidencia.suspensionPropuesta =>
          t.trabajoNivelSuspensionPropuesta,
        NivelReincidencia.revision => t.trabajoNivelRevision,
      };
}
