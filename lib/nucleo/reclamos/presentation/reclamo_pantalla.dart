import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../marketplace/ui/chip_estado_marketplace.dart';
import '../../marketplace/ui/estado_error_marketplace.dart';
import '../../marketplace/ui/formato_marketplace.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/esqueleto_campo.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/etiqueta_elegible_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/reclamo.dart';
import 'reclamo_cubit.dart';
import 'textos_reclamo.dart';

/// El reclamo de un trabajo terminado, desde el trabajo, en las dos apps.
/// Si el trabajo no tiene reclamo, deja abrirlo (motivo y detalle); si ya
/// tiene, muestra su estado, la conversación y la decisión de soporte, y deja
/// escribir y retirarlo. No es un ticket de soporte (`lib/nucleo/soporte`).
///
/// Todo es en línea. El plazo para reclamar y qué motivo corresponde a cada
/// lado lo decide el servidor: la app envía y muestra lo que responde.
class ReclamoPantalla extends StatelessWidget {
  const ReclamoPantalla({
    required this.solicitudId,
    required this.lado,
    super.key,
  });

  final int solicitudId;

  /// Desde qué lado del trabajo se reclama: `cliente` en la app cliente y
  /// `proveedor` en la app operador.
  final LadoReclamo lado;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ReclamoCubit(context.read<ReclamosRepositorio>(), solicitudId)
          ..cargar(),
    child: _Vista(lado: lado),
  );
}

class _Vista extends StatefulWidget {
  const _Vista({required this.lado});

  final LadoReclamo lado;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _detalle = TextEditingController();
  final _mensaje = TextEditingController();
  final _claveDetalle = GlobalKey<FormState>();
  final _claveMensaje = GlobalKey<FormState>();
  MotivoReclamo? _motivo;
  bool _faltaMotivo = false;

  @override
  void dispose() {
    _detalle.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    final motivo = _motivo;
    final valido = _claveDetalle.currentState?.validate() ?? false;
    if (motivo == null) {
      setState(() => _faltaMotivo = true);
      return;
    }
    if (!valido) return;
    await context.read<ReclamoCubit>().abrir(
      motivo: motivo,
      detalle: _detalle.text,
    );
  }

  Future<void> _escribir() async {
    if (!(_claveMensaje.currentState?.validate() ?? false)) return;
    final ok = await context.read<ReclamoCubit>().escribir(_mensaje.text);
    if (ok && mounted) _mensaje.clear();
  }

