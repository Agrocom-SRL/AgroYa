import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:decimal/decimal.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/operador/negociacion/presentation/observaciones_cliente.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/disposicion_lotes.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/fila_dato_solicitud.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show FotoTerreno;
import 'package:agroya/nucleo/marketplace/precio/presentation/campo_justificacion_precio.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/aviso_trabajo_en_marcha.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/dron_de_trabajo.dart';
import 'package:agroya/operador/negociacion/presentation/cifras_negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/estado_ya_no_disponible.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// La negociación con el cliente (pantalla 15), con el lenguaje del
/// cliente: cabecera de pasto «Negociación» con la solicitud, el último
/// precio del cliente bien visible en su tarjeta ámbar tenue
/// (`TarjetaPrecioContraparteCampo`), una sola indicación de ronda y turno
/// (`IndicadorRondasCampo`), el historial de ofertas a ancho completo
/// (`HistorialRondasCampo`) y, si es tu turno, tu precio
/// (selector −/+ y el total en su tarjeta clara, solo como vista previa: el
/// monto real lo calcula el servidor). Abajo, anclada, una sola acción
/// principal ámbar: aceptar si dejaste el precio del cliente, contraofertar
/// si lo cambiaste (aceptar queda como secundaria en verde).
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
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => NegociacionCubit(
            context.read<MercadoRepositorio>(),
            context.read<NegociacionRepositorio>(),
            l10n,
            solicitudId: solicitudId,
            contratos: context.read<ContratosRepositorio?>(),
            solicitud: solicitud,
          )..cargar(),
        ),
        BlocProvider(
          create: (context) =>
              DronDeTrabajoCubit(context.read<DronesRepositorio?>()),
        ),
      ],
      child: MarcaPantallaAbierta(
        solicitudId: solicitudId,
        pantalla: PantallaDeSolicitud.negociacion,
        child: Builder(
          builder: (context) => SuscripcionASolicitud(
            solicitudId: solicitudId,
            alRecargar: (_) => context.read<NegociacionCubit>().refrescar(),
            child: const _Vista(),
          ),
        ),
      ),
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
      listenWhen: (a, b) =>
          (a.bloqueo == null && b.bloqueo != null) ||
          (a.enviado != b.enviado && b.enviado != null) ||
          (a.fase != b.fase && b.fase == FaseNegociacion.trabajo),
      listener: (context, estado) {
        if (estado.bloqueo case final mensaje?) {
          unawaited(mostrarCuentaBloqueada(context, mensaje));
          return;
        }
        final trabajo = estado.trabajo;
        if (estado.fase == FaseNegociacion.trabajo && trabajo != null) {
          // Ya se adjudicó: la negociación no existe; se pasa al trabajo.
          unawaited(
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => ContratoPantalla(contrato: trabajo),
              ),
            ),
          );
          return;
        }
        HapticaCampo.confirmacion();
      },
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

