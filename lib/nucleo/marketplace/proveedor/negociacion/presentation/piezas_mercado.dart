import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../notificaciones/presentation/campana_avisos.dart';
import '../../../../ui/componentes/controles_mapa_campo.dart';
import '../../../../ui/componentes/esqueleto_campo.dart';
import '../../../../ui/componentes/tarjeta_foto_fila_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../../cuenta/domain/cuenta_proveedor.dart';
import '../../cuenta/presentation/disponibilidad_cubit.dart';
import '../../cuenta/presentation/disponibilidad_pantalla.dart';
import '../../cuenta/presentation/textos_cuenta.dart';
import '../di/dependencias_negociacion.dart';
import '../domain/negociacion.dart';
import 'mapa_solicitudes.dart';

/// Piezas del mercado del piloto (inicio, detalle y negociación) con el
/// lenguaje del cliente y las medidas del piloto: guantes y sol directo.

/// Lado táctil del piloto: 56 (guantes) y 72 en el modo de campo oscuro.
double ladoTactilPiloto(BuildContext context) => context.paleta.esCampo
    ? ObjetivoTactilCampo.campo
    : ObjetivoTactilCampo.guantes;

/// «Soya» a partir de «soya»; nada si no hay cultivo.
String? cultivoVisible(String? cultivo) {
  final c = cultivo?.trim();
  if (c == null || c.isEmpty) return null;
  return c[0].toUpperCase() + c.substring(1);
}

/// Las pastillas de una solicitud, en el orden en que importan: urgente,
/// vence hoy y la negociación propia. Solo lo que manda el servidor: la app
/// no calcula días ni vigencias (ADR 0023).
List<Widget> insigniasDeSolicitud(
  BuildContext context,
  SolicitudAbierta s, {
  required DateTime ahora,
}) {
  final l10n = AppLocalizations.of(context);
  return [
    if (s.urgente)
      ChipEstadoMarketplace(
        key: const ValueKey('insignia-urgente'),
        etiqueta: l10n.pilotoMercadoUrgente,
        tono: TonoEstado.alerta,
        icono: Icons.priority_high_rounded,
      ),
    if (venceHoy(s, ahora))
      ChipEstadoMarketplace(
        etiqueta: l10n.proveedorNegociacionVenceHoy,
        tono: TonoEstado.alerta,
        icono: Icons.schedule_rounded,
      ),
    if (s.miNegociacion == MiNegociacion.vigente)
      ChipEstadoMarketplace(
        etiqueta: l10n.proveedorNegociacionOfertaste,
        tono: TonoEstado.info,
        icono: Icons.handshake_rounded,
      )
    else if (s.miNegociacion == MiNegociacion.cerrada)
      ChipEstadoMarketplace(
        etiqueta: l10n.proveedorNegociacionCerrada,
        tono: TonoEstado.neutro,
        icono: Icons.lock_outline_rounded,
      ),
  ];
}

/// Una solicitud abierta en la hoja del mapa del inicio: la foto de su
/// cultivo, el cultivo, «40 ha · Bs 121/ha», dónde queda y sus pastillas. Un
/// toque abre el detalle. Nada del cliente: antes de adjudicar el piloto no
/// ve su nombre, teléfono ni dirección.
class TarjetaSolicitudAbierta extends StatelessWidget {
  const TarjetaSolicitudAbierta({
    required this.solicitud,
    required this.ahora,
    required this.alTocar,
    this.seleccionada = false,
    super.key,
  });

  final SolicitudAbierta solicitud;
  final DateTime ahora;
  final VoidCallback alTocar;

  /// La del pin elegido en el mapa.
  final bool seleccionada;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    final cultivo = cultivoVisible(s.cultivo);
    final lugar = [
      ?s.zona,
      ?s.macrorregion?.etiqueta,
      if (s.distanciaKm != null) FormatoMarketplace.kilometros(s.distanciaKm!),
    ].join(' · ');
    final insignias = insigniasDeSolicitud(context, s, ahora: ahora);
    final hoy = venceHoy(s, ahora);
    return TarjetaFotoFilaCampo(
      key: ValueKey('solicitud-${s.id}'),
      foto: ImagenesCampo.deCultivo(s.cultivo ?? ''),
      titulo: cultivo ?? l10n.proveedorNegociacionSolicitudAbierta,
      dato: l10n.pilotoMercadoTarjetaDato(
        FormatoMarketplace.hectareas(s.hectareas),
        FormatoMarketplace.bs(s.precioHaPropuesto),
      ),
      nota: lugar.isEmpty ? null : lugar,
      notaIcono: Icons.place_outlined,
      insignias: insignias,
      seleccionada: seleccionada,
      onTap: alTocar,
      etiquetaSemantica: [
        l10n.proveedorNegociacionSolicitudSemantica(
          s.zona ?? l10n.proveedorNegociacionZonaSinNombre,
          FormatoMarketplace.hectareas(s.hectareas),
          FormatoMarketplace.bs(s.precioHaPropuesto),
          s.ofertasVigentes,
          hoy ? l10n.proveedorNegociacionVenceHoySufijo : '',
        ),
        ?cultivo,
        if (s.urgente) l10n.pilotoMercadoUrgente,
        if (s.miNegociacion == MiNegociacion.vigente)
          l10n.proveedorNegociacionOfertaste,
        if (s.miNegociacion == MiNegociacion.cerrada)
          l10n.proveedorNegociacionCerrada,
      ].join(', '),
    );
  }
}

