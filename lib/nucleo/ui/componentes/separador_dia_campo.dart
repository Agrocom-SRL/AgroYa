import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/formato_marketplace.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// «HOY» o la fecha, en mono, centrada entre los mensajes de cada día.
class SeparadorDiaCampo extends StatelessWidget {
  const SeparadorDiaCampo({super.key, required this.dia});

  final DateTime dia;

  /// Si [a] y [b] caen en el mismo día del calendario.
  static bool mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final texto = mismoDia(dia, DateTime.now())
        ? AppLocalizations.of(context).chatHoy
        : FormatoMarketplace.fechaCorta(dia).toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Center(
        child: Text(
          texto,
          style: TipografiaCampo.rotulo.copyWith(
            color: context.paleta.textoSecundario,
          ),
        ),
      ),
    );
  }
}
