import 'package:flutter/material.dart';

import '../../ui/componentes/contenido_envio_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Acción principal de una pantalla del marketplace: botón naranja del tema a
/// ancho completo, con estado de envío. Mientras [enviando] no acepta toques,
/// muestra el gerundio ([textoEnviando]) con un indicador y lo anuncia a los
/// lectores de pantalla.
///
/// Se encoge apenas al presionarlo (`MovimientoCampo.escalaPresionado`);
/// con movimiento reducido no hay escala.
class BotonPrincipalMarketplace extends StatefulWidget {
  const BotonPrincipalMarketplace({
    required this.texto,
    required this.onPressed,
    this.enviando = false,
    this.textoEnviando,
    this.icono,
    this.alto = altoMinimo,
    super.key,
  });

  final String texto;
  final VoidCallback? onPressed;

  /// Hay un envío en curso.
  final bool enviando;

  /// Gerundio visible y anunciado mientras [enviando].
  final String? textoEnviando;

  /// Ícono al final del texto (por ejemplo, una flecha de avance).
  final IconData? icono;

  /// Alto mínimo; 56 dp con guantes en operador.
  final double alto;

  /// Alto mínimo: cuatro pasos por encima del objetivo táctil del cliente.
  static const double altoMinimo =
      ObjetivoTactilCampo.minimo + EspaciadoCampo.xs;

  @override
  State<BotonPrincipalMarketplace> createState() =>
      _BotonPrincipalMarketplaceState();
}

class _BotonPrincipalMarketplaceState extends State<BotonPrincipalMarketplace> {
  bool _presionado = false;

  void _presionar(bool valor) {
    if (_presionado != valor) setState(() => _presionado = valor);
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final activo = widget.onPressed != null && !widget.enviando;
    final reducido = MovimientoCampo.reducido(context);
    final fondo = paleta.botonPrincipal;
    final sobreFondo = paleta.sobreBotonPrincipal;
    return semanticaDeEnvio(
      context,
      enviando: widget.enviando,
      textoEnviando: widget.textoEnviando,
      child: Listener(
        onPointerDown: (_) => _presionar(activo),
        onPointerUp: (_) => _presionar(false),
        onPointerCancel: (_) => _presionar(false),
        child: AnimatedScale(
          scale: _presionado && !reducido
              ? MovimientoCampo.escalaPresionado
              : 1,
          duration: MovimientoCampo.toque,
          curve: MovimientoCampo.entrada,
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: activo ? widget.onPressed : null,
              style: FilledButton.styleFrom(
                minimumSize: Size(64, widget.alto),
                // Enviando conserva su color: un botón gris parecería
                // deshabilitado por un error.
                disabledBackgroundColor: widget.enviando
                    ? fondo
                    : paleta.texto.withValues(alpha: 0.12),
                disabledForegroundColor: widget.enviando
                    ? sobreFondo
                    : paleta.textoSecundario,
              ),
              child: ContenidoEnvioCampo(
                enviando: widget.enviando,
                textoEnviando: widget.textoEnviando,
                color: sobreFondo,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(widget.texto, textAlign: TextAlign.center),
                    ),
                    if (widget.icono != null) ...[
                      const SizedBox(width: EspaciadoCampo.s),
                      Icon(widget.icono, size: 20),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
