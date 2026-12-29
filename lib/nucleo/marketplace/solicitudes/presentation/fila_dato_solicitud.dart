import 'package:flutter/material.dart';

import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_perfil_campo.dart';

/// Filas de datos de una solicitud sin caja: cada una con su ícono,
/// separadas por una línea fina. Un solo componente para las dos apps.
class ListaDatosSolicitud extends StatelessWidget {
  const ListaDatosSolicitud({required this.filas, super.key});

  final List<FilaDatoSolicitud> filas;

  @override
  Widget build(BuildContext context) {
    final borde = context.paleta.borde;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, f) in filas.indexed) ...[
          if (i > 0) Divider(height: 1, color: borde),
          f,
        ],
      ],
    );
  }
}

/// Una fila de dato de la solicitud: ícono, etiqueta y valor. Los datos
/// cortos van en una línea («Superficie … 40 ha»); los párrafos o con el
/// texto muy ampliado, la etiqueta arriba y el valor debajo. Se lee
/// «etiqueta: valor».
class FilaDatoSolicitud extends StatelessWidget {
  const FilaDatoSolicitud({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    this.largo = false,
    this.aviso = false,
    super.key,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;

  /// Un párrafo: va debajo de la etiqueta.
  final bool largo;

  /// Resalta el ícono como advertencia (acceso difícil).
  final bool aviso;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final apilada = largo || MediaQuery.textScalerOf(context).scale(10) > 13;
    final nombre = Text(etiqueta, style: EscalaPaginaCampo.secundario(context));
    final dato = Text(
      valor,
      textAlign: apilada ? TextAlign.start : TextAlign.end,
      style: apilada
          ? TipografiaCampo.cuerpo.copyWith(color: paleta.texto)
          : TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
    );
    return Semantics(
      container: true,
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
        child: Row(
          // En una línea, ícono, etiqueta y valor comparten el centro.
          crossAxisAlignment: apilada
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Icon(
              icono,
              size: 20,
              color: aviso ? paleta.alerta : paleta.textoSecundario,
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: apilada
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        nombre,
                        const SizedBox(height: EspaciadoCampo.xs / 2),
                        dato,
                      ],
                    )
                  // La etiqueta mide lo suyo (hasta el 60 %) y el valor
                  // ocupa el resto: su borde derecho es el mismo en todas.
                  : LayoutBuilder(
                      builder: (context, medidas) => Row(
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: medidas.maxWidth * 0.6,
                            ),
                            child: nombre,
                          ),
                          const SizedBox(width: EspaciadoCampo.m),
                          Expanded(child: dato),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
