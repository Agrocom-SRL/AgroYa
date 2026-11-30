import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../dominio/dominio.dart';
import '../../../terrenos/presentation/visor_fotos_terreno.dart';
import '../../../ui/mapa_expandible_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../../ejecucion/di/dependencias_ejecucion.dart';
import '../domain/negociacion.dart';
import '../domain/negociacion_repositorios.dart';
import 'distancia_al_lote_vista.dart';
import 'mapa_lote_completo_pantalla.dart';
import 'negociacion_pantalla.dart';
import 'ofertar_cubit.dart';
import 'piezas_mercado.dart';

/// El detalle de una solicitud abierta antes de ofertar, con el lenguaje del
/// detalle del cliente: el mapa del lote (o la foto del cultivo) a sangre con
/// la hoja que sube encima, el precio que propone el cliente en la tarjeta de
/// total, lo que pide y el terreno en tarjetas, y las fotos del terreno.
///
/// Abajo, anclada, la acción principal «Ofertar» (abre el precio por
/// hectárea) y, en verde, aceptar el precio del cliente tal cual. Ofertar
/// necesita red (ADR 0016). Antes de adjudicar no se muestra nada del
/// cliente: ni nombre, ni teléfono, ni documento, ni dirección.
class SolicitudDetallePantalla extends StatelessWidget {
  const SolicitudDetallePantalla({
    required this.solicitud,
    this.reloj,
    super.key,
  });

  /// La fila del mapa; el detalle completo se pide al abrir.
  final SolicitudAbierta solicitud;

  /// Reloj para decidir qué vence hoy; por defecto, el del dispositivo.
  final DateTime Function()? reloj;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          OfertarCubit(context.read<MercadoRepositorio>(), l10n),
      child: _Vista(solicitud: solicitud, reloj: reloj ?? DateTime.now),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista({required this.solicitud, required this.reloj});

  final SolicitudAbierta solicitud;
  final DateTime Function() reloj;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  late Future<SolicitudAbierta> _detalle = _pedir();

  Future<SolicitudAbierta> _pedir() =>
      context.read<MercadoRepositorio>().detalle(widget.solicitud.id);

  void _reintentar() {
    final nuevo = _pedir();
    setState(() {
      _detalle = nuevo;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: FutureBuilder<SolicitudAbierta>(
        future: _detalle,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final sinRed = snapshot.error is SinConexion;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // La cabecera de pasto de las páginas del piloto (sólida en
                // el oscuro de campo), con solo el título en la banda.
                CabeceraVerdeCampo(
                  titulo:
                      widget.solicitud.zona ??
                      l10n.proveedorNegociacionSolicitud,
                  alVolver: () => Navigator.of(context).maybePop(),
                  etiquetaVolver: l10n.proveedorNegociacionVolver,
                  ladoVolver: ladoTactilPiloto(context),
                  conPasto: true,
                ),
                Expanded(
                  child: EstadoErrorMarketplace(
                    sinConexion: sinRed,
                    titulo: sinRed
                        ? l10n.proveedorNegociacionSinConexion
                        : l10n.proveedorNegociacionPudimosAbrirSolicitud,
                    detalle: sinRed
                        ? l10n.proveedorNegociacionParaVerDetalleOfertar
                        : snapshot.error is OperacionRechazada
                        ? (snapshot.error! as OperacionRechazada).mensaje
                        : l10n.proveedorNegociacionIntentaNuevoMomento,
                    onReintentar: _reintentar,
                  ),
                ),
              ],
            );
          }
          final s = snapshot.data;
          // Mientras llega el detalle se muestra la fila del mapa.
          return _Contenido(
            solicitud: s ?? widget.solicitud,
            cargandoDetalle: s == null,
            ahora: widget.reloj(),
          );
        },
      ),
    );
  }
}

