import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'boton_secundario_campo.dart';

/// Organismo «tarjeta de oferta» del comparador (handoff «AgroYa Cliente»,
/// 1i): un círculo de 44 con la [letra] de quien oferta (nunca su foto),
/// [titulo] 16/800, la calificación con estrella, el dron, las [pastillas]
/// (tipo de proveedor y estado de la negociación) y el precio en mono 26/700
/// con el total a la derecha.
///
/// Plegada muestra «Ver oferta» ([textoVerOferta]) y se despliega al
/// tocarla ([alExpandir]); desplegada muestra [contenido] (el detalle y las
/// acciones, que arma la pantalla). No guarda estado de negocio: qué está
/// desplegada lo decide el dueño. Las cifras llegan ya formateadas.
class TarjetaOfertaCampo extends StatelessWidget {
  const TarjetaOfertaCampo({
    required this.letra,
    required this.titulo,
    required this.precio,
    required this.unidadPrecio,
    required this.etiquetaTotal,
    required this.total,
    this.calificacion,
    this.cantidadCalificaciones,
    this.textoSinCalificacion,
    this.dron,
    this.pastillas = const [],
    this.expandida = false,
    this.alExpandir,
    this.textoVerOferta,
    this.claveVerOferta,
    this.contenido,
    this.etiquetaSemantica,
    super.key,
  });

  /// La letra del círculo («A»).
  final String letra;

  /// «Operador A».
  final String titulo;

  /// «Bs 85» y su unidad («/ha»).
  final String precio;
  final String unidadPrecio;

  /// «Total» y «Bs 17.850».
  final String etiquetaTotal;
  final String total;

  /// Promedio ya formateado («4,9»); nulo = sin calificaciones.
  final String? calificacion;

  /// «(32)».
  final String? cantidadCalificaciones;

  /// Lo que va en lugar de la calificación cuando no hay.
  final String? textoSinCalificacion;

  /// «Agras T40».
  final String? dron;

  /// Pastillas de tipo y de estado (`ChipEstadoMarketplace`).
  final List<Widget> pastillas;

  final bool expandida;
  final VoidCallback? alExpandir;
  final String? textoVerOferta;

  /// Clave del botón «Ver oferta» (para ubicarlo en pruebas).
  final Key? claveVerOferta;

  /// Detalle y acciones de la tarjeta desplegada.
  final Widget? contenido;

  /// Resumen para el lector de pantalla; por defecto, el título.
  final String? etiquetaSemantica;

  /// Diámetro del círculo con la letra.
  static const double diametroLetra = 44;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    final linea = <InlineSpan>[
      if (calificacion != null) ...[
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(Icons.star_rounded, size: 16, color: paleta.estrella),
        ),
        const TextSpan(text: ' '),
        TextSpan(
          text: calificacion,
          style: TipografiaCampo.cifraSecundaria.copyWith(
            color: paleta.texto,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (cantidadCalificaciones != null)
          TextSpan(text: ' $cantidadCalificaciones'),
      ] else if (textoSinCalificacion != null)
        TextSpan(text: textoSinCalificacion),
      if (dron != null && dron!.isNotEmpty) TextSpan(text: ' · $dron'),
    ];
    final cabecera = Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: diametroLetra,
            height: diametroLetra,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: paleta.acentoContenedor,
              shape: BoxShape.circle,
            ),
            child: Text(
              letra,
              textScaler: escala,
              style: TipografiaCampo.metadatoFuerte.copyWith(
                color: paleta.sobreAcentoContenedor,
              ),
            ),
          ),
        ),
        const SizedBox(width: EspaciadoCampo.rejilla),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: paleta.texto,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (linea.isNotEmpty)
                Text.rich(
                  TextSpan(children: linea),
                  style: TipografiaCampo.ayuda.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final cifras = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: EspaciadoCampo.m,
      runSpacing: EspaciadoCampo.xs,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: precio,
                style: TipografiaCampo.cifraGrande.copyWith(
                  color: paleta.texto,
                ),
              ),
              TextSpan(
                text: ' $unidadPrecio',
                style: TipografiaCampo.ayuda.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              etiquetaTotal,
              style: TipografiaCampo.minimo.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            Text(
              total,
              style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
            ),
          ],
        ),
      ],
    );
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.media);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: expandida ? null : alExpandir,
      child: Container(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          border: Border.all(
            color: expandida ? paleta.acento : paleta.bordeTarjeta,
            width: expandida ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: etiquetaSemantica,
              excludeSemantics: etiquetaSemantica != null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cabecera,
                  if (pastillas.isNotEmpty) ...[
                    const SizedBox(height: EspaciadoCampo.m),
                    Wrap(
                      spacing: EspaciadoCampo.s - 2,
                      runSpacing: EspaciadoCampo.s - 2,
                      children: pastillas,
                    ),
                  ],
                  const SizedBox(height: EspaciadoCampo.m),
                  cifras,
                ],
              ),
            ),
            AnimatedSize(
              duration: duracion,
              curve: MovimientoCampo.movimiento,
              alignment: Alignment.topCenter,
              child: expandida
                  ? (contenido == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(
                              top: EspaciadoCampo.m,
                            ),
                            child: contenido,
                          ))
                  : (textoVerOferta == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(
                              top: EspaciadoCampo.m,
                            ),
                            child: BotonSecundarioCampo(
                              key: claveVerOferta,
                              texto: textoVerOferta!,
                              onPressed: alExpandir,
                              anchoCompleto: true,
                            ),
                          )),
            ),
          ],
        ),
      ),
    );
  }
}
