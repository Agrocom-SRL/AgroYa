import '../../l10n/app_localizations.dart';

/// Parte del día para el saludo («Buenos días», «Buenas tardes», «Buenas
/// noches»), según la hora local del dispositivo. La comparten el inicio del
/// cliente y el mapa del operador.
enum FranjaDelDia {
  manana,
  tarde,
  noche;

  /// De 5:00 a 11:59 es mañana; de 12:00 a 18:59, tarde; el resto, noche.
  /// Recibe el momento: quien lo llama inyecta el reloj (en pruebas, fijo).
  static FranjaDelDia de(DateTime momento) => switch (momento.hour) {
    >= 5 && < 12 => manana,
    >= 12 && < 19 => tarde,
    _ => noche,
  };

  /// «Buenos días», «Buenas tardes» o «Buenas noches».
  String saludo(AppLocalizations l10n) => switch (this) {
    manana => l10n.inicioBuenosDias,
    tarde => l10n.inicioBuenasTardes,
    noche => l10n.inicioBuenasNoches,
  };
}
