import 'package:flutter/material.dart';

import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// El esqueleto del detalle de una solicitud, igual en las dos apps: el mapa
/// del lote (o la foto del cultivo) a sangre, la hoja que sube encima con las
/// esquinas altas redondeadas y el [cuerpo] de cada app, los controles
/// flotantes arriba ([volver] a la izquierda, [ampliar] a la derecha) y,
/// anclada abajo, la [barra] de acciones propia de cada app.
class DetalleSolicitudConMapa extends StatelessWidget {
  const DetalleSolicitudConMapa({
    required this.heroe,
    required this.altoHeroe,
    required this.cuerpo,
    required this.margen,
    required this.volver,
    this.ampliar,
    this.alTocarHeroe,
    this.margenControles = EspaciadoCampo.m,
    this.rellenoInferior = EspaciadoCampo.xl,
    this.anchoMaximo,
    this.barra,
    this.claveDesplazable,
    super.key,
  });

  /// El mapa del lote (o la imagen) que va a sangre.
  final Widget heroe;
  final double altoHeroe;

  /// Lo propio de cada app, en columna dentro de la hoja.
  final List<Widget> cuerpo;

  /// Margen lateral de la hoja.
  final double margen;

  final Widget volver;
  final Widget? ampliar;

  /// Si se da, todo el mapa visible se toca (por ejemplo, para abrirlo a
  /// pantalla completa); el lector de pantalla usa [ampliar].
  final VoidCallback? alTocarHeroe;

  final double margenControles;
  final double rellenoInferior;

  /// Ancho máximo del contenido en pantallas anchas; sin límite si es nulo.
  final double? anchoMaximo;

  /// Las acciones ancladas abajo.
  final Widget? barra;

  final Key? claveDesplazable;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    Widget lista = ListView(
      key: claveDesplazable,
      padding: EdgeInsets.only(bottom: rellenoInferior),
      children: [
        Stack(
          children: [
            SizedBox(height: altoHeroe, width: double.infinity, child: heroe),
            if (alTocarHeroe != null)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                height: altoHeroe - RadioCampo.hoja,
                child: ExcludeSemantics(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: const ValueKey('detalle-mapa-tocar'),
                      onTap: alTocarHeroe,
                    ),
                  ),
                ),
              ),
            // La hoja sube sobre el mapa con las esquinas altas redondeadas.
            Padding(
              padding: EdgeInsets.only(top: altoHeroe - RadioCampo.hoja),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: paleta.fondo,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(RadioCampo.hoja),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    margen,
                    EspaciadoCampo.xl,
                    margen,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cuerpo,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(margenControles),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [volver, const Spacer(), ?ampliar],
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final ancho = anchoMaximo;
    if (ancho != null) {
      lista = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: ancho),
          child: lista,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: lista),
        ?barra,
      ],
    );
  }
}
