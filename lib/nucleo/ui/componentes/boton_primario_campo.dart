import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import 'contenido_envio_campo.dart';

/// Átomo «botón principal»: la acción principal de la pantalla, una por
/// pantalla, con un ícono opcional a la izquierda. Alto mínimo 56 (guantes,
/// sol directo). Es el CTA naranja `#FF6A00` (el 10 % del sistema 60/30/10)
/// con texto e ícono blancos (ADR 0057), en todas las pantallas y los dos
/// temas: no hay otra apariencia de acción principal.
///
/// La forma y la etiqueta salen del [TemaCampo] instalado: en el `operador`,
/// píldora y 16/700; en el `cliente`, radio 18 y 17/800 (handoff «AgroYa
/// Cliente»). El alto es un mínimo, no un valor fijo: con el texto escalado
/// al 200 % el botón crece en vez de cortar la etiqueta.
///
/// Mientras [enviando] mantiene su ancho y alto, no acepta toques (tampoco
/// un doble toque), muestra un indicador del color del texto con el
/// gerundio ([textoEnviando], «Enviando…» por defecto) y lo anuncia al
/// lector de pantalla como región viva. Con [anchoCompleto] ocupa todo el ancho.
class BotonPrimarioCampo extends StatelessWidget {
  const BotonPrimarioCampo({
    required this.texto,
    required this.onPressed,
    this.enviando = false,
    this.textoEnviando,
    this.icono,
    this.iconoDespues,
    this.anchoCompleto = false,
    super.key,
  });

  final String texto;
  final VoidCallback? onPressed;

  /// Hay un envío en curso: el botón se deshabilita y muestra el gerundio.
  final bool enviando;

  /// Gerundio visible y anunciado mientras [enviando] («Guardando…»).
  final String? textoEnviando;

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
    final fondo = paleta.botonPrincipal;
    final sobreFondo = paleta.sobreBotonPrincipal;
    final boton = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: altoMinimo),
      child: FilledButton(
        onPressed: enviando ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: fondo,
          // Enviando conserva su color: un botón apagado parecería un error.
          disabledBackgroundColor: enviando
              ? fondo
              : fondo.withValues(alpha: 0.4),
          foregroundColor: sobreFondo,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tema.radioBotonPrincipal),
          ),
        ).copyWith(overlayColor: paleta.capaBotonPrincipal),
        child: ContenidoEnvioCampo(
          enviando: enviando,
          textoEnviando: textoEnviando,
          color: sobreFondo,
          child: icono == null && iconoDespues == null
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
      ),
    );
    final conSemantica = semanticaDeEnvio(
      context,
      enviando: enviando,
      textoEnviando: textoEnviando,
      child: boton,
    );
    return anchoCompleto
        ? SizedBox(width: double.infinity, child: conSemantica)
        : conSemantica;
  }
}
