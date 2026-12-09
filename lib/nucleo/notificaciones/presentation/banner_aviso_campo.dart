import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// El aviso destacado de arriba, común a las dos apps: un icono, un título,
/// una línea de detalle y una sola acción, con «Cerrar». Con el texto muy
/// grande la acción baja a su propia fila para que nada se corte. El tema
/// (claro del cliente, campo del operador) lo pone la paleta de la app.
class BannerAvisoCampo extends StatelessWidget {
  const BannerAvisoCampo({
    required this.icono,
    required this.titulo,
    required this.textoAccion,
    required this.claveAccion,
    required this.alAccion,
    required this.alCerrar,
    this.detalle,
    this.lineasTitulo = 1,
    this.apilar = false,
    this.etiquetaSemantica,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final String textoAccion;
  final Key claveAccion;
  final VoidCallback alAccion;
  final VoidCallback alCerrar;

  /// Líneas del título con el texto en tamaño normal; con texto grande
  /// siempre caben tres.
  final int lineasTitulo;

  /// La acción baja a su propia fila aunque el texto sea normal: para los
  /// títulos que no caben junto a ella.
  final bool apilar;
  final String? etiquetaSemantica;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final grande = apilar || MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final icon = Icon(icono, color: paleta.acentoTexto);
    final textos = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          maxLines: grande ? 3 : lineasTitulo,
          overflow: TextOverflow.ellipsis,
          style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
        ),
        if (detalle != null)
          Text(
            detalle!,
            maxLines: grande ? 4 : 2,
            overflow: TextOverflow.ellipsis,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
      ],
    );
    final accion = BotonSecundarioCampo(
      key: claveAccion,
      texto: textoAccion,
      onPressed: alAccion,
    );
    final cerrar = IconButton(
      tooltip: l10n.alertaCerrar,
      constraints: const BoxConstraints.tightFor(
        width: ObjetivoTactilCampo.minimo,
        height: ObjetivoTactilCampo.minimo,
      ),
      onPressed: alCerrar,
      icon: Icon(Icons.close_rounded, color: paleta.texto),
    );
    return Padding(
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: Semantics(
        liveRegion: true,
        label: etiquetaSemantica ?? l10n.alertaSemantica,
        child: Material(
          color: paleta.superficieElevada,
          elevation: 6,
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            child: grande
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          icon,
                          const SizedBox(width: EspaciadoCampo.m),
                          Expanded(child: textos),
                        ],
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      // Si no caben juntos, «Cerrar» baja a otra fila.
                      Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [accion, cerrar],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: EspaciadoCampo.m),
                      Expanded(child: textos),
                      const SizedBox(width: EspaciadoCampo.s),
                      accion,
                      cerrar,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
