import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/solicitud.dart';

/// Una solicitud en «Mis solicitudes»: la tarjeta con foto y estado del
/// catálogo (`TarjetaFotoEstadoCampo`, la misma de las listas del operador).
///
/// - Arriba: la foto del cultivo, el lote, dónde queda, el cultivo y la
///   superficie (cada dato con su ícono) y la pastilla del estado. «3
///   ofertas» va en ámbar: es lo que el cliente tiene que mirar; los demás
///   estados van en verde o neutros.
/// - Abajo, bajo el divisor: el precio por hectárea y el total (el total
///   más grande) o, en ejecución, el avance «52 de 85,5 ha · 61%» con su
///   barra.
///
/// El chevron dice que la tarjeta se abre; se encoge al presionarla.
class TarjetaSolicitud extends StatelessWidget {
  const TarjetaSolicitud({
    required this.solicitud,
    this.onTap,
    this.onCalificar,
    this.onRepublicar,
    super.key,
  });

  final Solicitud solicitud;
  final VoidCallback? onTap;

  /// «Calificar» como acción principal de la tarjeta. Solo se ofrece cuando
  /// el servidor dice que se puede calificar (`calificacion`).
  final VoidCallback? onCalificar;

  /// «Volver a publicar» en la tarjeta de una cancelada. Solo se ofrece
  /// cuando el servidor lo permite (`acciones.puede_republicar`).
  final VoidCallback? onRepublicar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    final (etiquetaEstado, tono, icono) = pastillaDeSolicitud(l10n, s);
    final hectareas = FormatoMarketplace.hectareas(s.hectareas);
    final total = FormatoMarketplace.bs(
      (s.montoFinal ?? s.montoAcordado ?? s.totalEstimado),
    );
    final conOperador =
        s.nombreProveedor != null && (s.estado.conOperador || s.rescindida);
    final calificada =
        s.estado == EstadoSolicitud.calificada && s.puntajeDelCliente != null;

    final ofreceCalificar =
        onCalificar != null &&
        s.calificacion.puedeCalificar &&
        !s.calificacion.yaCalifico;

    final ofreceRepublicar = onRepublicar != null && s.acciones.puedeRepublicar;

    final Widget cifras = GrupoStatsCampo(
      children: [
        DatoCifraCampo(
          etiqueta: s.precioHaAcordado != null
              ? l10n.solicitudesPrecioAcordado
              : l10n.solicitudesPrecio,
          valor: FormatoMarketplace.bsNumero(s.precioHaVigente),
          unidad: 'Bs/ha',
        ),
        DatoCifraCampo(
          etiqueta: l10n.solicitudesTotal,
          valor: FormatoMarketplace.bsNumero(
            (s.montoFinal ?? s.montoAcordado ?? s.totalEstimado),
          ),
          unidad: 'Bs',
          destacado: true,
        ),
      ],
    );

    return TarjetaFotoEstadoCampo(
      foto: ImagenesCampo.deCultivo(s.cultivo),
      titulo: s.lote.nombre,
      detalles: [
        DetalleIconoCampo(icono: Icons.place_outlined, texto: s.lote.ubicacion),
        DetalleIconoCampo(icono: Icons.grass_rounded, texto: s.cultivo),
        DetalleIconoCampo(icono: Icons.crop_square_rounded, texto: hectareas),
        if (conOperador)
          DetalleIconoCampo(
            icono: Icons.flight_takeoff_rounded,
            texto: s.nombreProveedor!,
          ),
      ],
      estado: ChipEstadoMarketplace(
        etiqueta: etiquetaEstado,
        tono: tono,
        icono: icono,
      ),
      pie: ofreceCalificar
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                cifras,
                const SizedBox(height: EspaciadoCampo.m),
                BotonPrimarioCampo(
                  key: const ValueKey('tarjeta-calificar'),
                  texto: l10n.inicioCalificar,
                  anchoCompleto: true,
                  onPressed: onCalificar,
                ),
              ],
            )
          : calificada
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                cifras,
                const SizedBox(height: EspaciadoCampo.m),
                EstrellasPuntajeCampo(
                  valor: s.puntajeDelCliente!,
                  etiqueta: l10n.solicitudesCalificasteEstrellas(
                    s.puntajeDelCliente!,
                  ),
                ),
              ],
            )
          : ofreceRepublicar
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                cifras,
                const SizedBox(height: EspaciadoCampo.m),
                BotonSecundarioCampo(
                  key: const ValueKey('tarjeta-republicar'),
                  texto: l10n.republicarBoton,
                  icono: Icons.refresh_rounded,
                  anchoCompleto: true,
                  onPressed: onRepublicar,
                ),
              ],
            )
          : cifras,
      onTap: onTap,
      etiquetaSemantica: [
        s.lote.nombre,
        s.lote.ubicacion,
        s.cultivo,
        hectareas,
        l10n.uiEstado(etiquetaEstado),
        l10n.listaTotalSemantica(total),
        if (conOperador) s.nombreProveedor!,
        if (calificada)
          l10n.solicitudesCalificasteEstrellas(s.puntajeDelCliente!),
      ].join(', '),
    );
  }
}

/// Texto, tono e ícono de la pastilla de una solicitud en una lista. Solo
/// «N ofertas» va en ámbar (hay que compararlas); lo que avanza va en
/// verde, lo que espera o se cerró en neutro y el reclamo en error.
(String, TonoEstado, IconData) pastillaDeSolicitud(
  AppLocalizations l10n,
  Solicitud s,
) => switch (s.estado) {
  EstadoSolicitud.conOfertas when (s.ofertasVigentes ?? 0) > 0 => (
    l10n.listaOfertasContador(s.ofertasVigentes!),
    TonoEstado.atencion,
    Icons.local_offer_rounded,
  ),
  EstadoSolicitud.borrador => (
    s.estado.etiqueta,
    TonoEstado.neutro,
    Icons.edit_note_rounded,
  ),
  EstadoSolicitud.abierta || EstadoSolicitud.conOfertas => (
    s.estado.etiqueta,
    TonoEstado.neutro,
    Icons.travel_explore_rounded,
  ),
  EstadoSolicitud.adjudicada => (
    s.estado.etiqueta,
    TonoEstado.exito,
    Icons.how_to_reg_rounded,
  ),
  EstadoSolicitud.enEjecucion => (
    s.estado.etiqueta,
    TonoEstado.exito,
    Icons.flight_rounded,
  ),
  EstadoSolicitud.finalizada => (
    s.estado.etiqueta,
    TonoEstado.exito,
    Icons.task_alt_rounded,
  ),
  EstadoSolicitud.calificada => (
    s.estado.etiqueta,
    TonoEstado.exito,
    Icons.star_rounded,
  ),
  EstadoSolicitud.enReclamo => (
    s.estado.etiqueta,
    TonoEstado.error,
    Icons.gavel_rounded,
  ),
  EstadoSolicitud.expirada => (
    s.estado.etiqueta,
    TonoEstado.neutro,
    Icons.hourglass_disabled_rounded,
  ),
  EstadoSolicitud.cancelada => (
    s.rescindida ? l10n.seguimientoContratoRescindido : s.estado.etiqueta,
    TonoEstado.neutro,
    Icons.cancel_outlined,
  ),
};
