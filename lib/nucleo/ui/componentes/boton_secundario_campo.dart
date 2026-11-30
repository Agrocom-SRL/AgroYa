import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';

/// Átomo «botón secundario»: contorno sin relleno, junto a un
/// `BotonPrimarioCampo` o dentro de una tarjeta («Comparar ofertas →»).
///
/// Medidas y tono salen del [TemaCampo]: en el `piloto`, píldora de 56 con el
/// texto principal y un borde tenue; en el `cliente`, alto 48, radio 16,
/// borde de 1,5 y texto 15/700 en el acento (handoff «DronAgro Cliente»).
/// El alto es un mínimo: con el texto escalado al 200 % el botón crece.
class BotonSecundarioCampo extends StatelessWidget {
  const BotonSecundarioCampo({
    required this.texto,
    required this.onPressed,
    this.icono,
    this.anchoCompleto = false,
    this.enAcento,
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
  /// del piloto. Nulo = lo que diga `TemaCampo.secundarioEnAcento`.
  final bool? enAcento;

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
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          minimumSize: Size(64, tema.altoBotonSecundario),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          side: BorderSide(color: borde, width: grosor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tema.radioBotonSecundario),
          ),
        ),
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
    );
    return anchoCompleto
        ? SizedBox(width: double.infinity, child: boton)
        : boton;
  }
}
