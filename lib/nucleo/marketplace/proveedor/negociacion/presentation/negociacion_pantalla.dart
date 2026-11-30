import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../precio/presentation/campo_justificacion_precio.dart';
import '../../../ui/boton_principal_marketplace.dart';
import '../../../ui/marketplace_ui.dart';
import '../domain/negociacion.dart';
import '../domain/negociacion_repositorios.dart';
import 'cifras_negociacion.dart';
import 'negociacion_cubit.dart';
import 'piezas_mercado.dart';

/// La negociación con el cliente como conversación (pantalla 15), con el
/// lenguaje del cliente: cabecera verde con el último precio del cliente,
/// la barra de rondas, cada ronda en una burbuja y, si es tu turno, el paso
/// de precio de «Publicar solicitud» (selector −/+ del precio por hectárea y
/// el total en su tarjeta verde, solo como vista previa: el monto real lo
/// calcula el servidor). Abajo, anclado, aceptar en verde y enviar tu precio
/// en ámbar.
///
/// Aceptar y negociar requieren red: son llamadas directas, sin outbox (ADR
/// 0016). Sin señal, la pantalla lo dice, conserva el precio y deja
/// reintentar.
class NegociacionPantalla extends StatelessWidget {
  const NegociacionPantalla({
    required this.solicitudId,
    this.solicitud,
    super.key,
  });

  final int solicitudId;

  /// La fila del mapa, si se viene de ahí: evita pedir el detalle.
  final SolicitudAbierta? solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => NegociacionCubit(
        context.read<MercadoRepositorio>(),
        context.read<NegociacionRepositorio>(),
        l10n,
        solicitudId: solicitudId,
        solicitud: solicitud,
      )..cargar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista();

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _justificacion = TextEditingController();

  @override
  void dispose() {
    _justificacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return BlocConsumer<NegociacionCubit, NegociacionEstado>(
      listenWhen: (a, b) => a.enviado != b.enviado && b.enviado != null,
      listener: (context, estado) => HapticaCampo.confirmacion(),
      builder: (context, estado) {
        return Scaffold(
          backgroundColor: paleta.fondo,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (estado.sinRed)
                BannerSinSenalCampo(
                  mensaje: l10n.proveedorNegociacionOfertarNecesitaRedPrecio,
                ),
              _Encabezado(estado: estado),
              Expanded(
                child: _Cuerpo(estado: estado, justificacion: _justificacion),
              ),
              if (estado.fase == FaseNegociacion.lista) _Pie(estado: estado),
            ],
          ),
        );
      },
    );
  }
}

/// La cabecera verde: «Negociación con el cliente», la solicitud y, a la
/// derecha, el último precio del cliente.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = estado.solicitud;
    final precioCliente = estado.precioDelCliente;
    return CabeceraVerdeCampo(
      titulo: l10n.proveedorNegociacionNegociacionConCliente,
      subtitulo: s == null
          ? null
          : [
              s.zona ?? l10n.proveedorNegociacionSolicitud,
              FormatoMarketplace.hectareas(s.hectareas),
            ].join(' · '),
      etiquetaDato: precioCliente == null
          ? null
          : l10n.pilotoOfertarPrecioCliente,
      dato: precioCliente == null
          ? null
          : l10n.pilotoOfertarPrecioClienteValor(
              FormatoMarketplace.bs(precioCliente),
            ),
      alVolver: () => Navigator.of(context).maybePop(),
      etiquetaVolver: l10n.proveedorNegociacionVolver,
      ladoVolver: ladoTactilPiloto(context),
      // Con el banner de red arriba, la barra de estado ya está ocupada.
      bajoBarraEstado: !estado.sinRed,
    );
  }
}

/// «Ronda 4 de 5» y cinco segmentos: hechos en el acento, el turno en ámbar y
/// los pendientes vacíos.
class _BarraRondas extends StatelessWidget {
  const _BarraRondas({
    required this.ronda,
    required this.total,
    required this.esTurno,
  });

