import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'presionable_campo.dart';

/// Molécula «opción grande»: una de pocas opciones excluyentes que se elige
/// con el pulgar (o con guantes) y que necesita una línea de explicación —
/// la disponibilidad del piloto («Disponible / Ocupado / En trabajo»).
///
/// Tarjeta de radio 18 con la casilla del [icono] (44, radio 12), el
/// [titulo] 17/800 y el [detalle] 14/500. Es el lenguaje de
/// `OpcionSeleccionableCampo` y de las filas del perfil a otra escala:
/// elegida lleva fondo `acentoContenedor`, borde de 1,5 en el acento, la
/// casilla en el acento con el ícono en `sobreAcento` y un check que entra
/// con un fundido corto (el estado no depende solo del color); sin elegir,
/// superficie con el borde de la paleta y la casilla green-100.
///
/// Alto mínimo [altoMinimo] (72, el objetivo de modo campo). Se encoge al
/// presionarla ([PresionableCampo]). Sin [onTap] queda deshabilitada (se
/// anuncia así). Para el lector es un botón seleccionable de un grupo
/// excluyente: «título. detalle».
class OpcionGrandeCampo extends StatelessWidget {
  const OpcionGrandeCampo({
    required this.icono,
    required this.titulo,
    required this.seleccionada,
    required this.onTap,
    this.detalle,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final bool seleccionada;
  final VoidCallback? onTap;

  static const double altoMinimo = ObjetivoTactilCampo.campo;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 44;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    // Sobre el contenedor del acento, todo el texto va en su tono propio
    // (AAA en los dos modos del piloto).
    final colorTitulo = seleccionada
        ? paleta.sobreAcentoContenedor
        : paleta.texto;
    final colorDetalle = seleccionada
        ? paleta.sobreAcentoContenedor
        : paleta.textoSecundario;
    return Semantics(
      button: true,
      selected: seleccionada,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      onTap: onTap,
      label: detalle == null ? titulo : '$titulo. $detalle',
      excludeSemantics: true,
      child: PresionableCampo(
        borde: BorderSide(
          color: seleccionada ? paleta.acento : paleta.borde,
          width: seleccionada ? 1.5 : 1,
        ),
        onTap: onTap,
        forma: forma,
        color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: altoMinimo),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.m,
            ),
            child: Row(
              children: [
                Container(
                  width: ladoIcono,
                  height: ladoIcono,
                  decoration: BoxDecoration(
                    color: seleccionada
                        ? paleta.acento
                        : paleta.acentoContenedor,
                    borderRadius: BorderRadius.circular(RadioCampo.chip),
                  ),
                  child: Icon(
                    icono,
                    size: 24,
                    color: seleccionada
                        ? paleta.sobreAcento
                        : paleta.sobreAcentoContenedor,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TipografiaCampo.tituloSeccion.copyWith(
                          color: colorTitulo,
                        ),
                      ),
                      if (detalle != null)
                        Text(
                          detalle!,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            color: colorDetalle,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                AnimatedOpacity(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.rapida,
                  ),
                  curve: MovimientoCampo.entrada,
                  opacity: seleccionada ? 1 : 0,
                  child: Icon(Icons.check_circle_rounded, color: paleta.acento),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
