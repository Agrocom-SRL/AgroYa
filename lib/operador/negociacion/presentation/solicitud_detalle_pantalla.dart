import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/hoja_cuenta_en_revision.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/cifras_negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/estado_ya_no_disponible.dart';
import 'package:agroya/operador/negociacion/presentation/fotos_solicitud_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/hoja_aceptar_precio.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_lote_completo_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/ofertar_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// El detalle de una solicitud abierta antes de ofertar: el mapa del lote (o
/// la foto del cultivo) a sangre con la hoja que sube encima y, en el orden en
/// que se decide el precio, la urgencia, el título y el lugar; el precio del
/// cliente con su total; lo que pide y el terreno en filas con ícono
/// separadas por líneas finas; el estado de
/// las ofertas.
///
/// Abajo, anclada, solo las dos acciones: «Ofertar» (la principal, ámbar,
/// abre el precio por hectárea con su nota «¿Por qué este precio?») y, con
/// contorno, aceptar el precio del cliente (abre una hoja con la misma nota
/// opcional). Ofertar necesita red (ADR 0016). Antes de adjudicar no se
/// muestra nada del cliente: ni nombre, ni teléfono, ni documento, ni
/// dirección.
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

  /// La solicitud ya no está abierta (404 al recargar por el bus).
  bool _ausente = false;

  Future<SolicitudAbierta> _pedir() =>
      context.read<MercadoRepositorio>().detalle(widget.solicitud.id);

  /// Recarga en silencio ante un cambio: si el mercado ya no la tiene, pasa
  /// al trabajo del proveedor o dice que ya no está disponible.
  Future<void> _recargar() async {
    final id = widget.solicitud.id;
    final mercado = context.read<MercadoRepositorio>();
    final contratos = context.read<ContratosRepositorio?>();
    try {
      final nuevo = await mercado.detalle(id);
      if (!mounted) return;
      setState(() {
        _detalle = Future.value(nuevo);
      });
    } on OperacionRechazada catch (e) {
      if (e.codigo != 404) return;
      Contrato? trabajo;
      try {
        trabajo = await contratos?.trabajoPorSolicitud(id);
      } on FallaMarketplace {
        trabajo = null;
      }
      if (!mounted) return;
      if (trabajo == null) {
        setState(() => _ausente = true);
        return;
      }
      final destino = trabajo;
      unawaited(
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ContratoPantalla(contrato: destino),
          ),
        ),
      );
    } on FallaMarketplace {
      // Se conserva lo que ya se ve.
    }
  }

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
    if (_ausente) {
      return Scaffold(
        backgroundColor: paleta.fondo,
        body: const SafeArea(child: EstadoYaNoDisponible()),
      );
    }
    return SuscripcionASolicitud(
      solicitudId: widget.solicitud.id,
      alRecargar: (_) => _recargar(),
      child: Scaffold(
        backgroundColor: paleta.fondo,
        body: FutureBuilder<SolicitudAbierta>(
          future: _detalle,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final sinRed = snapshot.error is SinConexion;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // La cabecera de pasto de las páginas del operador (sólida en
                  // el oscuro de campo), con solo el título en la banda.
                  CabeceraVerdeCampo(
                    titulo:
                        widget.solicitud.lugar ??
                        l10n.proveedorNegociacionSolicitud,
                    alVolver: () => Navigator.of(context).maybePop(),
                    etiquetaVolver: l10n.proveedorNegociacionVolver,
                    ladoVolver: ladoTactilOperador(context),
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
      ),
    );
  }
}