/// Alto del mapa (o la foto) a sangre sobre el que sube la hoja.
const double _altoHeroe = 260;

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.solicitud,
    required this.cargandoDetalle,
    required this.ahora,
  });

  final SolicitudAbierta solicitud;
  final bool cargandoDetalle;
  final DateTime ahora;

  void _verMapa(BuildContext context) => MapaLoteCompletoPantalla.abrir(
    context,
    lote: solicitud.terreno!,
    centro: solicitud.ubicacion,
    servicioUbicacion: context.read<DependenciasEjecucion>().ubicacion,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final lado = ladoTactilPiloto(context);
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final insignias = insigniasDeSolicitud(context, s, ahora: ahora);
    final cultivo = cultivoVisible(s.cultivo);
    final secundario = TipografiaCampo.cuerpoSecundario.copyWith(
      color: paleta.textoSecundario,
    );
    final cuerpo = <Widget>[
      Wrap(
        spacing: EspaciadoCampo.xs,
        runSpacing: EspaciadoCampo.xs,
        children: insignias.isEmpty
            ? [
                ChipEstadoMarketplace(
                  etiqueta: l10n.proveedorNegociacionAbierta,
                  tono: TonoEstado.exito,
                  icono: Icons.check_circle_rounded,
                ),
              ]
            : insignias,
      ),
      const SizedBox(height: EspaciadoCampo.m),
      Semantics(
        header: true,
        child: Text(
          cultivo == null
              ? l10n.proveedorNegociacionSolicitudAbierta
              : l10n.proveedorNegociacionLote(cultivo.toLowerCase()),
          style: TipografiaCampo.tituloPantalla.copyWith(color: paleta.texto),
        ),
      ),
      if (s.zona != null || s.macrorregion != null)
        Text(
          [?s.zona, ?s.macrorregion?.etiqueta].join(' · '),
          style: secundario,
        ),
      const SizedBox(height: EspaciadoCampo.s),
      DistanciaAlLoteVista(
        lote: s.ubicacion,
        servicio: context.read<DependenciasEjecucion>().ubicacion,
      ),
      const SizedBox(height: EspaciadoCampo.l),
      _TarjetaPropuesta(solicitud: s),
      if (s.justificacionPrecio != null) ...[
        const SizedBox(height: EspaciadoCampo.m),
        TarjetaPaginaCampo(
          child: _Bloque(
            etiqueta: l10n.proveedorNegociacionJustificacionCliente,
            texto: s.justificacionPrecio!,
            claveTexto: const ValueKey('justificacion-cliente'),
          ),
        ),
      ],
      const SizedBox(height: EspaciadoCampo.xl),
      _Titulo(l10n.pilotoDetalleQuePide),
      _QuePide(solicitud: s),
      const SizedBox(height: EspaciadoCampo.xl),
      _Titulo(l10n.pilotoDetalleElTerreno),
      _Terreno(solicitud: s),
      const SizedBox(height: EspaciadoCampo.xl),
      if (cargandoDetalle)
        const EsqueletoCampo(alto: 120, radio: RadioCampo.media)
      else
        VisorFotosTerreno(fotos: s.terreno?.fotos ?? const []),
      const SizedBox(height: EspaciadoCampo.xl),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.lock_outline_rounded,
              size: 20,
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(width: EspaciadoCampo.s),
          Expanded(
            child: Text(
              l10n.proveedorNegociacionContactoConClienteLlega,
              style: secundario,
            ),
          ),
        ],
      ),
    ];

    final heroe = s.terreno != null
        ? MapaLote(
            lotes: [s.terreno!],
            seleccionado: s.terreno,
            interactivo: false,
          )
        : ExcludeSemantics(
            child: ImagenRedCampo(
              referencia: ImagenesCampo.deCultivo(s.cultivo ?? ''),
              alto: _altoHeroe,
            ),
          );

    return BlocConsumer<OfertarCubit, OfertarEstado>(
      listener: (context, estado) {
        if (estado.estado == FaseOferta.enviada) HapticaCampo.confirmacion();
      },
      builder: (context, ofertar) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                key: const ValueKey('detalle-desplazable'),
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.xl),
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        height: _altoHeroe,
                        width: double.infinity,
                        child: heroe,
                      ),
                      // La hoja sube sobre el mapa con las esquinas altas
                      // redondeadas.
                      Padding(
                        padding: const EdgeInsets.only(
                          top: _altoHeroe - RadioCampo.hoja,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: paleta.fondo,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(RadioCampo.hoja),
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              margen,
                              EspaciadoCampo.xl,
                              margen,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: cuerpo,
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(EspaciadoCampo.l),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ControlMapaCampo(
                                key: const ValueKey('detalle-volver'),
                                icono: Icons.arrow_back_rounded,
                                tooltip: l10n.proveedorNegociacionVolver,
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                lado: lado,
                              ),
                              const Spacer(),
                              if (s.terreno != null)
                                ControlMapaCampo(
                                  key: const ValueKey('mapa-expandir'),
                                  icono: Icons.open_in_full_rounded,
                                  tooltip: l10n.mapaExpandir,
                                  onPressed: () => _verMapa(context),
                                  lado: lado,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _Pie(solicitud: s, estado: ofertar, margen: margen),
          ],
        );
      },
    );
  }
}

