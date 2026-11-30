import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Organismo «cabecera verde de página»: el bloque de identidad (green-900 en
/// el cliente, `paleta.cabecera`) con radio 32 solo abajo, que corre bajo la
/// barra de estado. Lleva «volver» de 48, [titulo] 20/800, [subtitulo] en
/// mono 13 y, a la derecha, un dato corto ([etiquetaDato] sobre
/// [valorDato], p. ej. «Tu precio / Bs 80/ha»; handoff «DronAgro Cliente»,
/// 1i).
///
/// Con el texto del sistema grande el dato baja bajo el subtítulo en vez de
/// apretar el título. Sin [alVolver] no dibuja la flecha (la pantalla es la
/// raíz). No guarda estado.
class CabeceraPaginaVerdeCampo extends StatelessWidget {
  const CabeceraPaginaVerdeCampo({
    required this.titulo,
    this.subtitulo,
    this.etiquetaDato,
    this.valorDato,
    this.alVolver,
    this.etiquetaVolver,
    super.key,
  });

  final String titulo;

  /// Línea mono bajo el título («Soya · El Palmar · 210 ha»).
  final String? subtitulo;

  /// Dato corto a la derecha: etiqueta arriba y valor mono 16/700.
  final String? etiquetaDato;
  final String? valorDato;

  final VoidCallback? alVolver;

  /// Lo que anuncia el lector de pantalla en «volver»; por defecto, el
  /// texto de Material («Atrás»).
  final String? etiquetaVolver;

  /// Desde esta escala de texto el dato baja bajo el subtítulo.
  static const double escalaApilada = 1.3;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final apilado =
        MediaQuery.textScalerOf(context).scale(10) / 10 >= escalaApilada;
    final dato = valorDato == null
        ? null
        : Semantics(
            container: true,
            child: Column(
              crossAxisAlignment: apilado
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (etiquetaDato != null)
                  Text(
                    etiquetaDato!,
                    style: TipografiaCampo.minimo.copyWith(
                      color: paleta.sobreCabeceraSecundario,
                    ),
                  ),
                Text(
                  valorDato!,
                  style: TipografiaCampo.cifraDato.copyWith(
                    color: paleta.sobreCabecera,
                  ),
                ),
              ],
            ),
          );
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            titulo,
            style: TipografiaCampo.tituloPagina.copyWith(
              color: paleta.sobreCabecera,
            ),
          ),
        ),
        if (subtitulo != null)
          Text(
            subtitulo!,
            style: TipografiaCampo.cifraSecundaria.copyWith(
              color: paleta.sobreCabeceraSecundario,
            ),
          ),
        if (apilado && dato != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          dato,
        ],
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: paleta.cabecera,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(RadioCampo.hoja),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              alVolver == null
                  ? EspaciadoCampo.margenCliente
                  : EspaciadoCampo.xs,
              EspaciadoCampo.s,
              EspaciadoCampo.l,
              EspaciadoCampo.l + 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (alVolver != null) ...[
                  IconButton(
                    key: const ValueKey('cabecera-volver'),
                    onPressed: alVolver,
                    tooltip:
                        etiquetaVolver ??
                        MaterialLocalizations.of(context).backButtonTooltip,
                    color: paleta.sobreCabecera,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(
                        ObjetivoTactilCampo.minimo,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: EspaciadoCampo.xs),
                ],
                Expanded(child: textos),
                if (!apilado && dato != null) ...[
                  const SizedBox(width: EspaciadoCampo.m),
                  dato,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
