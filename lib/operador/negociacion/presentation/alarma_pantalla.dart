import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/sobre_foto_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';

/// Qué eligió el operador en la alarma.
enum RespuestaAlarma { ver, ahoraNo }

/// La alerta de pantalla completa dentro de la app: imagen a sangre (la
/// primera foto del terreno si la solicitud la trae; si no, la imagen del
/// cultivo), cifras grandes para decidir (hectáreas, cultivo, precio que
/// propone el cliente, fecha deseada), dónde queda y la insignia «Urgente».
/// Nunca muestra datos del cliente. Una acción principal («Ver solicitud»,
/// 56 dp o más) y una secundaria de texto («Ahora no») en la zona del pulgar.
/// Con varias solicitudes dice cuántas y lleva a la lista; con una
/// adjudicación muestra el aviso del servidor. Entra con un fundido corto que
/// respeta «reducir movimiento».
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
          style: TipografiaCampo.valorDestacado.copyWith(
            color: SobreFotoCampo.texto,
          ),
        ),
        l10n.alarmaVerTrabajo,
      ),
    };
    final solicitud = switch (alerta) {
      AlertaSolicitudes(solicitudes: final s) => s.first,
      AlertaAviso() => null,
    };
    final urgente = switch (alerta) {
      AlertaSolicitudes(solicitudes: final s) => s.any((x) => x.urgente),
      AlertaAviso() => false,
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF050A06),
        body: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label: l10n.alarmaSemantica,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _ImagenSolicitud(solicitud: solicitud),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: SobreFotoCampo.veloSuperior,
                    stops: [0, 0.18, 0.3],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00050A06),
                      Color(0xBF050A06),
                      Color(0xE6050A06),
                    ],
                    stops: [0.2, 0.55, 1],
                  ),
                ),
              ),
              _Entrada(
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, caja) => SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                              EspaciadoCampo.xl,
                              EspaciadoCampo.xl,
                              EspaciadoCampo.xl,
                              EspaciadoCampo.l,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight:
                                    caja.maxHeight - EspaciadoCampo.xl * 2,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (urgente) ...[
                                    _Insignia(
                                      solicitud: solicitud,
                                      color: paleta.ambar,
                                      sobre: paleta.sobreAmbar,
                                    ),
                                    const SizedBox(height: EspaciadoCampo.m),
                                  ],
                                  Semantics(
                                    header: true,
                                    liveRegion: true,
                                    child: Text(
                                      titulo,
                                      style: TipografiaCampo.tituloPantalla
                                          .copyWith(
                                            color: SobreFotoCampo.texto,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: EspaciadoCampo.l),
                                  cuerpo,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          EspaciadoCampo.xl,
                          0,
                          EspaciadoCampo.xl,
                          EspaciadoCampo.l + context.insetInferior,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BotonPrimarioCampo(
                              texto: principal,
                              anchoCompleto: true,
                              onPressed: () => alResponder(RespuestaAlarma.ver),
                            ),
                            const SizedBox(height: EspaciadoCampo.s),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: SobreFotoCampo.texto,
                                minimumSize: const Size.fromHeight(
                                  ObjetivoTactilCampo.guantes,
                                ),
                                textStyle: TipografiaCampo.botonPrincipal,
                              ),
                              onPressed: () =>
                                  alResponder(RespuestaAlarma.ahoraNo),
                              child: Text(l10n.alarmaAhoraNo),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fundido y subida corta al aparecer; sin movimiento con «reducir
/// movimiento» (la opacidad también queda instantánea: es una alerta).
class _Entrada extends StatelessWidget {
  const _Entrada({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
    curve: Curves.easeOut,
    builder: (context, t, hijo) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: hijo),
    ),
    child: child,
  );
}

/// La imagen a sangre: la primera foto del terreno (URL firmada, sin token) y,
/// si no hay o no carga, la imagen del cultivo, que es solo decoración.
class _ImagenSolicitud extends StatelessWidget {
  const _ImagenSolicitud({required this.solicitud});

