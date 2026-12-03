import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';

/// Organismo «solicitudes que todavía no puedes ver»: lo que ve el operador
/// sin aprobar en lugar del mapa. Una tarjeta en el color de cabecera
/// (green-900 en el cliente, el verde de marca del operador) con un candado,
/// la cifra en mono y la frase «Hay N solicitudes abiertas que no puedes
/// ver hasta que te aprueben»; opcionalmente el [departamento] por el que se
/// filtró y una [accion] (p. ej. elegir el departamento).
///
/// No muestra lotes, clientes ni ubicación: solo el número que entrega el
/// servidor. No calcula nada. El lector de pantalla la lee como un bloque.
class AvisoSolicitudesOcultasCampo extends StatelessWidget {
  const AvisoSolicitudesOcultasCampo({
    required this.cantidad,
    this.departamento,
    this.accion,
    super.key,
  });

  /// Cuántas solicitudes abiertas hay (lo dice el servidor).
  final int cantidad;

  /// El departamento por el que se filtró, si se filtró.
  final String? departamento;

  /// Una acción bajo el texto (normalmente un botón secundario).
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Container(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      decoration: BoxDecoration(
        color: paleta.cabecera,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: ObjetivoTactilCampo.minimo,
                        height: ObjetivoTactilCampo.minimo,
                        decoration: BoxDecoration(
                          color: paleta.acentoContenedor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: paleta.sobreAcentoContenedor,
                        ),
                      ),
                    ),
                    const SizedBox(width: EspaciadoCampo.m),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          '$cantidad',
                          key: const ValueKey('ocultas-cifra'),
                          style: TipografiaCampo.cifraHeroe.copyWith(
                            color: paleta.sobreCabecera,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (departamento != null) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    l10n.operadorMercadoOcultasEn(departamento!),
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: paleta.sobreCabeceraSecundario,
                    ),
                  ),
                ],
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  l10n.operadorMercadoOcultas(cantidad),
                  style: TipografiaCampo.tituloSeccion.copyWith(
                    color: paleta.sobreCabecera,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  l10n.operadorMercadoOcultasDetalle,
                  style: TipografiaCampo.ayuda.copyWith(
                    color: paleta.sobreCabeceraSecundario,
                  ),
                ),
              ],
            ),
          ),
          if (accion != null) ...[
            const SizedBox(height: EspaciadoCampo.l),
            accion!,
          ],
        ],
      ),
    );
  }
}
