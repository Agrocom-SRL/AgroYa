import '../../../l10n/app_localizations.dart';
import '../domain/cultivo_sugerido.dart';

/// El título de sección de una [CategoriaDeCultivo].
String textoDeCategoria(AppLocalizations t, CategoriaDeCultivo categoria) =>
    switch (categoria) {
      CategoriaDeCultivo.cultivo => t.cultivosSeccionCultivos,
      CategoriaDeCultivo.pastura => t.cultivosSeccionPasturas,
    };
