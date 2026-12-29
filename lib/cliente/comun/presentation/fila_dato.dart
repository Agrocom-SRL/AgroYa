import 'package:flutter/material.dart';

import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// «Etiqueta … valor». Con el texto ampliado, o si [apilado] (un valor largo,
/// escrito por la persona), el valor va debajo, a todo el ancho.
class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {this.apilado = false, super.key});

  final String etiqueta;
  final String valor;
  final bool apilado;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final ampliado = apilado || MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final nombre = Text(
      etiqueta,
      style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
    );
    final dato = Text(
      valor,
      textAlign: ampliado ? TextAlign.start : TextAlign.end,
      style: texto.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    return MergeSemantics(
      child: ampliado
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [nombre, dato],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Una etiqueta larga se parte en vez de empujar el dato.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.6,
                  ),
                  child: nombre,
                ),
                const SizedBox(width: EspaciadoCampo.l),
                Expanded(child: dato),
              ],
            ),
    );
  }
}

/// Lista de [FilaDato] separadas por el mismo espacio.
class ListaDatos extends StatelessWidget {
  const ListaDatos(this.filas, {super.key});

  final List<FilaDato> filas;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < filas.length; i++) ...[
        if (i > 0) const SizedBox(height: EspaciadoCampo.m),
        filas[i],
      ],
    ],
  );
}

/// Título de una sección dentro de una pantalla.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.titulo, {super.key});

  final String titulo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: EspaciadoCampo.xxl,
      bottom: EspaciadoCampo.m,
    ),
    child: Semantics(
      header: true,
      child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
