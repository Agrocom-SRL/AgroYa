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
/// Con la letra grande, o si lo que flota encima la taparía, empieza debajo de lo que
/// flota sobre el mapa ([AreaTapadaMapaCampo]), deja primero el detalle y
/// después el ícono si no caben, y se desplaza. El lector de pantalla lee
/// siempre el título y el detalle.
class MapaNoDisponibleCampo extends StatelessWidget {
  const MapaNoDisponibleCampo({super.key});

  static const double _ancho = 260;

  static const double _icono = 32;

  /// Medio alto de la tarjeta centrada a letra normal.
  static const double _medioAlto = 70;

  /// La tarjeta centrada quedaría bajo lo que flota arriba, o la letra es
  /// grande.
  static bool _hayQueCorrer(
    BuildContext context,
    EdgeInsets tapado,
    double alto,
  ) =>
      MediaQuery.textScalerOf(context).scale(1) > 1 ||
      alto / 2 - _medioAlto < tapado.top;

  /// En lo que queda libre: el detalle y el ícono solo si caben.
  Widget _enLoLibre(BuildContext context, EdgeInsets tapado) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = Theme.of(context).textTheme;
    final titulo = tema.titleMedium?.copyWith(color: paleta.texto);
    final detalle = tema.bodyMedium?.copyWith(color: paleta.textoSecundario);
    return Padding(
      padding: tapado,
      child: LayoutBuilder(
        builder: (context, c) {
          double altoDe(String texto, TextStyle? estilo) {
            final pintor = TextPainter(
              text: TextSpan(
                text: texto,
                style: DefaultTextStyle.of(context).style.merge(estilo),
              ),
              textAlign: TextAlign.center,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: c.maxWidth);
            final alto = pintor.height;
            pintor.dispose();
            return alto;
          }

          final conIconoAlto =
              altoDe(l10n.mapaNoDisponibleTitulo, titulo) +
              _icono +
              EspaciadoCampo.s;
          final conIcono = conIconoAlto <= c.maxHeight;
          final conDetalle =
              conIconoAlto +
                  EspaciadoCampo.xs +
                  altoDe(l10n.mapaNoDisponibleDetalle, detalle) <=
              c.maxHeight;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (conIcono) ...[
                    Icon(
                      Icons.map_outlined,
                      size: _icono,
                      color: paleta.textoSecundario,
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                  ],
                  Text(
                    l10n.mapaNoDisponibleTitulo,
                    textAlign: TextAlign.center,
                    style: titulo,
                  ),
                  if (conDetalle) ...[
                    const SizedBox(height: EspaciadoCampo.xs),
                    Text(
                      l10n.mapaNoDisponibleDetalle,
                      textAlign: TextAlign.center,
                      style: detalle,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// La tarjeta centrada de siempre; en un mapa chico (miniatura) el
  /// contenido se encoge en vez de desbordar.
  Widget _centrada(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: _ancho,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.map_outlined,
                  size: _icono,
                  color: paleta.textoSecundario,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  l10n.mapaNoDisponibleTitulo,
                  textAlign: TextAlign.center,
                  style: tema.titleMedium?.copyWith(color: paleta.texto),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tapado = AreaTapadaMapaCampo.de(context);
    return Semantics(
      container: true,
      label: '${l10n.mapaNoDisponibleTitulo}. ${l10n.mapaNoDisponibleDetalle}',
      child: ExcludeSemantics(
        child: ColoredBox(
          color: paleta.superficie,
          child: LayoutBuilder(
            builder: (context, c) =>
                tapado != null && _hayQueCorrer(context, tapado, c.maxHeight)
                ? _enLoLibre(context, tapado)
                : _centrada(context),
          ),
        ),
      ),
    );
  }
}
