import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'presionable_campo.dart';

/// Molécula «opción grande»: una de pocas opciones excluyentes que se elige
/// con el pulgar (o con guantes) y que necesita una línea de explicación —
/// la disponibilidad del operador («Disponible / Ocupado / En trabajo»).
///
/// Tarjeta de radio 18 con la casilla del [icono] (36, radio 12), el
/// [titulo] 16/700 y el [detalle] 13/500 en el tono secundario. Es el lenguaje de
/// `OpcionSeleccionableCampo` y de las filas del perfil a otra escala:
/// elegida lleva fondo `acentoContenedor`, borde de 1,5 en el acento, la
/// casilla en ámbar (el 10 % que resalta lo elegido) con el ícono en
/// `sobreAmbar` y un check que entra con un fundido corto (el estado no
/// depende solo del color); sin elegir, superficie con el borde de la paleta
/// y la casilla en el contenedor del acento.
///
/// Alto mínimo [altoMinimo] (56, el objetivo con guantes). Se encoge al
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

  static const double altoMinimo = ObjetivoTactilCampo.guantes;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 36;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    // Sobre el contenedor del acento, todo el texto va en su tono propio
    // (AAA en los dos modos del operador).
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
          color: seleccionada ? paleta.acento : paleta.bordeTarjeta,
          width: seleccionada ? 1.5 : 1,
        ),
        onTap: onTap,
        forma: forma,
        color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: altoMinimo),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.m,
              vertical: EspaciadoCampo.s + 2,
            ),
            child: Row(
              children: [
                Container(
                  width: ladoIcono,
                  height: ladoIcono,
                  decoration: BoxDecoration(
                    color: seleccionada
                        ? paleta.ambar
                        : paleta.acentoContenedor,
                    borderRadius: BorderRadius.circular(RadioCampo.chip),
                  ),
                  child: Icon(
                    icono,
                    size: 20,
                    color: seleccionada
                        ? paleta.sobreAmbar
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
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colorTitulo,
                        ),
                      ),
                      if (detalle != null)
                        Text(
                          detalle!,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            fontSize: 13,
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
