import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';

/// Átomo «botón principal»: el CTA ámbar (el 10 % de acento del sistema
/// 60/30/10), uno por pantalla, con texto grafito y un ícono opcional a la
/// izquierda. Alto mínimo 56 (guantes, sol directo).
///
/// La forma y la etiqueta salen del [TemaCampo] instalado: en el `piloto`,
/// píldora y 16/700; en el `cliente`, radio 18 y 17/800 (handoff «DronAgro
/// Cliente»). El alto es un mínimo, no un valor fijo: con el texto escalado
/// al 200 % el botón crece en vez de cortar la etiqueta.
///
/// Mientras [cargando] no acepta toques, muestra un indicador y lo anuncia
/// al lector de pantalla. Con [anchoCompleto] ocupa todo el ancho.
class BotonPrimarioCampo extends StatelessWidget {
  const BotonPrimarioCampo({
    required this.texto,
    required this.onPressed,
    this.cargando = false,
    this.icono,
    this.iconoDespues,
    this.anchoCompleto = false,
    super.key,
  });

  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;

  /// Ícono opcional a la izquierda de la etiqueta; nunca reemplaza al texto.
  final IconData? icono;

  /// Ícono opcional a la derecha de la etiqueta («Continuar →»), para una
  /// acción que lleva al paso siguiente.
  final IconData? iconoDespues;

  /// Ocupa todo el ancho disponible (acción principal anclada al pie).
  final bool anchoCompleto;

  /// Alto mínimo del botón.
  static const double altoMinimo = 56;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tema = context.temaCampo;
    final etiqueta = tema.estiloBotonPrincipal;
    final boton = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: altoMinimo),
      child: FilledButton(
        onPressed: cargando ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: paleta.ambar,
          disabledBackgroundColor: paleta.ambar.withValues(alpha: 0.4),
          foregroundColor: paleta.sobreAmbar,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tema.radioBotonPrincipal),
          ),
        ),
        child: cargando
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: paleta.sobreAmbar,
                ),
              )
            : icono == null && iconoDespues == null
            ? Text(texto, textAlign: TextAlign.center, style: etiqueta)
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icono != null) ...[
                    Icon(icono, size: 22),
                    SizedBox(width: tema.separacionIconoBoton),
                  ],
                  // Con el texto partido en dos líneas, el ancho es el de
                  // la línea más larga: el ícono queda pegado al texto.
                  Flexible(
                    child: Text(
                      texto,
                      textAlign: TextAlign.center,
                      textWidthBasis: TextWidthBasis.longestLine,
                      style: etiqueta,
                    ),
                  ),
                  if (iconoDespues != null) ...[
                    SizedBox(width: tema.separacionIconoBoton),
                    Icon(iconoDespues, size: 22),
                  ],
                ],
              ),
      ),
    );
    final conSemantica = cargando
        ? Semantics(
            label: AppLocalizations.of(context).uiCurso(texto),
            child: ExcludeSemantics(child: boton),
          )
        : boton;
    return anchoCompleto
        ? SizedBox(width: double.infinity, child: conSemantica)
        : conSemantica;
  }
}