/// Esqueleto con la forma de [TarjetaSolicitudAbierta]: la foto y tres
/// líneas. Sin brillo con «reducir movimiento» (`EsqueletoCampo`).
class EsqueletoTarjetaSolicitud extends StatelessWidget {
  const EsqueletoTarjetaSolicitud({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        EsqueletoCampo(
          ancho: TarjetaFotoFilaCampo.ladoFoto,
          alto: TarjetaFotoFilaCampo.ladoFoto,
          radio: RadioCampo.media,
        ),
        SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EsqueletoCampo(
                ancho: EsqueletoMedidasCampo.anchoLineaTitulo,
                alto: EsqueletoMedidasCampo.altoLineaChica,
              ),
              SizedBox(height: EspaciadoCampo.s),
              EsqueletoCampo(
                ancho: EsqueletoMedidasCampo.anchoLineaChica,
                alto: EsqueletoMedidasCampo.altoLineaChica,
              ),
              SizedBox(height: EspaciadoCampo.s),
              EsqueletoCampo(
                ancho: EsqueletoMedidasCampo.anchoLineaTitulo,
                alto: EsqueletoMedidasCampo.altoLineaChica,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// La campana de «Mis notificaciones», flotando sobre el mapa del inicio
/// como un botón de Apple Maps: círculo translúcido de 44
/// (`SuperficieFlotanteCampo`) con el ícono de 22 y el contador ámbar de no
/// leídas (uno de los tres usos del ámbar en el inicio); el área de toque es
/// la del piloto alrededor. Con el presentador de la composición, lo nuevo
/// sale también como notificación del sistema.
class CampanaMercado extends StatelessWidget {
  const CampanaMercado({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<DependenciasNegociacion>();
    final paleta = context.paleta;
    final lado = ladoTactilPiloto(context);
    final tema = Theme.of(context);
    return SizedBox.square(
      dimension: lado,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const ExcludeSemantics(
            child: SuperficieFlotanteCampo(
              forma: CircleBorder(),
              child: SizedBox.square(dimension: ControlFlotanteCampo.visible),
            ),
          ),
          Theme(
            data: tema.copyWith(
              iconButtonTheme: IconButtonThemeData(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: paleta.texto,
                  iconSize: ControlFlotanteCampo.icono,
                  fixedSize: Size.square(lado),
                  minimumSize: Size.square(lado),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              badgeTheme: BadgeThemeData(
                backgroundColor: paleta.ambar,
                textColor: paleta.sobreAmbar,
                textStyle: TipografiaCampo.cifraContador,
              ),
            ),
            child: CampanaAvisos(
              repositorio: deps.bandeja,
              presentador: deps.presentador,
            ),
          ),
        ],
      ),
    );
  }
}

/// La disponibilidad del piloto, flotando arriba del mapa del inicio: una
/// pastilla compacta y translúcida de la altura visible de los botones (44,
/// `SuperficieFlotanteCampo`), con su ícono y su texto («Disponible»,
/// «Ocupado», «En trabajo»); el área de toque es la del piloto. Tocarla abre
/// la pantalla de disponibilidad, donde se cambia (en línea). Mientras carga
/// o si falla, no ocupa lugar: el mercado sigue usable.
class PastillaDisponibilidad extends StatelessWidget {
  const PastillaDisponibilidad({super.key});

  Future<void> _abrir(BuildContext context) async {
    final cubit = context.read<DisponibilidadCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DisponibilidadPantalla()),
    );
    await cubit.cargar();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final lado = ladoTactilPiloto(context);
    return BlocBuilder<DisponibilidadCubit, DisponibilidadEstado>(
      builder: (context, estado) {
        final propia = estado.propia;
        if (estado.cargando || propia == null) return const SizedBox.shrink();
        final valor = propia.valor;
        // Sin tono de alerta: el ámbar del inicio queda para lo urgente, el
        // contador y la acción principal. El ícono y el texto dicen el estado.
        final color = switch (valor) {
          Disponibilidad.disponible => paleta.acentoTexto,
          Disponibilidad.ocupado => paleta.textoSecundario,
          Disponibilidad.enTrabajo => paleta.info,
        };
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            label: l10n.pilotoMercadoDisponibilidad(valor.etiqueta(l10n)),
            excludeSemantics: true,
            child: GestureDetector(
              key: const ValueKey('mercado-disponibilidad'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _abrir(context),
              // El alto táctil del piloto; la pastilla dibujada, de 44.
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: lado),
                child: Center(
                  widthFactor: 1,
                  child: SuperficieFlotanteCampo(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: ControlFlotanteCampo.visible,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          EspaciadoCampo.m,
                          EspaciadoCampo.xs,
                          EspaciadoCampo.s,
                          EspaciadoCampo.xs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(valor.icono, size: 18, color: color),
                            const SizedBox(width: EspaciadoCampo.xs),
                            Flexible(
                              child: Text(
                                valor.etiqueta(l10n),
                                style: TipografiaCampo.etiquetaCampo.copyWith(
                                  color: paleta.texto,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                              color: paleta.textoSecundario,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