/// Alto del mapa (o la foto) a sangre sobre el que sube la hoja.
const double _altoHeroe = 240;

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.solicitud,
    required this.cargandoDetalle,
    required this.ahora,
  });

  final SolicitudAbierta solicitud;
  final bool cargandoDetalle;
  final DateTime ahora;

  /// El lote que dibuja el mapa: el terreno del detalle o, mientras no llega
  /// (o si no trae contorno), un punto con el centro que entrega la lista, de
  /// modo que el marcador de la propiedad se vea antes de ofertar.
  Lote? get _lote {
    final terreno = solicitud.terreno;
    if (terreno != null && terreno.poligono.isNotEmpty) return terreno;
    final centro = solicitud.centro;
    if (centro == null) return null;
    return Lote(
      id: 'punto-${solicitud.id}',
      nombre: solicitud.lugar ?? '',
      ubicacion: solicitud.lugar ?? CatalogoUbicaciones.sinIndicar,
      cultivo: solicitud.cultivo ?? '',
      hectareas: solicitud.hectareas,
      poligono: [centro],
    );
  }

  void _verMapa(BuildContext context, Lote lote) =>
      MapaLoteCompletoPantalla.abrir(
        context,
        lote: lote,
        centro: solicitud.ubicacion,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final insignias = insigniasDeSolicitud(context, s, ahora: ahora);
    final cultivo = cultivoVisible(s.cultivo);
    final lugar = [?s.lugar, ?s.macrorregion?.etiqueta].join(' · ');
    final lote = _lote;
    final nombrePropiedad = s.terreno?.nombre.trim() ?? '';
    final cuerpo = <Widget>[
      if (insignias.isNotEmpty) ...[
        Wrap(
          spacing: EspaciadoCampo.xs,
          runSpacing: EspaciadoCampo.xs,
          children: insignias,
        ),
        const SizedBox(height: EspaciadoCampo.m),
      ],
      // El nombre de la propiedad, a la vista; mientras llega el detalle, un
      // esqueleto (nunca un texto inventado).
      if (cargandoDetalle) ...[
        const EsqueletoCampo(
          key: ValueKey('detalle-propiedad-esqueleto'),
          ancho: 180,
          alto: 22,
        ),
        const SizedBox(height: EspaciadoCampo.xs),
      ] else if (nombrePropiedad.isNotEmpty) ...[
        Semantics(
          header: true,
          child: Text(
            nombrePropiedad,
            key: const ValueKey('detalle-propiedad-nombre'),
            style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.xs),
      ],
      Semantics(
        header: true,
        child: Text(
          cultivo == null
              ? l10n.proveedorNegociacionSolicitudAbierta
              : l10n.proveedorNegociacionLote(cultivo.toLowerCase()),
          style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
        ),
      ),
      if (lugar.isNotEmpty) ...[
        const SizedBox(height: EspaciadoCampo.xs),
        Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.place_outlined,
                size: 18,
                color: paleta.textoSecundario,
              ),
            ),
            const SizedBox(width: EspaciadoCampo.xs),
            Expanded(
              child: Text(lugar, style: EscalaPaginaCampo.secundario(context)),
            ),
          ],
        ),
      ],
      if (lote != null) ...[
        const SizedBox(height: EspaciadoCampo.m),
        Align(
          alignment: Alignment.centerLeft,
          child: BotonAbrirEnMapsCampo(
            punto: lote.centro,
            anchoCompleto: false,
          ),
        ),
      ],
      const SizedBox(height: EspaciadoCampo.l),
      _Precio(solicitud: s),
      const SizedBox(height: EspaciadoCampo.xl),
      _Titulo(l10n.operadorDetalleQuePide),
      _QuePide(solicitud: s),
      const SizedBox(height: EspaciadoCampo.xl),
      _Titulo(l10n.operadorDetalleElTerreno),
      _Terreno(solicitud: s),
      const SizedBox(height: EspaciadoCampo.l),
      if (cargandoDetalle)
        const EsqueletoCampo(alto: 120, radio: RadioCampo.media)
      else
        VisorFotosTerreno(fotos: s.terreno?.fotos ?? const []),
      if (!cargandoDetalle && (s.terreno?.fotos.length ?? 0) > 1) ...[
        const SizedBox(height: EspaciadoCampo.s),
        BotonSecundarioCampo(
          key: const ValueKey('ver-todas-las-fotos'),
          texto: l10n.galeriaVerTodas(s.terreno!.fotos.length),
          anchoCompleto: true,
          onPressed: () => FotosSolicitudPantalla.abrir(context, s.id),
        ),
      ],
      const SizedBox(height: EspaciadoCampo.l),
      Divider(height: 1, color: paleta.borde),
      const SizedBox(height: EspaciadoCampo.m),
      _EstadoOfertas(solicitud: s),
      const SizedBox(height: EspaciadoCampo.m),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(width: EspaciadoCampo.s),
          Expanded(
            child: Text(
              l10n.proveedorNegociacionContactoConClienteLlega,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ),
        ],
      ),
    ];

    final heroe = lote != null
        ? MapaLote(lotes: [lote], seleccionado: lote, interactivo: false)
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
                      // Volver y ampliar: círculos de 56, el objetivo táctil
                      // del operador con guantes, también en el modo campo.
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(EspaciadoCampo.m),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ControlMapaCampo(
                                key: const ValueKey('detalle-volver'),
                                icono: Icons.arrow_back_rounded,
                                tooltip: l10n.proveedorNegociacionVolver,
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                lado: ObjetivoTactilCampo.guantes,
                              ),
                              const Spacer(),
                              if (lote != null)
                                ControlMapaCampo(
                                  key: const ValueKey('mapa-expandir'),
                                  icono: Icons.open_in_full_rounded,
                                  tooltip: l10n.mapaExpandir,
                                  onPressed: () => _verMapa(context, lote),
                                  lado: ObjetivoTactilCampo.guantes,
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

/// Lo que propone el cliente: el precio por hectárea como la cifra de la
/// pantalla (mono, en el color del texto) y, debajo, el total con sus
/// hectáreas. Superficie neutra; el ámbar queda para la acción. Si el cliente
/// explicó su precio, va debajo, separado por una línea fina.
class _Precio extends StatelessWidget {
  const _Precio({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    return MergeSemantics(
      child: DecoratedBox(
        key: const ValueKey('detalle-propuesta'),
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          border: Border.all(color: paleta.bordeTarjeta),
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.operadorOfertarPrecioCliente,
                style: EscalaPaginaCampo.rotuloGrupo(context),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CifraCampo(
                  key: const ValueKey('detalle-precio-cliente'),
                  valor: CifrasNegociacion.bsHa(s.precioHaPropuesto),
                  prefijo: 'Bs',
                  unidad: '/ha',
                  estilo: TipografiaCampo.cifraGrande,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                l10n.proveedorNegociacionPrecioClienteDetalle(
                  CifrasNegociacion.bs(s.montoPropuesto),
                  FormatoMarketplace.hectareas(s.hectareas),
                ),
                style: EscalaPaginaCampo.secundario(context),
              ),
              if (s.justificacionPrecio != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: EspaciadoCampo.m,
                  ),
                  child: Divider(height: 1, color: paleta.borde),
                ),
                Text(
                  l10n.proveedorNegociacionJustificacionCliente,
                  style: EscalaPaginaCampo.rotuloGrupo(context),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  s.justificacionPrecio!,
                  key: const ValueKey('justificacion-cliente'),
                  style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Cuántas ofertas tiene la solicitud (nunca sus precios).
class _EstadoOfertas extends StatelessWidget {
  const _EstadoOfertas({required this.solicitud});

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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.groups_outlined,
            size: 18,
            color: paleta.textoSecundario,
          ),
        ),
        const SizedBox(width: EspaciadoCampo.s),
        Expanded(
          child: Text(
            ofertas,
            key: const ValueKey('detalle-ofertas-vigentes'),
            style: EscalaPaginaCampo.secundario(context),
          ),
        ),
      ],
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
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.xs),
      child: Semantics(
        header: true,
        child: Text(texto, style: EscalaPaginaCampo.tituloSeccion(context)),
      ),
    );
  }
}

