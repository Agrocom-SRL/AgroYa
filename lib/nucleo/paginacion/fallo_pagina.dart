import '../../l10n/app_localizations.dart';

/// Por qué falló cargar la página siguiente de una lista. El cubit solo dice
/// el motivo; el texto lo pone la pantalla con AppLocalizations (ADR 0022).
enum FalloPagina {
  sinConexion,
  general;

  /// [general] es el texto del fallo que no es de red, propio de cada lista.
  String texto(AppLocalizations l10n, String general) =>
      this == FalloPagina.sinConexion ? l10n.paginaFalloSinConexion : general;
}