/// La cabecera de pasto de las páginas del Perfil, con un título corto en
/// una línea («Negociación») y la solicitud debajo. El precio del
/// cliente no va apretado aquí: va arriba del cuerpo, en su tarjeta.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = estado.solicitud;
    return CabeceraVerdeCampo(
      titulo: l10n.proveedorNegociacionTitulo,
      subtitulo: s == null
          ? null
          : [
              s.lugar ?? l10n.proveedorNegociacionSolicitud,
              FormatoMarketplace.hectareas(s.hectareas),
            ].join(' · '),
      alVolver: () => Navigator.of(context).maybePop(),
      etiquetaVolver: l10n.proveedorNegociacionVolver,
      ladoVolver: ladoTactilOperador(context),
      conPasto: true,
      // Con el banner de red arriba, la barra de estado ya está ocupada.
      bajoBarraEstado: !estado.sinRed,
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado, required this.justificacion});

  final NegociacionEstado estado;
  final TextEditingController justificacion;

  /// Abre el chat de esta solicitud con el precio del cliente citado en el
  /// campo, listo para editar.
  void _preguntar(BuildContext context, RondaVista ronda) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatConClientePantalla(
            solicitudId: estado.solicitud!.id,
            textoInicial: CitaDeOferta.texto(
              l10n,
              precioHa: ronda.precioHa,
              justificacion: ronda.justificacion,
            ),
          ),
        ),
      ),
    );
  }

  /// Lo que hay que saber del lote para decidir el precio: las observaciones
  /// del cliente, los obstáculos y la disposición de los lotes.
  static List<Widget> _delCliente(AppLocalizations l10n, SolicitudAbierta s) {
    final filas = [
      ?filaObstaculos(l10n, s.limpieza),
      ?filaDisposicionLotes(l10n, s.disposicionLotes),
    ];
    return [
      if (s.detalleHectareas case final texto?) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        DetalleHectareas(texto),
      ],
      if (s.observaciones case final texto?) ...[
        const SizedBox(height: EspaciadoCampo.xl),
        ObservacionesCliente(texto),
      ],
      if (filas.isNotEmpty) ...[
        const SizedBox(height: EspaciadoCampo.l),
        ListaDatosSolicitud(filas: filas),
      ],
    ];
  }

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
            EsqueletoCampo(alto: 48, radio: RadioCampo.chip),
            SizedBox(height: EspaciadoCampo.l),
            EsqueletoCampo(alto: 152, radio: RadioCampo.cuadro),
            SizedBox(height: EspaciadoCampo.l),
            EsqueletoCampo(alto: 112, radio: RadioCampo.cuadro),
          ],
        );
      case FaseNegociacion.sinRed:
        // Sin ListView: con alto acotado el estado deja «Reintentar» al pie.
        return EstadoErrorMarketplace(
          sinConexion: true,
          tablaSinRed: true,
          titulo: l10n.proveedorNegociacionSinConexion,
          detalle: l10n.proveedorNegociacionNegociarEntreDosPersonas,
          onReintentar: cubit.cargar,
        );
      case FaseNegociacion.trabajo:
        return const SizedBox.shrink();
      case FaseNegociacion.yaNoDisponible:
        return const EstadoYaNoDisponible();
      case FaseNegociacion.error:
        return EstadoErrorMarketplace(
          titulo: l10n.proveedorNegociacionPudimosAbrirNegociacion,
          detalle:
              estado.mensaje ?? l10n.proveedorNegociacionIntentaNuevoMomento,
          onReintentar: cubit.cargar,
        );
      case FaseNegociacion.lista:
        final conPrecio =
            estado.esMiTurno &&
            !estado.esDefinitiva &&
            !estado.bloqueadaPorTrabajo;
        // Lo último que dijo el cliente: la cifra que se responde.
        RondaVista? delCliente;
        for (final r in estado.rondas) {
          if (!r.delOperador) delCliente = r;
        }
        return ListView(
          key: const ValueKey('negociacion-desplazable'),
          padding: relleno,
          children: [
            if (delCliente != null) ...[
              TarjetaPrecioContraparteCampo(
                key: const ValueKey('negociacion-precio-cliente'),
                titulo: l10n.operadorOfertarPrecioCliente,
                moneda: 'Bs',
                cifra: CifrasNegociacion.bsHa(delCliente.precioHa),
                unidad: '/ha',
                detalle: estado.hectareas == null
                    ? null
                    : l10n.proveedorNegociacionPrecioClienteDetalle(
                        CifrasNegociacion.bs(delCliente.total),
                        FormatoMarketplace.hectareas(estado.hectareas!),
                      ),
              ),
              // Solo si el servidor dice que hay conversación: la app no
              // decide el cupo ni la cola.
              if (estado.solicitud?.estadoCola?.permiteConversar ?? false) ...[
                const SizedBox(height: EspaciadoCampo.m),
                BotonPreguntarPrecio(
                  key: const ValueKey('negociacion-preguntar-precio'),
                  onPressed: () => _preguntar(context, delCliente!),
                ),
              ],
              const SizedBox(height: EspaciadoCampo.xl),
            ],
            _Rondas(estado: estado),
            const SizedBox(height: EspaciadoCampo.xl),
            Semantics(
              header: true,
              child: Text(
                l10n.proveedorNegociacionHistorial,
                style: TipografiaCampo.etiqueta.copyWith(
                  color: context.paleta.textoSecundario,
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            HistorialRondasCampo(
              key: const ValueKey('negociacion-historial'),
              rondas: [
                for (final r in estado.rondas)
                  RondaHistorialCampo(
                    numero: r.numero,
                    autor: r.delOperador
                        ? AutorRonda.operador
                        : AutorRonda.cliente,
                    quien: r.delOperador
                        ? l10n.proveedorNegociacionQuienTu
                        : l10n.proveedorNegociacionQuienCliente,
                    precioHa: CifrasNegociacion.bsHa(r.precioHa),
                    total: CifrasNegociacion.bs(r.total),
                    detalle: r.publicado
                        ? l10n.proveedorNegociacionPublicado
                        : null,
                    nota: r.justificacion ?? r.nota,
                  ),
              ],
            ),
            _AvisoEstado(estado: estado),
            if (conPrecio) ...[
              const SizedBox(height: EspaciadoCampo.xl),
              _Precio(estado: estado, justificacion: justificacion),
              // Solo la oferta nueva admite elegir dron.
              if (estado.pendiente == null) ...[
                const SizedBox(height: EspaciadoCampo.l),
                const FilaDronDeTrabajo(),
              ],
            ],
            if (estado.solicitud case final s?) ..._delCliente(l10n, s),
            // Las fotos van al final: el precio y la acción van primero.
            if (estado.solicitud?.terreno?.fotos.isNotEmpty ?? false) ...[
              const SizedBox(height: EspaciadoCampo.xl),
              _FotosTerreno(fotos: estado.solicitud!.terreno!.fotos),
            ],
          ],
        );
    }
  }
}

