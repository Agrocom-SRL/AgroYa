import 'package:chat_bubbles/chat_bubbles.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Burbuja de texto del chat, sobre `BubbleNormal` de `chat_bubbles` (MIT)
/// estilada con la paleta: lo propio a la derecha en `acento` y lo de la otra
/// parte a la izquierda en `superficie`. Se lee en los tres modos visuales.
///
/// El paquete no dibuja bordes: la burbuja ajena se arma aquí con el borde de
/// 1 px de la paleta (como la de foto), igual en las dos apps. [hora] va en
/// mono dentro de la burbuja.
class BurbujaTextoChatCampo extends StatelessWidget {
  const BurbujaTextoChatCampo({
    required this.texto,
    required this.propio,
    required this.hora,
    required this.etiquetaSemantica,
    this.pendiente = false,
    super.key,
  });

  final String texto;
  final bool propio;

  /// El mensaje aún viaja al servidor: se ve atenuado con «Enviando…» en
  /// lugar de la hora y se anuncia como región viva.
  final bool pendiente;

  /// «10:32», ya formateada.
  final String hora;

  /// Lo que anuncia el lector de pantalla: «Tú, 10:32: …».
  final String etiquetaSemantica;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final color = propio ? paleta.sobreAcento : paleta.texto;
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.rapida);
    return Semantics(
      container: true,
      liveRegion: pendiente,
      label: etiquetaSemantica,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: pendiente ? 0.6 : 1,
        duration: duracion,
        child: propio
            ? _burbujaPropia(context, color)
            : _burbujaAjena(context, color),
      ),
    );
  }

  Widget _burbujaPropia(BuildContext context, Color color) {
    final paleta = context.paleta;
    return BubbleNormal(
      text: texto,
      isSender: true,
      color: paleta.acento,
      tail: true,
      bubbleRadius: RadioCampo.cuadro,
      timestamp: pendiente
          ? AppLocalizations.of(context).componentesEnviando
          : hora,
      textStyle: TipografiaCampo.cuerpo.copyWith(color: color),
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.8,
      ),
    );
  }

  Widget _burbujaAjena(BuildContext context, Color color) {
    final paleta = context.paleta;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.m,
          vertical: EspaciadoCampo.xs,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.m,
          vertical: EspaciadoCampo.s,
        ),
        decoration: BoxDecoration(
          color: paleta.superficie,
          border: Border.all(color: paleta.bordeTarjeta),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(RadioCampo.cuadro),
            topRight: Radius.circular(RadioCampo.cuadro),
            bottomRight: Radius.circular(RadioCampo.cuadro),
            bottomLeft: Radius.circular(RadioCampo.xs),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                texto,
                style: TipografiaCampo.cuerpo.copyWith(color: color),
              ),
            ),
            Text(
              hora,
              style: TipografiaCampo.cifraSecundaria.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Burbuja con foto, de [ancho] fijo (200). `chat_bubbles` limita su burbuja
/// de imagen a la mitad de la pantalla, que en un teléfono chico baja de 200;
/// por eso este componente la completa: mismo borde y cola que la burbuja de
/// texto, la foto recortada y la hora sobre un velo grafito.
class BurbujaFotoChatCampo extends StatelessWidget {
  const BurbujaFotoChatCampo({
    required this.foto,
    required this.propio,
    required this.hora,
    required this.etiquetaSemantica,
    this.pie,
    this.alAbrir,
    super.key,
  });

  /// La foto ya resuelta (descargada con la sesión, o un recurso).
  final Widget foto;
  final bool propio;
  final String hora;
  final String etiquetaSemantica;

  /// Texto opcional que acompaña la foto (hasta 280 caracteres).
  final String? pie;
  final VoidCallback? alAbrir;

  /// Ancho de la burbuja con foto (sistema visual, pantalla 11).
  static const double ancho = 200;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    const radio = Radius.circular(RadioCampo.tarjetaCompacta);
    const esquina = Radius.circular(RadioCampo.xs);
    final color = propio ? paleta.sobreAcento : paleta.texto;
    return Align(
      alignment: propio ? Alignment.centerRight : Alignment.centerLeft,
      child: Semantics(
        container: true,
        image: true,
        button: alAbrir != null,
        label: etiquetaSemantica,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: alAbrir,
          child: Container(
            width: ancho,
            padding: const EdgeInsets.all(EspaciadoCampo.xs),
            decoration: BoxDecoration(
              color: propio ? paleta.acento : paleta.superficie,
              border: propio ? null : Border.all(color: paleta.bordeTarjeta),
              borderRadius: BorderRadius.only(
                topLeft: radio,
                topRight: radio,
                bottomLeft: propio ? radio : esquina,
                bottomRight: propio ? esquina : radio,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(RadioCampo.chip),
                  child: Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: ancho * 0.75,
                        child: foto,
                      ),
                      Positioned(
                        right: EspaciadoCampo.s,
                        bottom: EspaciadoCampo.s,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: paleta.grafito.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(RadioCampo.xs),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: EspaciadoCampo.xs + 2,
                              vertical: 2,
                            ),
                            child: Text(
                              hora,
                              style: TipografiaCampo.datoMono.copyWith(
                                color: paleta.sobreGrafito,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (pie != null && pie!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      EspaciadoCampo.xs,
                      EspaciadoCampo.s,
                      EspaciadoCampo.xs,
                      EspaciadoCampo.xs,
                    ),
                    child: Text(
                      pie!,
                      style: TipografiaCampo.cuerpoSecundario.copyWith(
                        color: color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Evento del sistema entre los mensajes («La solicitud quedó adjudicada»),
/// en una píldora `acentoContenedor` centrada. No es de ninguna de las dos
/// partes: no lleva cola ni hora y se anuncia como estado.
class EventoSistemaChatCampo extends StatelessWidget {
  const EventoSistemaChatCampo({required this.texto, super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Center(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: texto,
        excludeSemantics: true,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.85,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.m,
            vertical: EspaciadoCampo.s,
          ),
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            borderRadius: BorderRadius.circular(RadioCampo.capsula),
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TipografiaCampo.etiqueta.copyWith(
              color: paleta.sobreAcentoContenedor,
            ),
          ),
        ),
      ),
    );
  }
}
