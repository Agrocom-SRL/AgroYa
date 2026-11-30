import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'contador_campo.dart';

/// Molécula «acceso rápido»: superficie (radio 18, 64 de alto como mínimo)
/// con una casilla de ícono de 36 sobre `acentoContenedor` y la etiqueta
/// 14/700 — en fila o, con [apilado], la etiqueta debajo del ícono — y, si hay algo esperando, un [ContadorCampo] en la
/// esquina superior derecha. Navega a un destino que ya existe en otro
/// sitio (una pestaña o una página): no lo duplica.
class AccesoRapidoCampo extends StatelessWidget {
  const AccesoRapidoCampo({
    required this.icono,
    required this.etiqueta,
    required this.onTap,
    this.contador = 0,
    this.apilado = false,
    super.key,
  });

  /// La etiqueta va bajo el ícono en vez de a su lado: para casillas
  /// angostas (dos por fila en un teléfono, menos de [anchoEnFila]), así no
  /// se cortan palabras. Lo decide quien arma la rejilla.
  final bool apilado;

  final IconData icono;
  final String etiqueta;
  final VoidCallback? onTap;

  /// Cuántas cosas esperan en ese destino; con 0 no hay contador.
  final int contador;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 36;

  /// Ancho de casilla desde el que ícono y etiqueta caben en fila.
  static const double anchoEnFila = 220;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    return Semantics(
      button: true,
      label: contador > 0 ? '$etiqueta, $contador' : etiqueta,
      excludeSemantics: true,
      child: Material(
        color: paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.borde),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ObjetivoTactilCampo.minimo + EspaciadoCampo.l,
                ),
                child: Builder(
                  builder: (context) {
                    final casilla = Container(
                      width: ladoIcono,
                      height: ladoIcono,
                      decoration: BoxDecoration(
                        color: paleta.acentoContenedor,
                        borderRadius: BorderRadius.circular(RadioCampo.chip),
                      ),
                      child: Icon(
                        icono,
                        size: 20,
                        color: paleta.sobreAcentoContenedor,
                      ),
                    );
                    final texto = Text(
                      etiqueta,
                      style: TipografiaCampo.etiquetaCampo.copyWith(
                        color: paleta.texto,
                      ),
                    );
                    if (apilado) {
                      return Padding(
                        padding: const EdgeInsets.all(EspaciadoCampo.m),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            casilla,
                            const SizedBox(height: EspaciadoCampo.s),
                            texto,
                          ],
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EspaciadoCampo.m,
                        EspaciadoCampo.m,
                        EspaciadoCampo.xl,
                        EspaciadoCampo.m,
                      ),
                      child: Row(
                        children: [
                          casilla,
                          const SizedBox(width: EspaciadoCampo.rejilla),
                          Expanded(child: texto),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (contador > 0)
                Positioned(
                  top: EspaciadoCampo.xs + 2,
                  right: EspaciadoCampo.xs + 2,
                  child: ContadorCampo(
                    key: const ValueKey('acceso-contador'),
                    valor: contador,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
