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
    this.fotoRespaldo,
    this.dato,
    this.nota,
    this.notaIcono,
    this.notaTono = TonoNotaCampo.marca,
    this.onTap,
    this.seleccionada = false,
    this.insignias = const [],
    this.etiquetaSemantica,
    super.key,
  });

  /// `assets/…` o URL (decorativa).
  final String foto;

  /// `assets/…` que reemplaza a [foto] si es de red y no llega.
  final String? fotoRespaldo;
  final String titulo;
  final String? dato;
  final String? nota;
  final IconData? notaIcono;
  final TonoNotaCampo notaTono;
  final VoidCallback? onTap;
  final bool seleccionada;

  /// Pastillas bajo la nota («Urgente», «Vence hoy», «Ofertaste»), en una
  /// fila que se parte con el texto ampliado. Decorativas para el lector de
  /// pantalla: lo que dicen va en [etiquetaSemantica].
  final List<Widget> insignias;

  /// Lo que lee el lector de pantalla en lugar de «título, dato, nota».
  final String? etiquetaSemantica;

  /// Lado de la foto.
  static const double ladoFoto = 84;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    final colorNota = notaTono == TonoNotaCampo.aviso
        ? paleta.alerta
        // En el oscuro, el verde de cabecera no se lee sobre la superficie.
        : paleta.brillo == Brightness.dark
        ? paleta.acentoTexto
        : paleta.cabecera;
    final etiqueta = etiquetaSemantica ?? [titulo, ?dato, ?nota].join(', ');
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
              : BorderSide(color: paleta.bordeTarjeta),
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
                      rutaRespaldo: fotoRespaldo,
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
                          style: TipografiaCampo.metadato.copyWith(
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
                      if (insignias.isNotEmpty) ...[
                        const SizedBox(height: EspaciadoCampo.s),
                        Wrap(
                          spacing: EspaciadoCampo.xs,
                          runSpacing: EspaciadoCampo.xs,
                          children: insignias,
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
