import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'imagen_red_campo.dart';

/// Tono de la nota de [TarjetaFotoFilaCampo]: en la marca (todo en orden) o
/// en el texto de advertencia (algo a tener en cuenta).
enum TonoNotaCampo { marca, aviso }

/// Molécula «fila con foto»: superficie de radio 18 con 8 de relleno, la
/// foto cuadrada de 84 (radio 14) a la izquierda, el [titulo] 17/800, un
/// [dato] en mono 13 secundario («120 ha · Soya») y una [nota] con su ícono
/// («Terreno limpio» / «Algunos obstáculos»: ícono y texto, nunca solo color).
/// Con [onTap] lleva el chevron a la derecha y se anuncia como botón. Con
/// [seleccionada] (la propiedad del pin elegido en el mapa) toma el fondo
/// `acentoContenedor`, el borde de 1,5 en el acento y un check en lugar del
/// chevron, y se anuncia como seleccionada: el estado no depende solo del
/// color.
class TarjetaFotoFilaCampo extends StatelessWidget {
  const TarjetaFotoFilaCampo({
    required this.foto,
    required this.titulo,
    this.dato,
    this.nota,
    this.notaIcono,
    this.notaTono = TonoNotaCampo.marca,
    this.onTap,
    this.seleccionada = false,
    super.key,
  });

  /// `assets/…` o URL (decorativa).
  final String foto;
  final String titulo;
  final String? dato;
  final String? nota;
  final IconData? notaIcono;
  final TonoNotaCampo notaTono;
  final VoidCallback? onTap;
  final bool seleccionada;

  /// Lado de la foto.
  static const double ladoFoto = 84;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    final colorNota = notaTono == TonoNotaCampo.aviso
        ? paleta.alerta
        : paleta.cabecera;
    final etiqueta = [titulo, ?dato, ?nota].join(', ');
    return Semantics(
      container: true,
      button: onTap != null,
      selected: seleccionada ? true : null,
      label: etiqueta,
      excludeSemantics: true,
      child: Material(
        color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: seleccionada
              ? BorderSide(color: paleta.acento, width: 1.5)
              : BorderSide(color: paleta.borde),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.s),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(RadioCampo.media),
                  child: SizedBox.square(
                    dimension: ladoFoto,
                    child: ImagenRedCampo(
                      referencia: foto,
                      ancho: ladoFoto,
                      alto: ladoFoto,
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TipografiaCampo.tituloSeccion.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      if (dato != null) ...[
                        const SizedBox(height: EspaciadoCampo.xs),
                        Text(
                          dato!,
                          style: TipografiaCampo.cifraSecundaria.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
                      if (nota != null) ...[
                        const SizedBox(height: EspaciadoCampo.xs),
                        Row(
                          children: [
                            if (notaIcono != null) ...[
                              Icon(notaIcono, size: 16, color: colorNota),
                              const SizedBox(width: EspaciadoCampo.xs),
                            ],
                            Flexible(
                              child: Text(
                                nota!,
                                style: TipografiaCampo.ayuda.copyWith(
                                  color: colorNota,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (seleccionada)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.xs,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: paleta.acento,
                    ),
                  )
                else if (onTap != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: EspaciadoCampo.xs,
                      right: EspaciadoCampo.xs,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: paleta.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