/// Las fotos del terreno que subió el cliente, en el mosaico común: ayudan a
/// decidir el precio. Solo el estado del terreno, sin datos de la persona.
class _FotosTerreno extends StatelessWidget {
  const _FotosTerreno({required this.fotos});

  final List<FotoTerreno> fotos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.terrenosFotosDelTerreno,
            style: TipografiaCampo.etiqueta.copyWith(
              color: context.paleta.textoSecundario,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        GaleriaTerreno(
          key: const ValueKey('negociacion-fotos-terreno'),
          fotos: fotos,
          aspecto: 1.6,
        ),
      ],
    );
  }
}

/// La única indicación de ronda y turno: «Ronda 2 de 5», la pastilla
/// «Tu turno» si te toca y la barra de segmentos. En la penúltima y en la
/// última ronda, una línea breve lo aclara.
class _Rondas extends StatelessWidget {
  const _Rondas({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ronda = estado.rondaActual;
    const total = NegociacionEstado.rondasMaximas;
    final turno = estado.esMiTurno;
    final nota = !turno
        ? null
        : estado.esDefinitiva || ronda >= total
        ? l10n.proveedorNegociacionNotaFinal
        : ronda == total - 1
        ? l10n.proveedorNegociacionNotaPenultima(total)
        : null;
    return IndicadorRondasCampo(
      key: const ValueKey('negociacion-rondas'),
      titulo: l10n.proveedorNegociacionRonda(ronda, total),
      ronda: ronda,
      total: total,
      // Con la oferta enviada o la negociación cerrada nadie "tiene el
      // turno" en el operador: ni pastilla ni segmento ámbar.
      etiquetaTurno: turno ? l10n.proveedorNegociacionTuTurno : null,
      nota: nota,
      semantica: l10n.proveedorNegociacionRondaSemantica(
        ronda,
        total,
        turno ? l10n.proveedorNegociacionEsTuTurno : '',
      ),
    );
  }
}

/// Lo que pasó o lo que se espera cuando no es tu turno (esperando al
/// cliente, aceptada, rechazada, retirada, cerrada), a ancho completo bajo
/// el historial, en green-100 con su ícono. Con tu turno no dice nada: ya
/// lo dicen la pastilla y el pie.
class _AvisoEstado extends StatelessWidget {
  const _AvisoEstado({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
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
      _ when estado.retiradaPorOtroTrato => (
        l10n.operadorOfertaRetiradaPorOtroTrato,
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
      _ => (null, null),
    };
    if (texto == null) return const SizedBox.shrink();
    final tinta = paleta.sobreAcentoContenedor;
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.l),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: texto,
        excludeSemantics: true,
        child: DecoratedBox(
          key: const ValueKey('negociacion-aviso'),
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            borderRadius: BorderRadius.circular(RadioCampo.media),
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, size: 18, color: tinta),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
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

/// El selector tiene el último precio del cliente: la acción principal es
/// aceptarlo. Solo compara lo que se muestra; no decide nada de la
/// negociación.
bool _conPrecioDelCliente(NegociacionEstado estado) {
  final aceptable = estado.precioDelCliente;
  return aceptable != null && estado.precio == aceptable.toBigInt().toInt();
}

/// Lo escrito con el teclado: bolivianos enteros, leídos como `Decimal`
/// (nunca `double`). Vacío o ilegible no cambia nada; el servidor valida.
void _escrito(NegociacionCubit cubit, String texto) {
  final valor = Decimal.tryParse(texto.trim().replaceAll(',', '.'));
  if (valor == null) return;
  cubit.cambiarPrecio(valor.truncate().toBigInt().toInt());
}

/// Tu precio: el selector −/+ del precio por hectárea en su caja con borde
/// del acento (solo la cifra en mono 36/700 y «Bs por hectárea» debajo),
/// el total estimado en su tarjeta clara y la justificación opcional. El
/// total es solo una vista previa (`Decimal`, nunca `double`): el monto
/// real lo calcula el servidor.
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
            l10n.operadorOfertarTuPrecio,
            style: TipografiaCampo.tituloSeccion.copyWith(color: paleta.texto),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        DecoratedBox(
          decoration: BoxDecoration(
            color: paleta.superficie,
            borderRadius: BorderRadius.circular(RadioCampo.cuadro),
            border: Border.all(color: paleta.acento, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            // Si el cliente cambia su precio, el campo se reconstruye con el
            // precio vigente del estado (el texto escrito no queda viejo).
            child: SelectorCantidadCampo(
              key: ValueKey(estado.precioDelCliente),
              valor: precio,
              etiqueta: l10n.proveedorNegociacionPrecioPorHectarea2,
              etiquetaMenos: l10n.operadorOfertarBajar,
              etiquetaMas: l10n.operadorOfertarSubir,
              minimo: Decimal.one,
              maximo: Decimal.fromInt(99999),
              unidad: l10n.proveedorNegociacionUnidadPrecio,
              lado: ladoTactilOperador(context),
              estiloValor: TipografiaCampo.cifraHeroe,
              expandido: true,
              formato: FormatoMarketplace.bsNumero,
              editable: true,
              textoInicial: estado.precio.toString(),
              claveCampo: const ValueKey('negociacion-precio'),
              formatoEdicion: (v) => v.toBigInt().toString(),
              onTexto: estado.enviando ? null : (t) => _escrito(cubit, t),
              onCambio: estado.enviando
                  ? null
                  : (v) => cubit.cambiarPrecio(v.toBigInt().toInt()),
            ),
          ),
        ),
        if (_conPrecioDelCliente(estado)) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            l10n.proveedorNegociacionCambiaPrecio,
            key: const ValueKey('negociacion-ayuda-precio'),
            textAlign: TextAlign.center,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ],
        const SizedBox(height: EspaciadoCampo.m),
        Semantics(
          liveRegion: true,
          child: TarjetaTotalCampo(
            key: const ValueKey('negociacion-total'),
            liviana: true,
            titulo: l10n.operadorOfertarTotalTitulo,
            claveCifra: const ValueKey('negociacion-total-cifra'),
            moneda: total == null ? null : 'Bs',
            cifra: total == null ? '—' : FormatoMarketplace.bsNumero(total),
            detalle: estado.hectareas == null
                ? null
                : l10n.proveedorNegociacionTotalDetalle(
                    FormatoMarketplace.hectareas(estado.hectareas!),
                    FormatoMarketplace.bsNumero(precio),
                  ),
            nota: l10n.negociacionNotaTotal,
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

/// El pie anclado, con una sola acción principal (ámbar, la del
/// marketplace). Con el precio del cliente en el selector, la principal es
/// «Aceptar Bs 121/ha» (bajo el selector, una línea dice cómo
/// contraofertar); si lo
/// cambiaste, la principal es «Contraofertar Bs X/ha» y aceptar queda como
/// secundaria en verde. Ronda final: aceptar y rechazar. Si ya no es tu
/// turno: volver y, mientras esperas, retirar tu oferta. Las dos acciones
/// van apiladas a ancho completo, la principal abajo, en la zona del
/// pulgar.
class _Pie extends StatelessWidget {
  const _Pie({required this.estado});

  final NegociacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NegociacionCubit>();
    final alto = ladoTactilOperador(context);
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final hecho = estado.enviado != null;
    Widget apilar(Widget secundaria, Widget principal) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        secundaria,
        const SizedBox(height: EspaciadoCampo.s),
        principal,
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
    // La oferta nueva sale con el dron elegido.
    String? dron() => context.read<DronDeTrabajoCubit>().state.elegidoId;
    final Widget acciones;
    if (estado.bloqueadaPorTrabajo) {
      acciones = const AvisoTrabajoEnMarcha();
    } else if (!estado.esMiTurno) {
      acciones = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BotonPrincipalMarketplace(
            texto: hecho
                ? l10n.proveedorNegociacionVerMisOfertas
                : l10n.proveedorNegociacionVolver,
            alto: alto,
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
          : l10n.proveedorNegociacionAceptarPrecio(
              CifrasNegociacion.bsHa(aceptable),
            );
      final alAceptar = estado.enviando || aceptable == null
          ? null
          : () => cubit.aceptar(dronId: dron());
      if (estado.esDefinitiva) {
        // Ronda final: aceptar es la acción principal y rechazar la otra.
        final aceptar = BotonPrincipalMarketplace(
          key: const ValueKey('negociacion-aceptar'),
          texto: textoAceptar,
          alto: alto,
          enviando: estado.enviando,
          textoEnviando: l10n.envioAceptando,
          onPressed: alAceptar,
        );
        acciones = estado.pendiente == null
            ? aceptar
            : apilar(
                destructivo(
                  l10n.proveedorNegociacionRechazar,
                  estado.enviando ? null : cubit.rechazar,
                ),
                aceptar,
              );
      } else if (_conPrecioDelCliente(estado)) {
        // Con su mismo precio solo cabe aceptar: es la principal (la línea
        // que explica cómo contraofertar va bajo el selector).
        acciones = BotonPrincipalMarketplace(
          key: const ValueKey('negociacion-aceptar'),
          texto: textoAceptar,
          alto: alto,
          enviando: estado.enviando,
          textoEnviando: l10n.envioAceptando,
          onPressed: alAceptar,
        );
      } else {
        final precio = FormatoMarketplace.bsNumero(
          Decimal.fromInt(estado.precio),
        );
        acciones = apilar(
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
                ? l10n.proveedorNegociacionReintentarPrecio(precio)
                : l10n.proveedorNegociacionContraofertarPrecio(precio),
            alto: alto,
            enviando: estado.enviando,
            onPressed: () => cubit.enviar(dronId: dron()),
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
              // El aviso del trabajo en marcha ya lo dice.
              if (estado.mensaje != null && !estado.bloqueadaPorTrabajo) ...[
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
