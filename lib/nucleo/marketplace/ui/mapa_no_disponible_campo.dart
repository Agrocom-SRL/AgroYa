import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import 'area_tapada_mapa_campo.dart';

/// Lo que ocupa un mapa cuando Google Maps no puede montarse (sin clave en
/// el build, fuera de Android e iOS o bajo `flutter test`): una tarjeta
/// «Mapa no disponible» con tokens de `nucleo/ui`. No dibuja ningún mapa de
/// respaldo, lote ni marcador: Google Maps es el único motor (ADR 0032).
///
/// Con la letra grande y algo flotando encima no se encoge: empieza debajo de lo que
/// flota sobre el mapa ([AreaTapadaMapaCampo]), deja primero el detalle y
/// después el ícono si no caben, y se desplaza. El lector de pantalla lee
/// siempre el título y el detalle.
class MapaNoDisponibleCampo extends StatelessWidget {
  const MapaNoDisponibleCampo({super.key});

  static const double _ancho = 260;

  /// Alto libre, a letra normal, desde el que caben el detalle y el ícono
  /// (el del detalle crece con la escala del texto).
  static const double _altoConDetalle = 200;
  static const double _altoConIcono = 110;

  Widget _conLetraGrande(BuildContext context, EdgeInsets tapado) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = Theme.of(context).textTheme;
    return Padding(
      padding: tapado,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (c.maxHeight >= _altoConIcono) ...[
                  Icon(
                    Icons.map_outlined,
                    size: 32,
                    color: paleta.textoSecundario,
                  ),
                  const SizedBox(height: EspaciadoCampo.s),
                ],
                Text(
                  l10n.mapaNoDisponibleTitulo,
                  textAlign: TextAlign.center,
                  style: tema.titleMedium?.copyWith(color: paleta.texto),
                ),
                if (c.maxHeight >=
                    MediaQuery.textScalerOf(
                      context,
                    ).scale(_altoConDetalle)) ...[
                  const SizedBox(height: EspaciadoCampo.xs),
                  Text(
                    l10n.mapaNoDisponibleDetalle,
                    textAlign: TextAlign.center,
                    style: tema.bodyMedium?.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = Theme.of(context).textTheme;
    final tapado = AreaTapadaMapaCampo.de(context);
    final grande =
        tapado != null && MediaQuery.textScalerOf(context).scale(1) > 1;
    return Semantics(
      container: true,
      label: '${l10n.mapaNoDisponibleTitulo}. ${l10n.mapaNoDisponibleDetalle}',
      child: ExcludeSemantics(
        child: ColoredBox(
          color: paleta.superficie,
          child: grande
              ? _conLetraGrande(context, tapado)
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(EspaciadoCampo.l),
                    // En un mapa chico (miniatura) el contenido se encoge en vez
                    // de desbordar.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: _ancho,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.map_outlined,
                              size: 32,
                              color: paleta.textoSecundario,
                            ),
                            const SizedBox(height: EspaciadoCampo.s),
                            Text(
                              l10n.mapaNoDisponibleTitulo,
                              textAlign: TextAlign.center,
                              style: tema.titleMedium?.copyWith(
                                color: paleta.texto,
                              ),
                            ),
                            const SizedBox(height: EspaciadoCampo.xs),
                            Text(
                              l10n.mapaNoDisponibleDetalle,
                              textAlign: TextAlign.center,
                              style: tema.bodyMedium?.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