  Future<void> _retirar() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ReclamoCubit>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.reclamoRetirarTitulo),
        content: Text(t.reclamoRetirarAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.reclamoCancelar),
          ),
          TextButton(
            key: const Key('reclamo-confirmar-retirar'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.reclamoRetirarConfirmar),
          ),
        ],
      ),
    );
    if (confirmado == true) await cubit.retirar();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ReclamoCubit>();
    final estado = context.watch<ReclamoCubit>().state;
    final reclamo = estado.reclamo;

    Widget cuerpo;
    Widget? pie;
    if (estado.falla != null) {
      cuerpo = _ErrorCarga(falla: estado.falla!, alReintentar: cubit.cargar);
    } else if (estado.cargando) {
      cuerpo = const _Esqueleto();
    } else if (reclamo == null) {
      cuerpo = _Formulario(
        lado: widget.lado,
        estado: estado,
        clave: _claveDetalle,
        detalle: _detalle,
        motivo: _motivo,
        faltaMotivo: _faltaMotivo,
        alElegir: (m) => setState(() {
          _motivo = m;
          _faltaMotivo = false;
        }),
      );
      pie = BotonPrimarioCampo(
        key: const Key('reclamo-enviar'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: estado.fallaAccion == null
            ? t.reclamoEnviar
            : t.calificarReintentar,
        textoEnviando: t.reclamoEnviando,
        enviando: estado.accion == AccionReclamo.abrir,
        onPressed: estado.ocupado ? null : _abrir,
      );
    } else {
      cuerpo = _Detalle(
        reclamo: reclamo,
        lado: widget.lado,
        estado: estado,
        clave: _claveMensaje,
        mensaje: _mensaje,
        alRetirar: _retirar,
      );
      if (reclamo.estado.vivo) {
        pie = BotonPrimarioCampo(
          key: const Key('reclamo-escribir'),
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          texto: t.reclamoEscribirEnviar,
          enviando: estado.accion == AccionReclamo.escribir,
          onPressed: estado.ocupado ? null : _escribir,
        );
      }
    }
    return PaginaPerfilCampo(
      titulo: t.reclamoTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: cuerpo,
      pie: pie,
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({
    required this.lado,
    required this.estado,
    required this.clave,
    required this.detalle,
    required this.motivo,
    required this.faltaMotivo,
    required this.alElegir,
  });

  final LadoReclamo lado;
  final ReclamoEstado estado;
  final GlobalKey<FormState> clave;
  final TextEditingController detalle;
  final MotivoReclamo? motivo;
  final bool faltaMotivo;
  final ValueChanged<MotivoReclamo> alElegir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final bloqueado = estado.ocupado;
    final falla = estado.fallaAccion;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text(t.reclamoIntro, style: EscalaPaginaCampo.cuerpo(context)),
        const SizedBox(height: EspaciadoCampo.m),
        Text(
          t.reclamoPlazo,
          key: const Key('reclamo-plazo'),
          style: EscalaPaginaCampo.secundario(context),
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        Semantics(
          header: true,
          child: Text(
            t.reclamoMotivoPregunta,
            style: EscalaPaginaCampo.rotuloGrupo(context),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Wrap(
          spacing: EspaciadoCampo.s,
          children: [
            for (final m in MotivoReclamo.de(lado))
              EtiquetaElegibleCampo(
                key: Key('reclamo-motivo-${m.valor}'),
                texto: TextosReclamo.motivo(t, m),
                elegida: motivo == m,
                alElegir: bloqueado ? null : () => alElegir(m),
              ),
          ],
        ),
        if (faltaMotivo) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Semantics(
            liveRegion: true,
            child: Text(
              t.reclamoElegirMotivo,
              key: const Key('reclamo-falta-motivo'),
              style: TipografiaCampo.ayuda.copyWith(color: paleta.error),
            ),
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        Form(
          key: clave,
          child: CampoFormularioMarketplace(
            key: const Key('reclamo-detalle'),
            estilo: EstiloCampo.limpio,
            icono: Icons.edit_note_rounded,
            etiqueta: t.reclamoDetalleCampo,
            controller: detalle,
            enabled: !bloqueado,
            minLines: 4,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? t.reclamoDetalleVacio : null,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Text(
          t.reclamoNoEsSoporte,
          key: const Key('reclamo-no-es-soporte'),
          style: EscalaPaginaCampo.secundario(context),
        ),
        if (falla != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          _AvisoFalla(falla: falla, clave: const Key('reclamo-error')),
        ],
      ],
    );
  }
}

class _AvisoFalla extends StatelessWidget {
  const _AvisoFalla({required this.falla, required this.clave});

  final FallaMarketplace falla;
  final Key clave;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sinRed = falla is SinConexion;
    return Semantics(
      liveRegion: true,
      child: AvisoMarketplace(
        key: clave,
        mensaje: TextosReclamo.falla(t, falla),
        tono: sinRed ? TonoAviso.alerta : TonoAviso.error,
        icono: sinRed ? Icons.wifi_off_rounded : null,
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({
    required this.reclamo,
    required this.lado,
    required this.estado,
    required this.clave,
    required this.mensaje,
    required this.alRetirar,
  });

  final Reclamo reclamo;
  final LadoReclamo lado;
  final ReclamoEstado estado;
  final GlobalKey<FormState> clave;
  final TextEditingController mensaje;
  final VoidCallback alRetirar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final propio = reclamo.loAbrio(lado);
    final (tono, icono) = TextosReclamo.estiloEstado(reclamo.estado);
    final respondeAntes = reclamo.respondeAntesDe;
    final resolucion = reclamo.resolucion;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (estado.recienAbierto) ...[
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const Key('reclamo-enviado'),
              mensaje: t.reclamoEnviado,
              icono: Icons.check_circle_rounded,
            ),
          ),
          const SizedBox(height: PaginaPerfilCampo.separacion),
        ],
        TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  TextosReclamo.motivo(t, reclamo.motivo),
                  key: const Key('reclamo-motivo'),
                  style: TipografiaCampo.tituloTarjeta.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                t.reclamoAbiertoHace(
                  FormatoMarketplace.fechaLarga(reclamo.creadaEn),
                ),
                style: EscalaPaginaCampo.secundario(context),
              ),
              if (reclamo.montoEnReclamo.sign > 0)
                Text(
                  t.reclamoMontoEnReclamo(
                    FormatoMarketplace.bs(reclamo.montoEnReclamo),
                  ),
                  key: const Key('reclamo-monto'),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              const SizedBox(height: EspaciadoCampo.m),
              ChipEstadoMarketplace(
                key: const Key('reclamo-estado'),
                etiqueta: TextosReclamo.estado(t, reclamo.estado),
                tono: tono,
                icono: icono,
              ),
              if (reclamo.estado.vivo && respondeAntes != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Text(
                  t.reclamoRespondeAntes(
                    '${FormatoMarketplace.fechaCorta(respondeAntes)} '
                    '${FormatoMarketplace.hora(respondeAntes)}',
                  ),
                  key: const Key('reclamo-responde-antes'),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        _Burbuja(
          key: const Key('reclamo-detalle-original'),
          rotulo: propio ? t.reclamoAutorTu : t.reclamoAutorOtraParte,
          propio: propio,
          texto: reclamo.detalle,
          fecha: reclamo.creadaEn,
        ),
        for (final m in reclamo.mensajes) ...[
          const SizedBox(height: EspaciadoCampo.m),
          _Burbuja(
            key: Key('reclamo-mensaje-${m.id}'),
            rotulo: switch (m.autor) {
              AutorReclamo.soporte => t.reclamoAutorSoporte,
              final a when a.name == lado.valor => t.reclamoAutorTu,
              _ => t.reclamoAutorOtraParte,
            },
            propio: m.autor.name == lado.valor,
            deSoporte: m.autor == AutorReclamo.soporte,
            etiqueta: switch (m.tipo) {
              TipoMensajeReclamo.informacion => t.reclamoTipoInformacion,
              TipoMensajeReclamo.apelacion => t.reclamoTipoApelacion,
              TipoMensajeReclamo.mensaje => null,
            },
            texto: m.texto,
            fecha: m.creadoEn,
          ),
        ],
        if (resolucion != null) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          _Resolucion(resolucion: resolucion),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        if (reclamo.estado.vivo) ...[
          Form(
            key: clave,
            child: CampoFormularioMarketplace(
              key: const Key('reclamo-mensaje-campo'),
              estilo: EstiloCampo.limpio,
              icono: Icons.reply_rounded,
              etiqueta: t.reclamoEscribirCampo,
              controller: mensaje,
              enabled: !estado.ocupado,
              minLines: 2,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? t.reclamoEscribirVacio : null,
            ),
          ),
          if (propio) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('reclamo-retirar'),
                onPressed: estado.ocupado ? null : alRetirar,
                style: TextButton.styleFrom(
                  foregroundColor: paleta.error,
                  minimumSize: const Size(
                    ObjetivoTactilCampo.minimo,
                    ObjetivoTactilCampo.minimo,
                  ),
                  textStyle: TipografiaCampo.etiquetaCampo,
                ),
                icon: estado.accion == AccionReclamo.retirar
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.undo_rounded, size: 20),
                label: Text(t.reclamoRetirar),
              ),
            ),
          ],
        ] else
          Text(
            t.reclamoCerrado,
            key: const Key('reclamo-cerrado'),
            style: EscalaPaginaCampo.secundario(context),
          ),
        if (estado.fallaAccion != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          _AvisoFalla(
            falla: estado.fallaAccion!,
            clave: const Key('reclamo-accion-error'),
          ),
        ],
      ],
    );
  }
}

