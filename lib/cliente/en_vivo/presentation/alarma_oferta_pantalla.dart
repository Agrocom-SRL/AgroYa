import 'package:flutter/material.dart';

import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Qué eligió el cliente en la alarma.
enum RespuestaAlarmaCliente { ver, ahoraNo }

/// La alarma de pantalla completa dentro de la app cuando un operador acepta
/// la solicitud: el aviso del servidor (su texto, sin nada que la app
/// agregue sobre el operador, que sigue anónimo hasta adjudicar) y dos
/// salidas, «Ver oferta» (la principal) y «Ahora no». Sin animación: no hay
/// movimiento que reducir.
class AlarmaOfertaPantalla extends StatelessWidget {
  const AlarmaOfertaPantalla({
    required this.alerta,
    required this.alResponder,
    super.key,
  });

  final AlertaCliente alerta;
  final ValueChanged<RespuestaAlarmaCliente> alResponder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: SafeArea(
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label: l10n.clienteAlarmaSemantica,
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: EspaciadoCampo.xl),
                        ExcludeSemantics(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: paleta.acento,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.handshake_rounded,
                              size: 36,
                              color: paleta.sobreAcento,
                            ),
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.xl),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            alerta.aviso.titulo,
                            style: TipografiaCampo.tituloPantalla.copyWith(
                              color: paleta.texto,
                            ),
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.m),
                        Text(
                          l10n.clienteAlarmaSubtitulo,
                          style: TipografiaCampo.tituloPagina.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                BotonPrimarioCampo(
                  key: const ValueKey('alarma-ver-oferta'),
                  texto: l10n.clienteAlarmaVerOferta,
                  anchoCompleto: true,
                  onPressed: () => alResponder(RespuestaAlarmaCliente.ver),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                BotonSecundarioCampo(
                  key: const ValueKey('alarma-ahora-no'),
                  texto: l10n.clienteAlarmaAhoraNo,
                  anchoCompleto: true,
                  onPressed: () => alResponder(RespuestaAlarmaCliente.ahoraNo),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