  final SolicitudAbierta? solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cultivo = Image.asset(
      ImagenesCampo.deCultivo(solicitud?.cultivo ?? ''),
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    final fotos = solicitud?.terreno?.fotos ?? const [];
    final url = fotos.isEmpty
        ? null
        : (fotos.first.urlMedia ?? fotos.first.url);
    return Semantics(
      image: true,
      label: url == null
          ? l10n.alarmaImagenCultivoSemantica
          : l10n.alarmaFotoSemantica,
      child: ExcludeSemantics(
        child: url == null
            ? cultivo
            : Image.network(
                url,
                key: const ValueKey('alarma-foto-terreno'),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => cultivo,
              ),
      ),
    );
  }
}

class _Insignia extends StatelessWidget {
  const _Insignia({
    required this.solicitud,
    required this.color,
    required this.sobre,
  });

  final SolicitudAbierta? solicitud;
  final Color color;
  final Color sobre;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dias = solicitud?.diasParaLaFecha;
    final texto = dias == null
        ? l10n.operadorMercadoUrgente
        : dias == 1
        ? l10n.alarmaUrgenteUnDia
        : l10n.alarmaUrgenteDias(dias);
    return Container(
      key: const ValueKey('alarma-urgente'),
      padding: const EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.m,
        vertical: EspaciadoCampo.s,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.priority_high_rounded, color: sobre, size: 24),
          ),
          const SizedBox(width: EspaciadoCampo.s),
          Flexible(
            child: Text(
              texto,
              style: TipografiaCampo.botonPrincipal.copyWith(color: sobre),
            ),
          ),
        ],
      ),
    );
  }
}

/// Las cifras para decidir si ofrece, tal como las entrega el servidor. Sin
/// datos del cliente.
class _DetalleSolicitud extends StatelessWidget {
  const _DetalleSolicitud({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
    final queEs = [?s.cultivo, ?s.tipoAplicacion].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (queEs.isNotEmpty)
          Text(
            queEs,
            style: TipografiaCampo.tituloPagina.copyWith(
              color: SobreFotoCampo.textoSecundario,
            ),
          ),
        const SizedBox(height: EspaciadoCampo.m),
        Wrap(
          spacing: EspaciadoCampo.xl,
          runSpacing: EspaciadoCampo.m,
          children: [
            _Cifra(
              etiqueta: l10n.alarmaEtiquetaHectareas,
              valor: FormatoMarketplace.hectareas(s.hectareas),
            ),
            _Cifra(
              etiqueta: l10n.alarmaEtiquetaPrecio,
              valor: l10n.alarmaPrecioPorHa(
                FormatoMarketplace.bs(s.precioHaPropuesto),
              ),
            ),
            if (cuando != null)
              _Cifra(etiqueta: l10n.alarmaEtiquetaFecha, valor: cuando),
          ],
        ),
        if (s.lugar != null || s.enOtroDepartamento) ...[
          const SizedBox(height: EspaciadoCampo.l),
          if (s.lugar != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.place_rounded,
                    color: SobreFotoCampo.texto,
                    size: 28,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Text(
                    s.lugar!,
                    style: TipografiaCampo.tituloPagina.copyWith(
                      color: SobreFotoCampo.texto,
                    ),
                  ),
                ),
              ],
            ),
          if (s.enOtroDepartamento) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.operadorMercadoOtroDepartamento,
              key: const ValueKey('alarma-otro-departamento'),
              style: TipografiaCampo.etiqueta.copyWith(
                color: SobreFotoCampo.textoSecundario,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          etiqueta,
          style: TipografiaCampo.etiqueta.copyWith(
            color: SobreFotoCampo.textoSecundario,
          ),
        ),
        Text(
          valor,
          style: TipografiaCampo.valorDestacado.copyWith(
            color: SobreFotoCampo.texto,
          ),
        ),
      ],
    ),
  );
}

class _ResumenVarias extends StatelessWidget {
  const _ResumenVarias({required this.solicitudes});

  final List<SolicitudAbierta> solicitudes;

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).alarmaSubtituloVarias,
    style: TipografiaCampo.tituloPagina.copyWith(
      color: SobreFotoCampo.textoSecundario,
    ),
  );
}
