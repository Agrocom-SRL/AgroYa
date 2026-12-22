import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/operador/negociacion/presentation/campana_avisos.dart';
import 'package:agroya/nucleo/ui/componentes/controles_mapa_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_fila_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/disposicion_lotes.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes.dart';

/// Piezas del mercado del operador (inicio, detalle y negociación) con el
/// lenguaje del cliente y las medidas del operador: guantes y sol directo.

/// Lado táctil del operador: 56 (guantes) y 72 en el modo de campo oscuro.
double ladoTactilOperador(BuildContext context) => context.paleta.esCampo
    ? ObjetivoTactilCampo.campo
    : ObjetivoTactilCampo.guantes;

/// «Soya» a partir de «soya»; nada si no hay cultivo.
String? cultivoVisible(String? cultivo) {
  final c = cultivo?.trim();
  if (c == null || c.isEmpty) return null;
  return c[0].toUpperCase() + c.substring(1);
}

/// «Urgente · faltan 3 días», «Urgente · último día» o «Urgente» si el
/// servidor no informó los días (`dias_restantes`); la app no los calcula.
String textoUrgente(AppLocalizations l10n, int? diasRestantes) =>
    diasRestantes == null
    ? l10n.operadorMercadoUrgente
    : l10n.operadorMercadoUrgenteFaltan(diasRestantes);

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
        etiqueta: textoUrgente(l10n, s.diasRestantes),
        tono: TonoEstado.alerta,
        icono: Icons.priority_high_rounded,
      ),
    if (s.enOtroDepartamento)
      ChipEstadoMarketplace(
        key: const ValueKey('insignia-otro-departamento'),
        etiqueta: l10n.operadorMercadoEnOtroDepartamento,
        tono: TonoEstado.info,
        icono: Icons.map_outlined,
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
/// toque abre el detalle. Nada del cliente: antes de adjudicar el operador no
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
    final propiedad = s.terreno?.nombre.trim();
    final conNombre = propiedad != null && propiedad.isNotEmpty;
    final lugar = [?s.lugar, ?s.macrorregion?.etiqueta].join(' · ');
    final lotes = etiquetaDisposicionLotes(l10n, s.disposicionLotes);
    final insignias = [
      ...insigniasDeSolicitud(context, s, ahora: ahora),
      // «Lotes: Separados»: el mismo texto del detalle, para cotizar sin abrirlo.
      if (lotes != null)
        ChipEstadoMarketplace(
          key: const ValueKey('insignia-disposicion-lotes'),
          etiqueta: l10n.operadorMercadoTarjetaLotes(lotes),
          tono: TonoEstado.neutro,
          icono: Icons.grid_view_rounded,
        ),
    ];
    final hoy = venceHoy(s, ahora);
    return TarjetaFotoFilaCampo(
      key: ValueKey('solicitud-${s.id}'),
      foto: ImagenesCampo.deCultivo(s.cultivo ?? ''),
      titulo: conNombre
          ? propiedad
          : cultivo ?? l10n.proveedorNegociacionSolicitudAbierta,
      dato: [
        if (conNombre) ?cultivo,
        l10n.operadorMercadoTarjetaDato(
          FormatoMarketplace.hectareas(s.hectareas),
          FormatoMarketplace.bs(s.precioHaPropuesto),
        ),
      ].join(' · '),
      nota: lugar.isEmpty ? null : lugar,
      notaIcono: Icons.place_outlined,
      insignias: insignias,
      seleccionada: seleccionada,
      onTap: alTocar,
      etiquetaSemantica: [
        l10n.proveedorNegociacionSolicitudSemantica(
          s.lugar ?? l10n.proveedorNegociacionUbicacionSinIndicar,
          FormatoMarketplace.hectareas(s.hectareas),
          FormatoMarketplace.bs(s.precioHaPropuesto),
          s.ofertasVigentes,
          hoy ? l10n.proveedorNegociacionVenceHoySufijo : '',
        ),
        ?(conNombre ? propiedad : null),
        ?cultivo,
        if (lotes != null) l10n.operadorMercadoTarjetaLotes(lotes),
        if (s.urgente) textoUrgente(l10n, s.diasRestantes),
        if (s.miNegociacion == MiNegociacion.vigente)
          l10n.proveedorNegociacionOfertaste,
        if (s.miNegociacion == MiNegociacion.cerrada)
          l10n.proveedorNegociacionCerrada,
      ].join(', '),
    );
  }
}

/// Esqueleto con la forma de [TarjetaSolicitudAbierta]: la silueta de
/// `TarjetaFotoFilaCampo` (foto, título, dato y nota). Sin brillo con
/// «reducir movimiento» (`EsqueletoCampo`).
class EsqueletoTarjetaSolicitud extends StatelessWidget {
  const EsqueletoTarjetaSolicitud({super.key});

  @override
  Widget build(BuildContext context) => const EsqueletoTarjetaPropiedad();
}

/// La campana de «Mis notificaciones», flotando sobre el mapa del inicio
/// como un botón de Apple Maps: círculo translúcido de 44
/// (`SuperficieFlotanteCampo`) con el ícono de 22 y el contador ámbar de no
/// leídas (uno de los tres usos del ámbar en el inicio); el área de toque es
/// la del operador alrededor. Con el presentador de la composición, lo nuevo
/// sale también como notificación del sistema.
class CampanaMercado extends StatelessWidget {
  const CampanaMercado({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<DependenciasNegociacion>();
    final paleta = context.paleta;
    final lado = ladoTactilOperador(context);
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

/// La disponibilidad del operador, flotando arriba del mapa del inicio: una
/// pastilla compacta y translúcida de la altura visible de los botones (44,
/// `SuperficieFlotanteCampo`), con su ícono y su texto («Disponible»,
/// «Ocupado», «En trabajo»); el área de toque es la del operador. Tocarla abre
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
    final lado = ladoTactilOperador(context);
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
            label: l10n.operadorMercadoDisponibilidad(valor.etiqueta(l10n)),
            excludeSemantics: true,
            child: GestureDetector(
              key: const ValueKey('mercado-disponibilidad'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _abrir(context),
              // El alto táctil del operador; la pastilla dibujada, de 44.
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

/// Contenido de la hoja que se abre al tocar un pin que agrupa varias
/// solicitudes del mismo lugar: todas, con la misma tarjeta del listado.
class ListaSolicitudesDelLugar extends StatelessWidget {
  const ListaSolicitudesDelLugar({
    required this.solicitudes,
    required this.ahora,
    required this.alElegir,
    super.key,
  });

  final List<SolicitudAbierta> solicitudes;
  final DateTime ahora;
  final ValueChanged<SolicitudAbierta> alElegir;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppLocalizations.of(
              context,
            ).operadorMercadoHojaGrupo(solicitudes.length),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: EspaciadoCampo.m),
          for (final (i, s) in solicitudes.indexed) ...[
            if (i > 0) const SizedBox(height: EspaciadoCampo.m),
            TarjetaSolicitudAbierta(
              solicitud: s,
              ahora: ahora,
              alTocar: () => alElegir(s),
            ),
          ],
        ],
      ),
    );
  }
}
