import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';
import 'galeria_fotos_campo.dart';
import 'visor_fotos_campo.dart';

/// Molécula «tira de fotos»: miniaturas cuadradas en una fila con
/// desplazamiento horizontal. Tocar una abre el visor a pantalla completa
/// ([abrirVisorFotosCampo]) en esa foto, con deslizamiento entre todas.
///
/// Pinta la [FotoGaleriaCampo.miniatura] (el derivado chico de la API) y deja
/// el original para el visor. Sin fotos no pinta nada: quien la usa dice qué
/// pasa en ese caso. Cada miniatura mide al menos [ObjetivoTactilCampo.guantes]
/// (56) y por defecto [lado] (88); con «reducir movimiento» el visor solo
/// aparece, sin transición.
///
/// Es el componente común de las dos apps: en `cliente` muestra las fotos del
/// dron de cada oferta.
class TiraFotosCampo extends StatefulWidget {
  const TiraFotosCampo({
    required this.fotos,
    this.lado = 88,
    this.claveBase = 'tira-foto',
    super.key,
  }) : assert(lado >= ObjetivoTactilCampo.guantes);

  final List<FotoGaleriaCampo> fotos;

  /// Lado de cada miniatura cuadrada (mínimo 56).
  final double lado;

  /// Prefijo de las llaves de las miniaturas (`<claveBase>-<i>`), para
  /// pruebas.
  final String claveBase;

  @override
  State<TiraFotosCampo> createState() => _TiraFotosCampoState();
}

class _TiraFotosCampoState extends State<TiraFotosCampo> {
  /// Identifica esta tira en los `Hero`: dos tiras en una misma ruta no
  /// comparten etiquetas.
  final Object _id = Object();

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
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.chip);
    return Semantics(
      container: true,
      label: l10n.galeriaTiraSemantica(fotos.length),
      child: SizedBox(
        height: widget.lado,
        child: ListView.separated(
          key: ValueKey('${widget.claveBase}-lista'),
          scrollDirection: Axis.horizontal,
          itemCount: fotos.length,
          separatorBuilder: (_, _) => const SizedBox(width: EspaciadoCampo.s),
          itemBuilder: (context, i) => Semantics(
            image: true,
            button: true,
            onTap: () => _abrir(i),
            label: fotos[i].descripcion,
            excludeSemantics: true,
            child: SizedBox.square(
              key: ValueKey('${widget.claveBase}-$i'),
              dimension: widget.lado,
              child: ClipRRect(
                borderRadius: forma,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: (_id, i),
                      child: fotos[i].paraMiniatura(BoxFit.cover),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: forma,
                        border: Border.all(color: paleta.borde),
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(onTap: () => _abrir(i)),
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