/// Lo que propone el cliente, en una tarjeta clara (sin el bloque green-900
/// de `TarjetaTotalCampo`): el rótulo pequeño, el precio por hectárea como
/// cifra protagonista en mono con la unidad pegada, el total al precio del
/// cliente con su cálculo y, tras un divisor, cuántas ofertas tiene (nunca
/// sus precios). Es una tarjeta local mientras el catálogo no tenga una
/// variante clara de la tarjeta de total.
class _TarjetaPropuesta extends StatelessWidget {
  const _TarjetaPropuesta({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final ofertas = s.ofertasVigentes == 0
        ? l10n.proveedorNegociacionTodaviaTieneOfertasPrimero
        : s.ofertasVigentes == 1
        ? l10n.proveedorNegociacionTieneOfertaVigente
        : l10n.proveedorNegociacionTieneOfertasVigentes(s.ofertasVigentes);
    final precio = FormatoMarketplace.bs(s.precioHaPropuesto);
    final calculo = l10n.pilotoDetalleTotalCalculo(
      FormatoMarketplace.hectareas(s.hectareas),
      precio,
    );
    return MergeSemantics(
      key: const ValueKey('detalle-propuesta'),
      child: TarjetaPaginaCampo(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.proveedorNegociacionClientePropone,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text.rich(
              TextSpan(
                children: [
                  // La moneda delante, más chica: en mono el espacio de
                  // 36 se ve doble.
                  TextSpan(
                    text: 'Bs ',
                    style: TipografiaCampo.cifraMedia.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                  TextSpan(
                    text: FormatoMarketplace.bsNumero(s.precioHaPropuesto),
                    style: TipografiaCampo.cifraHeroe.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                  TextSpan(
                    text: l10n.ofertasPorHa,
                    style: TipografiaCampo.cifraSecundaria.copyWith(
                      color: paleta.textoSecundario,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              key: const ValueKey('detalle-precio-cliente'),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.xs,
              children: [
                Text(
                  l10n.pilotoDetalleTotalCliente,
                  style: EscalaPaginaCampo.secundario(context),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Bs ',
                        style: TipografiaCampo.cifraSecundaria.copyWith(
                          color: paleta.texto,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text: FormatoMarketplace.bsNumero(s.montoPropuesto),
                        style: TipografiaCampo.cifraDato.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ],
                  ),
                  key: const ValueKey('detalle-total-cliente'),
                ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              calculo,
              style: TipografiaCampo.cifraSecundaria.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            Divider(height: EspaciadoCampo.xl, color: paleta.borde),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.groups_outlined,
                    size: 20,
                    color: paleta.acentoTexto,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Text(
                    ofertas,
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Título de una sección del cuerpo (17/800), encabezado para el lector.
class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Semantics(
        header: true,
        child: Text(
          texto,
          style: TipografiaCampo.tituloSeccion.copyWith(
            color: context.paleta.texto,
          ),
        ),
      ),
    );
  }
}

/// Lo que pide el cliente, en filas «etiqueta · valor».
class _QuePide extends StatelessWidget {
  const _QuePide({required this.solicitud});

  final SolicitudAbierta solicitud;

  static String _capitalizar(String t) =>
      t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    final cultivo = cultivoVisible(s.cultivo);
    return TarjetaResumenCampo(
      key: const ValueKey('detalle-que-pide'),
      filas: [
        FilaResumenCampo(
          etiqueta: l10n.pilotoDetalleSuperficie,
          valor: FormatoMarketplace.hectareas(s.hectareas),
        ),
        if (cultivo != null)
          FilaResumenCampo(etiqueta: l10n.pilotoDetalleCultivo, valor: cultivo),
        if (s.tipoAplicacion != null)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionAplicacion,
            valor: _capitalizar(s.tipoAplicacion!.replaceAll('_', ' ')),
          ),
        if (s.productoIndicado != null)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionProducto,
            valor: s.productoIndicado!,
          ),
        if (s.aportaProducto != null)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionPoneProducto,
            valor: s.aportaProducto == 'cliente'
                ? l10n.proveedorNegociacionCliente
                : l10n.proveedorNegociacionTu,
          ),
        if (s.ventanaDesde != null && s.ventanaHasta != null)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionFechaDeseada,
            valor: l10n.proveedorNegociacionAl(
              FormatoMarketplace.fechaCorta(s.ventanaDesde!),
              FormatoMarketplace.fechaCorta(s.ventanaHasta!),
            ),
          ),
        if (s.venceEn != null)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionAbiertaHasta,
            valor: FormatoMarketplace.fechaLarga(s.venceEn!),
          ),
        if (s.urgente)
          FilaResumenCampo(
            etiqueta: l10n.proveedorNegociacionUrgencia,
            valor: l10n.proveedorNegociacionPideAtencionPronta,
          ),
        if (s.distanciaKm != null)
          FilaResumenCampo(
            etiqueta: l10n.pilotoDetalleDistancia,
            valor: FormatoMarketplace.kilometros(s.distanciaKm!),
          ),
      ],
    );
  }
}

/// El estado del terreno y, en párrafos, cómo llegar, qué cuidar y las
/// observaciones del cliente.
class _Terreno extends StatelessWidget {
  const _Terreno({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    final bloques = [
      _Bloque(
        etiqueta: l10n.proveedorNegociacionEstadoDelTerreno,
        texto: s.accesoDificil
            ? l10n.proveedorNegociacionAccesoDificil
            : l10n.proveedorNegociacionAccesoNormal,
        icono: s.accesoDificil
            ? Icons.warning_amber_rounded
            : Icons.check_circle_rounded,
        aviso: s.accesoDificil,
      ),
      if (s.referenciasAcceso != null)
        _Bloque(
          etiqueta: l10n.proveedorNegociacionComoLlegar,
          texto: s.referenciasAcceso!,
        ),
      if (s.colindantesSensibles != null)
        _Bloque(
          etiqueta: l10n.proveedorNegociacionCuidar,
          texto: s.colindantesSensibles!,
        ),
      if (s.observaciones != null)
        _Bloque(
          etiqueta: l10n.proveedorNegociacionObservaciones,
          texto: s.observaciones!,
        ),
    ];
    return TarjetaPaginaCampo(
      key: const ValueKey('detalle-terreno'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, b) in bloques.indexed) ...[
            if (i > 0)
              Divider(height: EspaciadoCampo.xl, color: context.paleta.borde),
            b,
          ],
        ],
      ),
    );
  }
}

/// Etiqueta pequeña (12/700 secundaria) y texto en párrafo; se lee
/// «etiqueta: texto».
class _Bloque extends StatelessWidget {
  const _Bloque({
    required this.etiqueta,
    required this.texto,
    this.icono,
    this.aviso = false,
    this.claveTexto,
  });

  final String etiqueta;
  final String texto;
  final IconData? icono;
  final bool aviso;
  final Key? claveTexto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final colorIcono = aviso ? paleta.alerta : paleta.acentoTexto;
    return Semantics(
      container: true,
      label: '$etiqueta: $texto',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: EscalaPaginaCampo.rotuloGrupo(context)),
          const SizedBox(height: EspaciadoCampo.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icono != null) ...[
                Icon(icono, size: 20, color: colorIcono),
                const SizedBox(width: EspaciadoCampo.s),
              ],
              Expanded(
                child: Text(
                  texto,
                  key: claveTexto,
                  style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// El pie anclado: el resultado de ofertar o, si se puede, las dos salidas
/// (aceptar el precio del cliente en verde y «Ofertar» en ámbar). Con el
/// texto muy ampliado las dos acciones se apilan.
class _Pie extends StatelessWidget {
  const _Pie({
    required this.solicitud,
    required this.estado,
    required this.margen,
  });

  final SolicitudAbierta solicitud;
  final OfertarEstado estado;
  final double margen;

  /// El precio se elige en la pantalla de negociación (el selector −/+ con el
  /// total a la vista).
  Future<void> _ofertar(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          NegociacionPantalla(solicitudId: solicitud.id, solicitud: solicitud),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<OfertarCubit>();
    final enviando = estado.enviando;
    final Widget contenido;
    if (estado.estado == FaseOferta.enviada) {
      contenido = Semantics(
        liveRegion: true,
        child: AvisoMarketplace(
          mensaje: l10n.proveedorNegociacionOfertaEnviadaPorVes(
            FormatoMarketplace.bs(estado.oferta!.precioHa),
          ),
          icono: Icons.check_circle_rounded,
        ),
      );
    } else if (!solicitud.puedeOfertar) {
      contenido = AvisoMarketplace(
        mensaje: l10n.proveedorNegociacionNegociacionEstaSolicitudCerro,
        tono: TonoAviso.alerta,
      );
    } else {
      final aceptar = BotonSecundarioCampo(
        key: const ValueKey('detalle-aceptar'),
        enAcento: true,
        anchoCompleto: true,
        texto: l10n.proveedorNegociacionAceptarPor(
          FormatoMarketplace.bs(solicitud.precioHaPropuesto),
        ),
        onPressed: enviando
            ? null
            : () => cubit.ofertar(
                solicitudId: solicitud.id,
                tipo: TipoOferta.aceptaPropuesta,
              ),
      );
      final ofertar = BotonPrimarioCampo(
        key: const ValueKey('detalle-ofertar'),
        texto: l10n.pilotoDetalleOfertar,
        icono: Icons.local_offer_outlined,
        anchoCompleto: true,
        cargando: enviando,
        onPressed: () => _ofertar(context),
      );
      final apilado = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      contenido = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (estado.mensaje != null) ...[
            Semantics(
              liveRegion: true,
              child: estado.sinRed
                  ? BannerSinSenalCampo(mensaje: estado.mensaje!)
                  : AvisoMarketplace(
                      mensaje: estado.mensaje!,
                      tono: TonoAviso.error,
                    ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
          if (apilado) ...[
            ofertar,
            const SizedBox(height: EspaciadoCampo.s),
            aceptar,
          ] else
            Row(
              children: [
                Expanded(child: aceptar),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(child: ofertar),
              ],
            ),
        ],
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paleta.fondo,
        border: Border(top: BorderSide(color: paleta.borde)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            margen,
            EspaciadoCampo.m,
            margen,
            EspaciadoCampo.m,
          ),
          child: contenido,
        ),
      ),
    );
  }
}
