import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/galeria_fotos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/imagen_terreno.dart';

/// Una foto para mostrar: la elegida en el celular o la del servidor.
typedef ImagenParaVer = ({Uint8List? bytes, String? url});

/// «Foto 2 de 5 del terreno: descripción», lo que lee el lector de pantalla.
String _etiquetaFoto(
  AppLocalizations l10n,
  int indice,
  int total,
  String? descripcion,
) => l10n.terrenosFotoSemantica(
  indice + 1,
  total,
  descripcion == null || descripcion.isEmpty
      ? ''
      : l10n.terrenosFotoDescripcionSufijo(descripcion),
);

/// Las fotos del terreno del servidor como fotos de la galería común.
List<FotoGaleriaCampo> fotosDeTerreno(
  AppLocalizations l10n,
  List<FotoTerreno> fotos,
) => [
  for (final (i, f) in fotos.indexed)
    FotoGaleriaCampo(
      imagen: (ajuste) => ImagenTerreno(url: f.url, fit: ajuste),
      miniatura: (ajuste) => ImagenTerreno(url: f.urlParaLista, fit: ajuste),
      descripcion: _etiquetaFoto(l10n, i, fotos.length, f.descripcion),
    ),
];

/// Las fotos del terreno en el mosaico común ([GaleriaFotosCampo]); un toque
/// abre el visor. Sin fotos no pinta nada.
class GaleriaTerreno extends StatelessWidget {
  const GaleriaTerreno({required this.fotos, this.aspecto, super.key});

  final List<FotoTerreno> fotos;
  final double? aspecto;

  @override
  Widget build(BuildContext context) => GaleriaFotosCampo(
    claveBase: 'visor-foto',
    aspecto: aspecto,
    fotos: fotosDeTerreno(AppLocalizations.of(context), fotos),
  );
}

/// Las fotos del terreno que el cliente subió, en mosaico, para que el operador
/// vea el estado antes de ofertar. Sin fotos lo dice, en vez de dejar un
/// hueco. Un toque abre la foto a pantalla completa.
class VisorFotosTerreno extends StatelessWidget {
  const VisorFotosTerreno({required this.fotos, this.aspecto, super.key});

  final List<FotoTerreno> fotos;
  final double? aspecto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.terrenosFotosDelTerreno, style: texto.titleMedium),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        if (fotos.isEmpty)
          Text(
            l10n.terrenosClienteSubioFotosDel,
            key: const Key('fotos-terreno-vacio'),
            style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
          )
        else
          GaleriaTerreno(fotos: fotos, aspecto: aspecto),
      ],
    );
  }
}

/// Abre las fotos (las elegidas en el celular o las del servidor) a pantalla
/// completa, con zoom y desplazamiento entre ellas.
void abrirVisorFotos(
  BuildContext context,
  List<ImagenParaVer> fotos,
  int inicial,
) {
  final l10n = AppLocalizations.of(context);
  abrirVisorFotosCampo(
    context,
    inicial: inicial,
    fotos: [
      for (final (i, f) in fotos.indexed)
        FotoGaleriaCampo(
          imagen: (ajuste) =>
              ImagenTerreno(bytes: f.bytes, url: f.url, fit: ajuste),
          descripcion: _etiquetaFoto(l10n, i, fotos.length, null),
        ),
    ],
  );
}
