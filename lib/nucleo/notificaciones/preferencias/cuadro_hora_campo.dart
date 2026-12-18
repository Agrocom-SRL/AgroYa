import 'package:flutter/material.dart';

import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';

/// Cuadro de una hora del horario de silencio: control secundario neutro
/// (60-30-10: el ámbar no es fondo), casi cuadrado (radio
/// [RadioCampo.cuadro]), con fondo de superficie, borde `bordeTarjeta`, la
/// etiqueta en texto secundario y la hora en texto principal con la fuente
/// mono. Con [atenuado] se ve más suave pero legible. Alto táctil de
/// [ObjetivoTactilCampo.minimo].
class CuadroHoraCampo extends StatelessWidget {
  const CuadroHoraCampo({
    required this.etiqueta,
    required this.hora,
    required this.onPressed,
    this.atenuado = false,
    super.key,
  });

  final String etiqueta;
  final String hora;
  final VoidCallback onPressed;
  final bool atenuado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    return Opacity(
      opacity: atenuado ? 0.75 : 1,
      child: Semantics(
        button: true,
        label: '$etiqueta $hora',
        excludeSemantics: true,
        child: Material(
          color: paleta.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: forma,
            side: BorderSide(color: paleta.bordeTarjeta),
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
                      ).copyWith(color: paleta.textoSecundario),
                    ),
                    const SizedBox(width: EspaciadoCampo.s),
                    Text(
                      hora,
                      style: TipografiaCampo.cifraMedia.copyWith(
                        color: paleta.texto,
                      ),
                    ),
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
