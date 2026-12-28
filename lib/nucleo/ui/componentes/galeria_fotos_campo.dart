import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'visor_fotos_campo.dart';

/// Una foto de la galería: cómo se pinta ([imagen], que recibe el ajuste
/// porque el mosaico la recorta y el visor la muestra entera) y lo que
/// anuncia el lector de pantalla ([descripcion], «Foto 2 de 5 del terreno»).
///
/// [miniatura] pinta el derivado chico que entrega la API para la tira y la
/// cuadrícula (`TiraFotosCampo`, `PaginaFotosCampo`); el visor siempre usa
/// [imagen]. Sin ella, las miniaturas usan [imagen].
class FotoGaleriaCampo {
  const FotoGaleriaCampo({
    required this.imagen,
    required this.descripcion,
    this.miniatura,
    this.conAcciones = false,
  });

  final Widget Function(BoxFit ajuste) imagen;
  final String descripcion;
  final Widget Function(BoxFit ajuste)? miniatura;

  /// [imagen] puede traer controles («Reintentar»): el visor los deja al
  /// alcance del lector de pantalla.
  final bool conAcciones;

  /// La imagen para una miniatura.
  Widget paraMiniatura(BoxFit ajuste) => (miniatura ?? imagen)(ajuste);
}

/// Galería de fotos en mosaico, al estilo de un collage: la primera foto
/// grande y las demás en celdas más chicas (hasta [maximoVisibles]; si hay
/// más, la última lleva «+N»). Tocar cualquier celda abre el visor a pantalla
/// completa ([abrirVisorFotosCampo]) en esa foto, con una transición `Hero`
/// corta que respeta «reducir movimiento».
///
/// Sin fotos no pinta nada: quien la usa dice qué pasa en ese caso (cada
/// pantalla tiene su texto de vacío). Es el componente común de las dos apps
/// para las fotos del terreno y del dron.
///
/// | Fotos | Mosaico |
/// |---|---|
/// | 1 | una foto a todo el ancho |
/// | 2 | dos mitades |
/// | 3 | grande a la izquierda y dos apiladas |
/// | 4 | grande arriba y tres debajo |
/// | 5 o más | grande y dos apiladas arriba, dos debajo |
class GaleriaFotosCampo extends StatefulWidget {
  const GaleriaFotosCampo({
    required this.fotos,
    this.aspecto,
    this.claveBase = 'galeria-foto',
    super.key,
  });

  final List<FotoGaleriaCampo> fotos;

  /// Ancho entre alto del mosaico; por defecto 1,6 con una foto y 1,25 con
  /// más.
  final double? aspecto;

  /// Prefijo de las llaves de las celdas (`<claveBase>-<i>`), para pruebas.
  final String claveBase;

  /// Cuántas celdas se ven antes del «+N».
  static const int maximoVisibles = 5;

  @override
  State<GaleriaFotosCampo> createState() => _GaleriaFotosCampoState();
}

class _GaleriaFotosCampoState extends State<GaleriaFotosCampo> {
  /// Identifica esta galería en los `Hero`: dos galerías en una misma ruta no
  /// comparten etiquetas.
  final Object _id = Object();

  static const double _gap = EspaciadoCampo.xs;

  void _abrir(int indice) => abrirVisorFotosCampo(
    context,
    fotos: widget.fotos,
    inicial: indice,
    heroId: _id,
  );

  @override
  Widget build(BuildContext context) {
    final fotos = widget.fotos;
    if (fotos.isEmpty) return const SizedBox.shrink();
    final visibles = fotos.length.clamp(1, GaleriaFotosCampo.maximoVisibles);
    final restantes = fotos.length - visibles;
    final aspecto = widget.aspecto ?? (fotos.length == 1 ? 1.6 : 1.25);

    Widget celda(int i) => _Celda(
      key: ValueKey('${widget.claveBase}-$i'),
      foto: fotos[i],
      heroTag: (_id, i),
      restantes: i == visibles - 1 ? restantes : 0,
      alTocar: () => _abrir(i),
    );

    final Widget mosaico = switch (visibles) {
      1 => celda(0),
      2 => Row(
        children: [
          Expanded(child: celda(0)),
          const SizedBox(width: _gap),
          Expanded(child: celda(1)),
        ],
      ),
      3 => _grandeYApiladas(celda),
      4 => Column(
        children: [
          Expanded(flex: 3, child: celda(0)),
          const SizedBox(height: _gap),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(child: celda(1)),
                const SizedBox(width: _gap),
                Expanded(child: celda(2)),
                const SizedBox(width: _gap),
                Expanded(child: celda(3)),
              ],
            ),
          ),
        ],
      ),
      _ => Column(
        children: [
          Expanded(flex: 3, child: _grandeYApiladas(celda)),
          const SizedBox(height: _gap),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(child: celda(3)),
                const SizedBox(width: _gap),
                Expanded(child: celda(4)),
              ],
            ),
          ),
        ],
      ),
    };
    return AspectRatio(aspectRatio: aspecto, child: mosaico);
  }

  /// La foto 0 grande (dos tercios) y la 1 y la 2 apiladas a su derecha.
  Widget _grandeYApiladas(Widget Function(int) celda) => Row(
    children: [
      Expanded(flex: 2, child: celda(0)),
      const SizedBox(width: _gap),
      Expanded(
        child: Column(
          children: [
            Expanded(child: celda(1)),
            const SizedBox(height: _gap),
            Expanded(child: celda(2)),
          ],
        ),
      ),
    ],
  );
}

class _Celda extends StatelessWidget {
  const _Celda({
    required this.foto,
    required this.heroTag,
    required this.restantes,
    required this.alTocar,
    super.key,
  });

  final FotoGaleriaCampo foto;
  final Object heroTag;

  /// Fotos que no caben en el mosaico; solo la última celda lo lleva.
  final int restantes;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final radio = BorderRadius.circular(RadioCampo.media);
    return Semantics(
      image: true,
      button: true,
      onTap: alTocar,
      label: restantes > 0
          ? '${foto.descripcion}. ${l10n.galeriaVerMas(restantes)}'
          : foto.descripcion,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: radio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(tag: heroTag, child: foto.imagen(BoxFit.cover)),
            if (restantes > 0)
              ColoredBox(
                color: paleta.grafito.withValues(alpha: 0.6),
                child: Center(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.5,
                    child: Text(
                      '+$restantes',
                      style: TipografiaCampo.cifraMedia.copyWith(
                        color: paleta.sobreGrafito,
                      ),
                    ),
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: alTocar),
            ),
          ],
        ),
      ),
    );
  }
}