/// Filas de datos sin caja: cada una con su ícono, separadas por una línea
/// fina.
class _ListaDatos extends StatelessWidget {
  const _ListaDatos({required this.filas, super.key});

  final List<_FilaDato> filas;

  @override
  Widget build(BuildContext context) {
    final borde = context.paleta.borde;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, f) in filas.indexed) ...[
          if (i > 0) Divider(height: 1, color: borde),
          f,
        ],
      ],
    );
  }
}

/// Una fila de dato: ícono, etiqueta y valor. Los datos cortos van en una
/// línea («Superficie … 40 ha»); los párrafos o con el texto muy ampliado,
/// la etiqueta arriba y el valor debajo. Se lee «etiqueta: valor».
class _FilaDato extends StatelessWidget {
  const _FilaDato({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    this.largo = false,
    this.aviso = false,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;

  /// Un párrafo: va debajo de la etiqueta.
  final bool largo;

  /// Resalta el ícono como advertencia (acceso difícil).
  final bool aviso;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final apilada = largo || MediaQuery.textScalerOf(context).scale(10) > 13;
    final nombre = Text(etiqueta, style: EscalaPaginaCampo.secundario(context));
    final dato = Text(
      valor,
      textAlign: apilada ? TextAlign.start : TextAlign.end,
      style: apilada
          ? TipografiaCampo.cuerpo.copyWith(color: paleta.texto)
          : TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
    );
    return Semantics(
      container: true,
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icono,
              size: 20,
              color: aviso ? paleta.alerta : paleta.textoSecundario,
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: apilada
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        nombre,
                        const SizedBox(height: EspaciadoCampo.xs / 2),
                        dato,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(child: nombre),
                        const SizedBox(width: EspaciadoCampo.m),
                        Expanded(child: dato),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que pide el cliente: superficie, cultivo, aplicación, producto y fechas.
/// La urgencia no se repite aquí: ya va arriba.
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
    return _ListaDatos(
      key: const ValueKey('detalle-que-pide'),
      filas: [
        _FilaDato(
          icono: Icons.crop_square_rounded,
          etiqueta: l10n.operadorDetalleSuperficie,
          valor: FormatoMarketplace.hectareas(s.hectareas),
        ),
        if (cultivo != null)
          _FilaDato(
            icono: Icons.grass_rounded,
            etiqueta: l10n.operadorDetalleCultivo,
            valor: cultivo,
          ),
        if (s.tipoAplicacion != null)
          _FilaDato(
            icono: Icons.flight_rounded,
            etiqueta: l10n.proveedorNegociacionAplicacion,
            valor: _capitalizar(s.tipoAplicacion!.replaceAll('_', ' ')),
          ),
        if (s.productoIndicado != null)
          _FilaDato(
            icono: Icons.science_outlined,
            etiqueta: l10n.proveedorNegociacionProducto,
            valor: s.productoIndicado!,
          ),
        if (s.aportaProducto != null)
          _FilaDato(
            icono: Icons.inventory_2_outlined,
            etiqueta: l10n.proveedorNegociacionPoneProducto,
            valor: s.aportaProducto == 'cliente'
                ? l10n.proveedorNegociacionCliente
                : l10n.proveedorNegociacionTu,
          ),
        if (s.ventanaDesde != null && s.ventanaHasta != null)
          _FilaDato(
            icono: Icons.event_outlined,
            etiqueta: l10n.proveedorNegociacionFechaDeseada,
            valor: l10n.proveedorNegociacionAl(
              FormatoMarketplace.fechaCorta(s.ventanaDesde!),
              FormatoMarketplace.fechaCorta(s.ventanaHasta!),
            ),
          ),
        if (s.venceEn != null)
          _FilaDato(
            icono: Icons.schedule_rounded,
            etiqueta: l10n.proveedorNegociacionAbiertaHasta,
            valor: FormatoMarketplace.fechaLarga(s.venceEn!),
          ),
      ],
    );
  }
}

/// El estado del terreno y, como filas de texto, cómo llegar, qué cuidar y las
/// observaciones del cliente.
class _Terreno extends StatelessWidget {
  const _Terreno({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    return _ListaDatos(
      key: const ValueKey('detalle-terreno'),
      filas: [
        _FilaDato(
          icono: s.accesoDificil
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline_rounded,
          etiqueta: l10n.proveedorNegociacionEstadoDelTerreno,
          valor: s.accesoDificil
              ? l10n.proveedorNegociacionAccesoDificil
              : l10n.proveedorNegociacionAccesoNormal,
          aviso: s.accesoDificil,
        ),
        if (s.referenciasAcceso != null)
          _FilaDato(
            icono: Icons.alt_route_rounded,
            etiqueta: l10n.proveedorNegociacionComoLlegar,
            valor: s.referenciasAcceso!,
            largo: true,
          ),
        if (s.colindantesSensibles != null)
          _FilaDato(
            icono: Icons.shield_outlined,
            etiqueta: l10n.proveedorNegociacionCuidar,
            valor: s.colindantesSensibles!,
            largo: true,
          ),
        if (s.observaciones != null)
          _FilaDato(
            icono: Icons.notes_rounded,
            etiqueta: l10n.proveedorNegociacionObservaciones,
            valor: s.observaciones!,
            largo: true,
          ),
      ],
    );
  }
}

/// El pie anclado: el resultado de ofertar o, si se puede, solo las dos
/// acciones (aceptar el precio del cliente, con contorno, y «Ofertar», la
/// principal en ámbar). Con el texto muy ampliado se apilan.
class _Pie extends StatelessWidget {
  const _Pie({
    required this.solicitud,
    required this.estado,
    required this.margen,
  });

  final SolicitudAbierta solicitud;
  final OfertarEstado estado;
  final double margen;

  /// La cuenta en revisión ve el detalle pero no oferta (ADR 0058): lo dice
  /// el servidor (`puede_ofertar` de `mis-datos`). Si no puede, la hoja lo
  /// explica y lleva al Estado de cuenta. Sin dato (sin red), deja seguir: el
  /// servidor responde `403 cuenta_no_aprobada` si corresponde.
  Future<bool> _puedeOfertar(BuildContext context) async {
    final repo = context.read<EstadoCuentaRepositorio?>();
    if (repo == null) return true;
    final EstadoCuenta cuenta;
    try {
      cuenta = await repo.cargar();
    } on Object {
      return true;
    }
    if (cuenta.puedeOfertar || !context.mounted) return cuenta.puedeOfertar;
    await mostrarHojaCuentaEnRevision(
      context,
      detalle: AppLocalizations.of(context).cuentaEnRevisionOfertar,
      alVerEstado: () => unawaited(EstadoCuentaPantalla.abrir(context)),
    );
    return false;
  }

  /// El precio se elige en la pantalla de negociación (el selector −/+ con el
  /// total a la vista y la nota «¿Por qué este precio?»).
  Future<void> _ofertar(BuildContext context) async {
    if (!await _puedeOfertar(context) || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NegociacionPantalla(
          solicitudId: solicitud.id,
          solicitud: solicitud,
        ),
      ),
    );
  }

  /// Aceptar el precio del cliente: la hoja pide la nota opcional y confirma.
  Future<void> _aceptar(BuildContext context) async {
    if (!await _puedeOfertar(context) || !context.mounted) return;
    final cubit = context.read<OfertarCubit>();
    final nota = await pedirNotaAlAceptar(context, solicitud: solicitud);
    if (nota == null) return;
    await cubit.ofertar(
      solicitudId: solicitud.id,
      tipo: TipoOferta.aceptaPropuesta,
      justificacionPrecio: nota,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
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
        texto: l10n.proveedorNegociacionAceptarPrecio(
          CifrasNegociacion.bsHa(solicitud.precioHaPropuesto),
        ),
        onPressed: enviando ? null : () => _aceptar(context),
      );
      final ofertar = BotonPrimarioCampo(
        key: const ValueKey('detalle-ofertar'),
        texto: l10n.operadorDetalleOfertar,
        icono: Icons.local_offer_outlined,
        anchoCompleto: true,
        enviando: enviando,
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