  final int ronda;
  final int total;
  final bool esTurno;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      container: true,
      label: l10n.proveedorNegociacionRondaSemantica(
        ronda,
        total,
        esTurno ? l10n.proveedorNegociacionEsTuTurno : '',
      ),
      excludeSemantics: true,
      child: Row(
        children: [
          Text(
            l10n.proveedorNegociacionRonda(ronda, total),
            style: TipografiaCampo.tituloSeccion.copyWith(color: paleta.texto),
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Row(
              children: [
                for (var i = 1; i <= total; i++) ...[
                  if (i > 1) const SizedBox(width: EspaciadoCampo.xs),
                  Expanded(
                    child: Container(
                      height: EspaciadoCampo.s,
                      decoration: BoxDecoration(
                        color: i < ronda
                            ? paleta.acento
                            : (i == ronda && esTurno
                                  ? paleta.ambar
                                  : paleta.acentoContenedor),
                        borderRadius: BorderRadius.circular(RadioCampo.capsula),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado, required this.justificacion});

  final NegociacionEstado estado;
  final TextEditingController justificacion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<NegociacionCubit>();
    final lado = EspaciadoCampo.margenLateral(MediaQuery.sizeOf(context).width);
    final relleno = EdgeInsets.fromLTRB(
      lado,
      EspaciadoCampo.l,
      lado,
      EspaciadoCampo.xl,
    );
    switch (estado.fase) {
      case FaseNegociacion.cargando:
        return ListView(
          padding: relleno,
          children: const [
            EsqueletoCampo(alto: 112, radio: RadioCampo.tarjeta),
            SizedBox(height: EspaciadoCampo.m),
            EsqueletoCampo(alto: 112, radio: RadioCampo.tarjeta),
          ],
        );
      case FaseNegociacion.sinRed:
        return ListView(
          children: [
            EstadoErrorMarketplace(
              sinConexion: true,
              tablaSinRed: true,
              titulo: l10n.proveedorNegociacionSinConexion,
              detalle: l10n.proveedorNegociacionNegociarEntreDosPersonas,
              onReintentar: cubit.cargar,
            ),
          ],
        );
      case FaseNegociacion.error:
        return ListView(
          children: [
            EstadoErrorMarketplace(
              titulo: l10n.proveedorNegociacionPudimosAbrirNegociacion,
              detalle:
                  estado.mensaje ??
                  l10n.proveedorNegociacionIntentaNuevoMomento,
              onReintentar: cubit.cargar,
            ),
          ],
        );
      case FaseNegociacion.lista:
        final conPrecio = estado.esMiTurno && !estado.esDefinitiva;
        return ListView(
          key: const ValueKey('negociacion-desplazable'),
          padding: relleno,
          children: [
            _BarraRondas(
              ronda: estado.rondaActual,
              total: NegociacionEstado.rondasMaximas,
              // Con la oferta enviada o la negociación cerrada nadie
              // "tiene el turno" en el piloto: el segmento no se pinta ámbar.
              esTurno: estado.esMiTurno,
            ),
            const SizedBox(height: EspaciadoCampo.l),
            for (final r in estado.rondas)
              Padding(
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
                child: BurbujaNegociacionCampo(
                  autor: r.delPiloto ? AutorRonda.piloto : AutorRonda.cliente,
                  quien: r.delPiloto ? l10n.proveedorNegociacionTu2 : null,
                  ronda: r.numero,
                  precioPorHectarea: CifrasNegociacion.bsHa(r.precioHa),
                  total: CifrasNegociacion.bs(r.total),
                  nota: r.publicado
                      ? [
                          l10n.proveedorNegociacionPublicado,
                          ?r.justificacion,
                        ].join(' · ')
                      : r.justificacion ?? r.nota,
                  conBarra: false,
                ),
              ),
            _AvisoTurno(estado: estado),
            if (conPrecio) ...[
              const SizedBox(height: EspaciadoCampo.xl),
              _Precio(estado: estado, justificacion: justificacion),
            ],
          ],
        );
    }
  }
}

/// La frase que dice de quién es el turno y qué sigue.
class _AvisoTurno extends StatelessWidget {
  const _AvisoTurno({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final ronda = estado.rondaActual;
    final (texto, icono) = switch (estado) {
      _ when estado.enviado == 'adjudicada' => (
        l10n.proveedorNegociacionAceptasteSolicitudTuyaContacto,
        Icons.verified_rounded,
      ),
      _ when estado.enviado == 'rechazada' => (
        l10n.proveedorNegociacionRechazasteOfertaNegociacionCerro,
        Icons.block_rounded,
      ),
      _ when estado.enviado == 'retirada' => (
        l10n.proveedorNegociacionRetirasteOfertaNegociacionCerro,
        Icons.undo_rounded,
      ),
      _ when estado.esperaAlCliente => (
        l10n.proveedorNegociacionEsperandoClienteAvisamosCuando,
        Icons.hourglass_top_rounded,
      ),
      _ when estado.cerrada => (
        l10n.proveedorNegociacionEstaNegociacionCerroPuede,
        Icons.lock_outline_rounded,
      ),
      _ when estado.esDefinitiva || ronda >= NegociacionEstado.rondasMaximas =>
        (l10n.proveedorNegociacionTurnoRondaFinalAceptas, Icons.flag_rounded),
      _ when estado.esMiTurno => (
        ronda == NegociacionEstado.rondasMaximas - 1
            ? l10n.proveedorNegociacionTurnoDespuesSoloQueda(
                NegociacionEstado.rondasMaximas,
              )
            : l10n.proveedorNegociacionTurnoRonda(
                ronda,
                NegociacionEstado.rondasMaximas,
              ),
        Icons.bolt_rounded,
      ),
      _ => ('', Icons.info_outline_rounded),
    };
    if (texto.isEmpty) return const SizedBox.shrink();
    final turno = estado.esMiTurno;
    // Tu turno en ámbar (pide atención); lo demás en el verde tenue.
    final fondo = turno ? paleta.ambarContenedor : paleta.acentoContenedor;
    final tinta = turno
        ? paleta.sobreAmbarContenedor
        : paleta.sobreAcentoContenedor;
    return Semantics(
      container: true,
      liveRegion: true,
      label: texto,
      excludeSemantics: true,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(RadioCampo.media),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.m,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icono, size: 18, color: tinta),
                const SizedBox(width: EspaciadoCampo.s),
                Flexible(
                  child: Text(
                    texto,
                    style: TipografiaCampo.etiquetaCampo.copyWith(color: tinta),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El paso de precio con el lenguaje de «Publicar solicitud» del cliente: el
/// selector −/+ del precio por hectárea en su caja con borde del acento, el
/// total en la tarjeta verde y la justificación opcional. El total es solo
/// una vista previa (`Decimal`, nunca `double`): el monto real lo calcula el
/// servidor.
class _Precio extends StatelessWidget {
  const _Precio({required this.estado, required this.justificacion});

  final NegociacionEstado estado;
  final TextEditingController justificacion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NegociacionCubit>();
    final total = estado.total;
    final precio = Decimal.fromInt(estado.precio);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.pilotoOfertarTuPrecio,
            style: TipografiaCampo.tituloSeccion.copyWith(color: paleta.texto),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        DecoratedBox(
          decoration: BoxDecoration(
            color: paleta.superficie,
            borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
            border: Border.all(color: paleta.acento, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            child: SelectorCantidadCampo(
              key: const ValueKey('negociacion-precio'),
              valor: precio,
              etiqueta: l10n.proveedorNegociacionPrecioPorHectarea2,
              etiquetaMenos: l10n.pilotoOfertarBajar,
              etiquetaMas: l10n.pilotoOfertarSubir,
              minimo: Decimal.one,
              maximo: Decimal.fromInt(99999),
              prefijo: 'Bs',
              unidad: l10n.pilotoOfertarPorHectarea,
              lado: ladoTactilPiloto(context),
              estiloValor: TipografiaCampo.cifraHeroe,
              expandido: true,
              formato: FormatoMarketplace.bsNumero,
              onCambio: estado.enviando
                  ? null
                  : (v) => cubit.cambiarPrecio(v.toBigInt().toInt()),
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Semantics(
          liveRegion: true,
          child: TarjetaTotalCampo(
            key: const ValueKey('negociacion-total'),
            titulo: l10n.pilotoOfertarTotalTitulo,
            claveCifra: const ValueKey('negociacion-total-cifra'),
            cifra: total == null ? '—' : FormatoMarketplace.bs(total),
            detalle: estado.hectareas == null
                ? null
                : l10n.pilotoDetalleTotalCalculo(
                    FormatoMarketplace.hectareas(estado.hectareas!),
                    FormatoMarketplace.bs(precio),
                  ),
            nota: l10n.pilotoDetalleNotaTotal,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        CampoJustificacionPrecio(
          controller: justificacion,
          enabled: !estado.enviando,
          onChanged: cubit.cambiarJustificacion,
        ),
      ],
    );
  }
}

/// El pie anclado: aceptar el precio del cliente (verde) y enviar el tuyo
/// (ámbar, el CTA) o, si ya no es tu turno, volver y retirar tu oferta. Con
/// el texto muy ampliado las acciones se apilan, la principal arriba.
class _Pie extends StatelessWidget {
  const _Pie({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NegociacionCubit>();
    final alto = ladoTactilPiloto(context);
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final hecho = estado.enviado != null;
    final apilado = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    Widget fila(Widget secundaria, Widget principal) => apilado
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              principal,
              const SizedBox(height: EspaciadoCampo.s),
              secundaria,
            ],
          )
        : Row(
            children: [
              Expanded(child: secundaria),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(child: principal),
            ],
          );
    Widget destructivo(String texto, VoidCallback? accion) => TextButton(
      style: TextButton.styleFrom(
        minimumSize: Size.fromHeight(alto),
        foregroundColor: paleta.error,
      ),
      onPressed: accion,
      child: Text(texto),
    );
    final Widget acciones;
    if (!estado.esMiTurno) {
      acciones = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BotonPrincipalMarketplace(
            texto: hecho
                ? l10n.proveedorNegociacionVerMisOfertas
                : l10n.proveedorNegociacionVolver,
            alto: alto,
            tono: TonoBotonCampo.marca,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          if (estado.esperaAlCliente && estado.ofertaMia != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            destructivo(
              l10n.proveedorNegociacionRetirarOferta,
              estado.enviando ? null : cubit.retirar,
            ),
          ],
        ],
      );
    } else {
      final aceptable = estado.precioDelCliente;
      final textoAceptar = aceptable == null
          ? l10n.proveedorNegociacionAceptar2
          : l10n.proveedorNegociacionAceptar3(
              CifrasNegociacion.bsHa(aceptable),
            );
      final alAceptar = estado.enviando || aceptable == null
          ? null
          : cubit.aceptar;
      if (estado.esDefinitiva) {
        // Ronda final: aceptar es la acción principal y rechazar la otra.
        final aceptar = BotonPrincipalMarketplace(
          key: const ValueKey('negociacion-aceptar'),
          texto: textoAceptar,
          alto: alto,
          cargando: estado.enviando,
          onPressed: alAceptar,
        );
        acciones = estado.pendiente == null
            ? aceptar
            : fila(
                destructivo(
                  l10n.proveedorNegociacionRechazar,
                  estado.enviando ? null : cubit.rechazar,
                ),
                aceptar,
              );
      } else {
        acciones = fila(
          BotonSecundarioCampo(
            key: const ValueKey('negociacion-aceptar'),
            enAcento: true,
            anchoCompleto: true,
            texto: textoAceptar,
            onPressed: alAceptar,
          ),
          BotonPrincipalMarketplace(
            key: const ValueKey('negociacion-enviar'),
            texto: estado.sinRed
                ? l10n.proveedorNegociacionReintentar(estado.precio)
                : l10n.proveedorNegociacionEnviar(estado.precio),
            alto: alto,
            cargando: estado.enviando,
            onPressed: estado.precio == aceptable?.toBigInt().toInt()
                ? null
                : () => cubit.enviar(),
          ),
        );
      }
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (estado.mensaje != null) ...[
                Semantics(
                  liveRegion: true,
                  child: AvisoMarketplace(
                    mensaje: estado.mensaje!,
                    tono: estado.sinRed ? TonoAviso.alerta : TonoAviso.error,
                    icono: estado.sinRed ? Icons.wifi_off_rounded : null,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
              ],
              acciones,
            ],
          ),
        ),
      ),
    );
  }
}
