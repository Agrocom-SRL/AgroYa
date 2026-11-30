import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/solicitud.dart';

/// Una solicitud en «Mis solicitudes»: la tarjeta con foto y estado del
/// catálogo (`TarjetaFotoEstadoCampo`, la misma de las listas del piloto).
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
  const TarjetaSolicitud({required this.solicitud, this.onTap, super.key});

  final Solicitud solicitud;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final (etiquetaEstado, tono, icono) = pastillaDeSolicitud(l10n, s);
    final hectareas = FormatoMarketplace.hectareas(s.hectareas);
    final total = FormatoMarketplace.bs(s.totalAPagar);
    final conPiloto = s.nombreProveedor != null && s.estado.conPiloto;
    final calificada =
        s.estado == EstadoSolicitud.calificada && s.puntajeDelCliente != null;

    final Widget cifras = s.estado == EstadoSolicitud.enEjecucion
        ? _Avance(solicitud: s)
        : GrupoStatsCampo(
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
                valor: FormatoMarketplace.bsNumero(s.totalAPagar),
                unidad: 'Bs',
                destacado: true,
              ),
            ],
          );

    return TarjetaFotoEstadoCampo(
      foto: ImagenesCampo.deCultivo(s.cultivo),
      titulo: s.lote.nombre,
      detalles: [
        DetalleIconoCampo(icono: Icons.place_outlined, texto: s.lote.zona),
        DetalleIconoCampo(
          iconoAgrocom: IconoAgrocomId.cultivo,
          texto: s.cultivo,
        ),
        DetalleIconoCampo(
          iconoAgrocom: IconoAgrocomId.hectarea,
          texto: hectareas,
        ),
        if (conPiloto)
          DetalleIconoCampo(
            iconoAgrocom: IconoAgrocomId.piloto,
            texto: s.nombreProveedor!,
          ),
      ],
      estado: ChipEstadoMarketplace(
        etiqueta: etiquetaEstado,
        tono: tono,
        icono: icono,
      ),
      pie: calificada
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                cifras,
                const SizedBox(height: EspaciadoCampo.m),
                Row(
                  children: [
                    const EstrellaCampo(tamano: 16),
                    const SizedBox(width: EspaciadoCampo.xs),
                    Expanded(
                      child: Text(
                        l10n.solicitudesCalificasteCon(s.puntajeDelCliente!),
                        style: TipografiaCampo.ayuda.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            )
          : cifras,
      onTap: onTap,
      etiquetaSemantica: [
        s.lote.nombre,
        s.lote.zona,
        s.cultivo,
        hectareas,
        l10n.uiEstado(etiquetaEstado),
        if (s.estado == EstadoSolicitud.enEjecucion)
          _Avance.semantica(l10n, s)
        else
          l10n.listaTotalSemantica(total),
        if (conPiloto) s.nombreProveedor!,
        if (calificada) l10n.solicitudesCalificasteCon(s.puntajeDelCliente!),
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
  EstadoSolicitud.disputada => (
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
    s.estado.etiqueta,
    TonoEstado.neutro,
    Icons.cancel_outlined,
  ),
};

/// El avance de una solicitud en ejecución: hectáreas hechas de las del
/// lote, el porcentaje y la barra.
class _Avance extends StatelessWidget {
  const _Avance({required this.solicitud});

  final Solicitud solicitud;

  static String _hechas(Solicitud s) => s.hectareasEjecutadas == null
      ? '0'
      : FormatoMarketplace.hectareasNumero(s.hectareasEjecutadas!);

  static String _porcentaje(Solicitud s) => s.porcentajeAvance == null
      ? '0'
      : FormatoMarketplace.numero(s.porcentajeAvance!, decimales: 0);

  static String semantica(AppLocalizations l10n, Solicitud s) =>
      l10n.listaAvanceSemantica(
        _hechas(s),
        FormatoMarketplace.hectareasNumero(s.hectareas),
        _porcentaje(s),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    return AvanceHectareasCampo(
      hecho: _hechas(s),
      deTotal: l10n.listaDeHectareas(
        FormatoMarketplace.hectareasNumero(s.hectareas),
      ),
      porcentaje: _porcentaje(s),
      fraccion: s.progreso,
      etiquetaSemantica: semantica(l10n, s),
    );
  }
}
