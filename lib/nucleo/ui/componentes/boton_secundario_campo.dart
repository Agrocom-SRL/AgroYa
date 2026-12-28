import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import 'contenido_envio_campo.dart';

/// Átomo «botón secundario»: contorno sin relleno, junto a un
/// `BotonPrimarioCampo` o dentro de una tarjeta («Comparar ofertas →»).
///
/// Medidas y tono salen del [TemaCampo]: en el `operador`, píldora de 56 con el
/// texto principal y un borde tenue; en el `cliente`, alto 48, radio 16,
/// borde de 1,5 y texto 15/700 en el acento (handoff «AgroYa Cliente»).
/// El alto es un mínimo: con el texto escalado al 200 % el botón crece.
class BotonSecundarioCampo extends StatelessWidget {
  const BotonSecundarioCampo({
    required this.texto,
    required this.onPressed,
    this.icono,
    this.anchoCompleto = false,
    this.enAcento,
    this.enviando = false,
    this.textoEnviando,
    this.compacto = false,
    super.key,
  });

  final String texto;
  final VoidCallback? onPressed;

  /// Ícono opcional a la izquierda de la etiqueta; nunca reemplaza al texto.
  final IconData? icono;

  /// Ocupa todo el ancho disponible.
  final bool anchoCompleto;

  /// Texto y borde en el acento (verde) aunque el flavor use el secundario
  /// neutro: las acciones secundarias del mercado y del trabajo en el lote
  /// del operador. Nulo = lo que diga `TemaCampo.secundarioEnAcento`.
  final bool? enAcento;

  /// Hay un envío en curso (rechazar una oferta, retirarla): deshabilita el
  /// botón y muestra el gerundio con un indicador del color del texto.
  final bool enviando;

  /// Gerundio visible y anunciado mientras [enviando] («Rechazando…»).
  final String? textoEnviando;

  /// Menos relleno a los lados, para que dos botones quepan en una fila.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tema = context.temaCampo;
    const etiqueta = TextStyle(fontWeight: FontWeight.w700, fontSize: 15);
    final acento = enAcento ?? tema.secundarioEnAcento;
    final color = acento ? paleta.acentoTexto : paleta.texto;
    final borde = acento ? paleta.acento : paleta.texto.withValues(alpha: 0.2);
    // En el acento, el contorno es de 1,5 como el del cliente.
    final grosor = acento && tema.bordeBotonSecundario < 1.5
        ? 1.5
        : tema.bordeBotonSecundario;
    final boton = ConstrainedBox(
      constraints: BoxConstraints(minHeight: tema.altoBotonSecundario),
      child: OutlinedButton(
        onPressed: enviando ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          disabledForegroundColor: enviando ? color : null,
          minimumSize: Size(64, tema.altoBotonSecundario),
          padding: EdgeInsets.symmetric(
            horizontal: compacto ? 16 : 24,
            vertical: 12,
          ),
          side: BorderSide(color: borde, width: grosor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tema.radioBotonSecundario),
          ),
        ),
        child: ContenidoEnvioCampo(
          enviando: enviando,
          textoEnviando: textoEnviando,
          color: color,
          child: icono == null
              ? Text(texto, textAlign: TextAlign.center, style: etiqueta)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icono, size: 20),
                    SizedBox(width: tema.separacionIconoBoton),
                    Flexible(
                      child: Text(
                        texto,
                        textAlign: TextAlign.center,
                        style: etiqueta,
                      ),
                    ),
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
