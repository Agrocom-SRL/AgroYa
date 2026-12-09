import 'package:flutter/material.dart';

import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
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
    final oferta = alerta.oferta;
    final datos = alerta.aviso.datos;
    final precio = oferta?.precioHa ?? datos?.precioPorHectarea;
    final titulo = oferta == null
        ? alerta.aviso.titulo
        : oferta.aceptaPropuesta
        ? l10n.clienteAlarmaTituloAcepta(oferta.proveedor.nombre)
        : l10n.clienteAlarmaTituloOferta(oferta.proveedor.nombre);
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
                  child: LayoutBuilder(
                    builder: (context, caja) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: caja.maxHeight),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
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
                                titulo,
                                textAlign: TextAlign.center,
                                style: TipografiaCampo.tituloSeccion.copyWith(
                                  color: paleta.texto,
                                ),
                              ),
                            ),
                            if (precio != null) ...[
                              const SizedBox(height: EspaciadoCampo.l),
                              CifraCampo(
                                key: const ValueKey('alarma-precio'),
                                prefijo: 'Bs',
                                valor: FormatoMarketplace.bsNumero(precio),
                                unidad: l10n.ofertasPorHa,
                                unidadPegada: true,
                                estilo: TipografiaCampo.cifraHeroe,
                              ),
                            ],
                            if (datos?.cultivo != null) ...[
                              const SizedBox(height: EspaciadoCampo.s),
                              Text(
                                datos!.cultivo!,
                                key: const ValueKey('alarma-cultivo'),
                                textAlign: TextAlign.center,
                                style: TipografiaCampo.ayuda.copyWith(
                                  color: paleta.textoSecundario,
                                ),
                              ),
                            ],
                            const SizedBox(height: EspaciadoCampo.l),
                            Text(
                              l10n.clienteAlarmaSubtitulo,
                              textAlign: TextAlign.center,
                              style: TipografiaCampo.tituloPagina.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            ),
                          ],
                        ),
                      ),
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
