import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';

/// Qué eligió el operador en la alarma.
enum RespuestaAlarma { ver, ahoraNo }

/// La alarma de pantalla completa dentro de la app (como las de InDrive o
/// Yango): lo que el operador ve antes de ofertar (cultivo, hectáreas, dónde,
/// cuándo, el precio que propone el cliente y la insignia «Urgente» si el
/// servidor la marca) con dos salidas: «Ver solicitud» y «Ahora no». Con
/// varias solicitudes dice cuántas y lleva a la lista; con una adjudicación
/// muestra el aviso del servidor. Una sola acción principal, objetivos de 56
/// o más y sin animación: no hay movimiento que reducir.
class AlarmaPantalla extends StatelessWidget {
  const AlarmaPantalla({
    required this.alerta,
    required this.alResponder,
    super.key,
  });

  final AlertaVivo alerta;
  final ValueChanged<RespuestaAlarma> alResponder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final (titulo, cuerpo, principal) = switch (alerta) {
      AlertaSolicitudes(solicitudes: final s) when s.length == 1 => (
        l10n.alarmaTituloUna,
        _DetalleSolicitud(solicitud: s.first),
        l10n.alarmaVerSolicitud,
      ),
      AlertaSolicitudes(solicitudes: final s) => (
        l10n.alarmaTituloVarias(s.length),
        _ResumenVarias(solicitudes: s),
        l10n.alarmaVerSolicitudes,
      ),
      AlertaAviso(aviso: final a) => (
        l10n.alarmaTituloAdjudicada,
        Text(
          a.titulo,
          style: TipografiaCampo.valorDestacado.copyWith(color: paleta.texto),
        ),
        l10n.alarmaVerTrabajo,
      ),
    };
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: SafeArea(
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label: l10n.alarmaSemantica,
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
                        _IconoAlarma(
                          color: paleta.ambar,
                          sobre: paleta.sobreAmbar,
                        ),
                        const SizedBox(height: EspaciadoCampo.xl),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            titulo,
                            style: TipografiaCampo.tituloPantalla.copyWith(
                              color: paleta.texto,
                            ),
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.l),
                        cuerpo,
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                BotonPrimarioCampo(
                  texto: principal,
                  anchoCompleto: true,
                  onPressed: () => alResponder(RespuestaAlarma.ver),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                BotonSecundarioCampo(
                  texto: l10n.alarmaAhoraNo,
                  anchoCompleto: true,
                  onPressed: () => alResponder(RespuestaAlarma.ahoraNo),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconoAlarma extends StatelessWidget {
  const _IconoAlarma({required this.color, required this.sobre});

  final Color color;
  final Color sobre;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(Icons.notifications_active_rounded, size: 36, color: sobre),
    ),
  );
}

/// Lo que el operador necesita para decidir si ofrece, tal como lo entrega el
/// servidor.
class _DetalleSolicitud extends StatelessWidget {
  const _DetalleSolicitud({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final desde = s.ventanaDesde;
    final hasta = s.ventanaHasta;
    final cuando = desde == null
        ? null
        : hasta == null
        ? FormatoMarketplace.fechaCorta(desde)
        : l10n.alarmaVentana(
            FormatoMarketplace.fechaCorta(desde),
            FormatoMarketplace.fechaCorta(hasta),
          );
    final lineas = <String>[
      ?s.cultivo,
      ?s.lugar,
      ?cuando,
      l10n.alarmaPrecioPorHa(FormatoMarketplace.bs(s.precioHaPropuesto)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.urgente) ...[
          ChipEstadoMarketplace(
            key: const ValueKey('alarma-urgente'),
            etiqueta: l10n.operadorMercadoUrgente,
            tono: TonoEstado.alerta,
            icono: Icons.priority_high_rounded,
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        Text(
          FormatoMarketplace.hectareas(s.hectareas),
          style: TipografiaCampo.valorDestacado.copyWith(color: paleta.texto),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        for (final linea in lineas)
          Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
            child: Text(
              linea,
              style: TipografiaCampo.tituloPagina.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
      ],
    );
  }
}

class _ResumenVarias extends StatelessWidget {
  const _ResumenVarias({required this.solicitudes});

  final List<SolicitudAbierta> solicitudes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final hayUrgente = solicitudes.any((s) => s.urgente);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hayUrgente) ...[
          ChipEstadoMarketplace(
            key: const ValueKey('alarma-urgente'),
            etiqueta: l10n.operadorMercadoUrgente,
            tono: TonoEstado.alerta,
            icono: Icons.priority_high_rounded,
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        Text(
          l10n.alarmaSubtituloVarias,
          style: TipografiaCampo.tituloPagina.copyWith(
            color: paleta.textoSecundario,
          ),
        ),
      ],
    );
  }
}
