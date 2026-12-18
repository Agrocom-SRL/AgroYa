import 'package:flutter/material.dart';

import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';

/// Cuadro de una hora del horario de silencio: casi cuadrado (radio
/// [RadioCampo.cuadro]), con fondo y borde ámbar suave y la hora en el ámbar
/// de texto de la paleta (`alerta`, ≥ 4,5:1 sobre su contenedor), igual en
/// las dos apps. Alto táctil de [ObjetivoTactilCampo.minimo].
class CuadroHoraCampo extends StatelessWidget {
  const CuadroHoraCampo({
    required this.etiqueta,
    required this.hora,
    required this.onPressed,
    super.key,
  });

  final String etiqueta;
  final String hora;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    return Semantics(
      button: true,
      label: '$etiqueta $hora',
      excludeSemantics: true,
      child: Material(
        color: paleta.ambarContenedor,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.focoAmbar),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.s,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    etiqueta,
                    style: EscalaPaginaCampo.secundario(
                      context,
                    ).copyWith(color: paleta.alerta),
                  ),
                  const SizedBox(width: EspaciadoCampo.s),
                  Text(
                    hora,
                    style: TipografiaCampo.cifraMedia.copyWith(
                      color: paleta.alerta,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
