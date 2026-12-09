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
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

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
    this.proveedorDeFoto,
    super.key,
  });

  /// Solo para pruebas: cómo se pide la foto de portada.
  @visibleForTesting
  final ImageProvider Function(String url)? proveedorDeFoto;

  final AlertaVivo alerta;
  final ValueChanged<RespuestaAlarma> alResponder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    // Con texto grande (más de 130 %) el espacio no alcanza para todo: abajo
    // queda fija solo la acción principal y «Ahora no» pasa al final de la
    // zona que se desplaza; el título y la insignia se limitan a 150 %.
    final grande = MediaQuery.textScalerOf(context).scale(100) > 130;
    final ahoraNo = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: SobreFotoCampo.texto,
        minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
        textStyle: TipografiaCampo.botonPrincipal,
      ),
      onPressed: () => alResponder(RespuestaAlarma.ahoraNo),
      child: Text(l10n.alarmaAhoraNo),
    );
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
              _ImagenSolicitud(
                solicitud: solicitud,
                proveedorDeFoto: proveedorDeFoto,
              ),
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
                        child: _ZonaDatos(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (urgente) ...[
                                MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.5,
                                  child: _Insignia(
                                    solicitud: solicitud,
                                    color: paleta.ambar,
                                    sobre: paleta.sobreAmbar,
                                  ),
                                ),
                                const SizedBox(height: EspaciadoCampo.m),
                              ],
                              Semantics(
                                header: true,
                                liveRegion: true,
                                child: MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.5,
                                  child: Text(
                                    titulo,
                                    style: TipografiaCampo.tituloPantalla
                                        .copyWith(color: SobreFotoCampo.texto),
                                  ),
                                ),
                              ),
                              const SizedBox(height: EspaciadoCampo.l),
                              cuerpo,
                              if (grande) ...[
                                const SizedBox(height: EspaciadoCampo.l),
                                ahoraNo,
                              ],
                            ],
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
                            if (!grande) ...[
                              const SizedBox(height: EspaciadoCampo.s),
                              ahoraNo,
                            ],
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

/// La imagen a sangre: la foto de portada que entrega el servidor (URL
/// firmada, temporal, solo en memoria) y, mientras tarda, si falla o si no hay,
/// la imagen del cultivo, que es solo decoración. Nunca se queda en negro.
class _ImagenSolicitud extends StatelessWidget {
  const _ImagenSolicitud({required this.solicitud, this.proveedorDeFoto});

  final SolicitudAbierta? solicitud;
  final ImageProvider Function(String url)? proveedorDeFoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cultivo = Image.asset(
      ImagenesCampo.deCultivo(solicitud?.cultivo ?? ''),
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    final url = solicitud?.fotoPortadaUrl;
    const sinFoto = SizedBox.shrink();
    return Semantics(
      image: true,
      label: url == null
          ? l10n.alarmaImagenCultivoSemantica
          : l10n.alarmaFotoSemantica,
      child: ExcludeSemantics(
        child: url == null
            ? cultivo
            : Stack(
                fit: StackFit.expand,
                children: [
                  cultivo,
                  Image(
                    key: const ValueKey('alarma-foto-terreno'),
                    image: proveedorDeFoto?.call(url) ?? NetworkImage(url),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    frameBuilder: (_, hijo, cuadro, _) =>
                        cuadro == null ? sinFoto : hijo,
                    errorBuilder: (_, _, _) => sinFoto,
                  ),
                ],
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
    final texto = textoUrgente(l10n, solicitud?.diasRestantes);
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
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(
              queEs,
              style: TipografiaCampo.tituloPagina.copyWith(
                color: SobreFotoCampo.textoSecundario,
              ),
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
        if (s.lugar != null) ...[
          const SizedBox(height: EspaciadoCampo.l),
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

/// La zona de datos: llena el espacio sobre los botones, pega el contenido
/// abajo si cabe y se desplaza si no (texto grande). Mientras haya más por
/// ver, un degradado sobre los botones lo indica para que nada parezca
/// cortado ni tapado.
class _ZonaDatos extends StatefulWidget {
  const _ZonaDatos({required this.child});

  final Widget child;

  @override
  State<_ZonaDatos> createState() => _ZonaDatosState();
}

class _ZonaDatosState extends State<_ZonaDatos> {
  final _hayMas = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _hayMas.dispose();
    super.dispose();
  }

  bool _alMedir(ScrollMetrics m) {
    final hay = m.extentAfter > 1;
    if (hay != _hayMas.value) {
      // Se avisa tras el cuadro: la medida llega durante el diseño.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _hayMas.value = hay;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) => Stack(
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => _alMedir(n.metrics),
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) => _alMedir(n.metrics),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                EspaciadoCampo.xl,
                EspaciadoCampo.xl,
                EspaciadoCampo.xl,
                EspaciadoCampo.l,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      caja.maxHeight - EspaciadoCampo.xl - EspaciadoCampo.l,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: _hayMas,
              builder: (context, hayMas, _) => AnimatedOpacity(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                opacity: hayMas ? 1 : 0,
                child: const SizedBox(
                  key: ValueKey('alarma-hay-mas'),
                  height: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00050A06), Color(0xF2050A06)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
