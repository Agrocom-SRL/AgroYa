import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «cabecera verde»: banda en el color de cabecera de la paleta
/// (green-900 en el cliente) con el radio de 32 solo abajo, el [titulo]
/// 24/800 y, a su derecha, un [detalle] en mono 13 («4 · 528 ha»). Debajo
/// puede llevar un [pie] (un segmentado, una búsqueda).
///
/// Con [bajoBarraEstado] pinta bajo la hora y la batería y se ocupa del
/// margen superior del sistema. Con el texto ampliado el detalle baja de
/// línea en vez de cortarse.
class CabeceraVerdeCampo extends StatelessWidget {
  const CabeceraVerdeCampo({
    required this.titulo,
    this.detalle,
    this.detalleSemantico,
    this.pie,
    this.bajoBarraEstado = true,
    super.key,
  });

  final String titulo;

  /// Cifra corta junto al título, en mono.
  final String? detalle;

  /// Lo que lee el lector de pantalla en vez de [detalle] («4 propiedades,
  /// 528 ha en total»); sin él, lee [detalle] tal cual.
  final String? detalleSemantico;

  /// Contenido bajo el título, dentro de la banda.
  final Widget? pie;

  /// Suma el margen de la barra de estado arriba.
  final bool bajoBarraEstado;

  /// Radio de las esquinas inferiores.
  static const double radio = RadioCampo.hoja;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final arriba = bajoBarraEstado ? MediaQuery.paddingOf(context).top : 0.0;
    return Container(
      decoration: BoxDecoration(
        color: paleta.cabecera,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(radio),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.margenCliente,
        arriba + EspaciadoCampo.l,
        EspaciadoCampo.margenCliente,
        EspaciadoCampo.margenCliente,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.xs,
            children: [
              Semantics(
                header: true,
                child: Text(
                  titulo,
                  style: TipografiaCampo.saludo.copyWith(
                    color: paleta.sobreCabecera,
                  ),
                ),
              ),
              if (detalle != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Semantics(
                    label: detalleSemantico ?? detalle,
                    excludeSemantics: true,
                    child: Text(
                      detalle!,
                      style: TipografiaCampo.cifraSecundaria.copyWith(
                        color: paleta.sobreCabeceraSecundario,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (pie != null) ...[
            const SizedBox(height: EspaciadoCampo.m + 2),
            pie!,
          ],
        ],
      ),
    );
  }
}