/// La decisión del administrador: qué resolvió, el reembolso, su motivo y que
/// el reembolso se liquida fuera de la app.
class _Resolucion extends StatelessWidget {
  const _Resolucion({required this.resolucion});

  final ResolucionReclamo resolucion;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final hayReembolso = resolucion.montoReembolso.sign > 0;
    return TarjetaPaginaCampo(
      key: const Key('reclamo-resolucion'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              t.reclamoResolucionTitulo,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            TextosReclamo.resultado(t, resolucion.resultado),
            style: TipografiaCampo.tituloTarjeta.copyWith(color: paleta.texto),
          ),
          if (hayReembolso) ...[
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              t.reclamoReembolso(
                FormatoMarketplace.bs(resolucion.montoReembolso),
              ),
              key: const Key('reclamo-reembolso'),
              style: TipografiaCampo.datoMono.copyWith(color: paleta.texto),
            ),
          ],
          if (resolucion.motivo.trim().isNotEmpty) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(resolucion.motivo, style: EscalaPaginaCampo.cuerpo(context)),
          ],
          if (resolucion.derivadaASeguro) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(t.reclamoSeguro, style: EscalaPaginaCampo.secundario(context)),
          ],
          if (hayReembolso) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              t.reclamoLiquidaFuera,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({
    required this.rotulo,
    required this.propio,
    required this.texto,
    required this.fecha,
    this.deSoporte = false,
    this.etiqueta,
    super.key,
  });

  final String rotulo;
  final bool propio;
  final bool deSoporte;
  final String? etiqueta;
  final String texto;
  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cuando =
        '${FormatoMarketplace.fechaCorta(fecha)} ${FormatoMarketplace.hora(fecha)}';
    final nombre = etiqueta == null ? rotulo : '$rotulo · $etiqueta';
    return Align(
      alignment: propio
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.92,
        ),
        child: Semantics(
          container: true,
          label: t.reclamoMensajeSemantica(nombre, cuando, texto),
          child: Container(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            decoration: BoxDecoration(
              color: deSoporte ? paleta.acentoContenedor : paleta.superficie,
              borderRadius: BorderRadius.circular(RadioCampo.media),
              border: Border.all(color: paleta.bordeTarjeta),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '$nombre · $cuando',
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: deSoporte
                          ? paleta.sobreAcentoContenedor
                          : paleta.textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  texto,
                  style: TipografiaCampo.cuerpo.copyWith(
                    color: deSoporte
                        ? paleta.sobreAcentoContenedor
                        : paleta.texto,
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

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga({required this.falla, required this.alReintentar});

  final FallaMarketplace falla;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sinRed = falla is SinConexion;
    return EstadoErrorMarketplace(
      titulo: t.reclamoTitulo,
      detalle: sinRed ? t.reclamoCargaSinRed : t.reclamoCargaError,
      sinConexion: sinRed,
      onReintentar: alReintentar,
    );
  }
}

class _Esqueleto extends StatelessWidget {
  const _Esqueleto();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: PaginaPerfilCampo.relleno,
    child: EsqueletoPantallaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SuperficieEsqueletoCampo(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 200),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 140,
                ),
                const SizedBox(height: EspaciadoCampo.m),
                const EsqueletoCampo(
                  ancho: 96,
                  alto: 28,
                  radio: RadioCampo.capsula,
                ),
              ],
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          SuperficieEsqueletoCampo(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 120,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
