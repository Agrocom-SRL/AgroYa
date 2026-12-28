import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import 'aviso_marketplace.dart';

/// El pie del chat, igual en las dos apps: el aviso de un envío que falló, y
/// el campo en píldora con adjuntar foto y enviar; con el servicio cerrado,
/// solo lectura. Enviar queda apagado mientras no haya texto o haya un envío
/// en curso. Respeta la barra del sistema (`SafeArea`) y el teclado lo sube
/// el `Scaffold` de la pantalla.
class RedactorChatCampo extends StatelessWidget {
  const RedactorChatCampo({
    required this.campo,
    required this.enviando,
    required this.alEnviar,
    required this.alAdjuntar,
    this.soloLectura = false,
    this.aviso,
    this.cerradoPorBloqueo = false,
    this.alDesbloquear,
    this.alReclamar,
    this.margen = EspaciadoCampo.l,
    super.key,
  });

  final TextEditingController campo;
  final bool enviando;
  final bool soloLectura;

  /// Texto del último envío fallido, si lo hay.
  final String? aviso;

  /// El chat se cerró por un bloqueo entre las partes: dice «Este chat está
  /// cerrado» sin decir quién lo cerró.
  final bool cerradoPorBloqueo;

  /// Con él (el bloqueo es mío) el aviso de cierre ofrece «Desbloquear».
  final VoidCallback? alDesbloquear;

  /// Con el chat de solo lectura, «Reclamar a soporte»: envía la
  /// conversación como prueba. `null` si el servidor no lo permite.
  final VoidCallback? alReclamar;
  final VoidCallback alEnviar;
  final VoidCallback alAdjuntar;
  final double margen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    if (soloLectura) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.all(margen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AvisoMarketplace(
                key: const ValueKey('chat-solo-lectura'),
                icono: Icons.lock_outline_rounded,
                mensaje: cerradoPorBloqueo
                    ? l10n.moderacionChatCerrado
                    : alReclamar == null
                    ? l10n.chatCerradoAvisoSinReclamo
                    : l10n.chatCerradoAviso,
              ),
              if (alReclamar != null) ...[
                const SizedBox(height: EspaciadoCampo.s),
                BotonSecundarioCampo(
                  key: const ValueKey('chat-reclamar'),
                  texto: l10n.chatReclamarSoporte,
                  icono: Icons.flag_outlined,
                  anchoCompleto: true,
                  onPressed: alReclamar,
                ),
              ],
              if (alDesbloquear != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const ValueKey('chat-desbloquear'),
                    onPressed: alDesbloquear,
                    child: Text(l10n.moderacionDesbloquear),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    // 48 en el cliente, 56 en el modo campo del operador.
    final alto = context.temaCampo.flavor == Flavor.operador
        ? ObjetivoTactilCampo.guantes
        : ObjetivoTactilCampo.minimo;
    final objetivo = BoxConstraints(minWidth: alto, minHeight: alto);
    // El tema trae bordes de subrayado por estado (`enabledBorder`, ...) que
    // pesan más que `border`: la píldora los fija todos.
    OutlineInputBorder pildora(Color color, double ancho) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(RadioCampo.capsula),
      borderSide: BorderSide(color: color, width: ancho),
    );
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          margen,
          EspaciadoCampo.s,
          margen,
          EspaciadoCampo.s,
        ),
        decoration: BoxDecoration(
          color: paleta.superficie,
          border: Border(top: BorderSide(color: paleta.borde)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (aviso != null)
              Padding(
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    aviso!,
                    key: const ValueKey('chat-fallo'),
                    style: TipografiaCampo.cuerpoSecundario.copyWith(
                      color: paleta.error,
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  key: const ValueKey('chat-adjuntar'),
                  tooltip: l10n.chatAdjuntar,
                  constraints: objetivo,
                  onPressed: enviando ? null : alAdjuntar,
                  icon: const Icon(Icons.add_a_photo_outlined),
                ),
                Expanded(
                  child: TextField(
                    key: const ValueKey('chat-campo'),
                    controller: campo,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.chatEscribe,
                      hintMaxLines: 1,
                      counterText: '',
                      filled: true,
                      fillColor: paleta.fondo,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: EspaciadoCampo.l,
                        vertical: EspaciadoCampo.m,
                      ),
                      border: pildora(paleta.bordeFuerte, 1),
                      enabledBorder: pildora(paleta.bordeFuerte, 1),
                      focusedBorder: pildora(paleta.acentoTexto, 2),
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: campo,
                  builder: (context, valor, _) {
                    final hayTexto = valor.text.trim().isNotEmpty;
                    return Semantics(
                      button: true,
                      label: enviando
                          ? l10n.chatEnviando
                          : l10n.chatEnviarSemantica,
                      excludeSemantics: true,
                      child: IconButton.filled(
                        key: const ValueKey('chat-enviar'),
                        tooltip: l10n.chatEnviar,
                        constraints: objetivo,
                        onPressed: enviando || !hayTexto ? null : alEnviar,
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
