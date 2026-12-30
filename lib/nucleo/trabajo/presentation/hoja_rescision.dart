import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/estado_error_marketplace.dart';
import '../../marketplace/ui/superficie_marketplace.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/trabajo.dart';
import 'rescision_cubit.dart';
import 'textos_trabajo.dart';

/// «Rescindir trabajo» con la vista previa del servidor: muestra la
/// consecuencia exacta (tramo, calificaciones, puntos y nivel) por cada causa
/// antes de confirmar, y envía la versión que se vio. Devuelve `true` si
/// el servidor rescindió, o `false` si la persona no lo hizo.
Future<bool> mostrarRescision(
  BuildContext context, {
  required int solicitudId,
  TrabajoRepositorio? repositorio,
}) async {
  final cubit = RescisionCubit(
    repositorio: repositorio ?? context.read<TrabajoRepositorio>(),
    solicitudId: solicitudId,
  )..cargar();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const HojaRescision()),
  );
  final hecha = cubit.state.fase == FaseRescision.rescindida;
  await cubit.close();
  return hecha;
}

/// El contenido de la hoja. Necesita un [RescisionCubit] encima.
class HojaRescision extends StatelessWidget {
  const HojaRescision({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocBuilder<RescisionCubit, RescisionEstado>(
      builder: (context, estado) => Padding(
        padding: EdgeInsets.fromLTRB(
          EspaciadoCampo.l,
          0,
          EspaciadoCampo.l,
          MediaQuery.viewInsetsOf(context).bottom + EspaciadoCampo.l,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.trabajoRescindirTitulo,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: context.paleta.texto,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              switch (estado.fase) {
                FaseRescision.cargando => const _Cargando(),
                FaseRescision.error => _ErrorDeCarga(estado: estado),
                FaseRescision.lista => _Decision(estado: estado),
                FaseRescision.rescindida => const _Resultado(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      key: const ValueKey('rescision-cargando'),
      padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.xl),
      child: Semantics(
        liveRegion: true,
        label: t.trabajoRescindirCargando,
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              t.trabajoRescindirCargando,
              style: TipografiaCampo.cuerpoSecundario.copyWith(
                color: context.paleta.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorDeCarga extends StatelessWidget {
  const _ErrorDeCarga({required this.estado});

  final RescisionEstado estado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final fallo = estado.fallo;
    final sinRed = fallo?.sinRed ?? false;
    return EstadoErrorMarketplace(
      key: const ValueKey('rescision-error'),
      compacto: true,
      sinConexion: sinRed,
      titulo: sinRed ? t.trabajoFalloSinRed : t.trabajoRescindirErrorTitulo,
      detalle: sinRed
          ? t.trabajoRescindirSinRedDetalle
          : (fallo == null || fallo.motivo == null
                ? t.trabajoRescindirErrorDetalle
                : TextosTrabajo.fallo(t, fallo)),
      etiquetaReintentar: t.trabajoReintentar,
      onReintentar: context.read<RescisionCubit>().cargar,
      etiquetaSecundaria: t.trabajoVolver,
      onSecundaria: () => Navigator.of(context).pop(),
    );
  }
}

/// La consecuencia a la vista y la decisión: causa, motivo y confirmar.
class _Decision extends StatefulWidget {
  const _Decision({required this.estado});

  final RescisionEstado estado;

  @override
  State<_Decision> createState() => _DecisionState();
}

class _DecisionState extends State<_Decision> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  int get _largo => _motivo.text.trim().length;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final estado = widget.estado;
    final cubit = context.read<RescisionCubit>();
    final consecuencia = estado.consecuencia;
    final valido = _largo >= largoMinimoMotivoTrabajo && consecuencia != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.trabajoRescindirCausa,
          style: TipografiaCampo.etiqueta.copyWith(
            color: paleta.textoSecundario,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.xs),
        for (final causa in estado.consecuencias!.causas)
          _OpcionCausa(
            causa: causa,
            elegida: causa == estado.causa,
            habilitada: !estado.enviando,
            alElegir: () => cubit.elegirCausa(causa),
          ),
        const SizedBox(height: EspaciadoCampo.m),
        if (estado.cambio) ...[
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const ValueKey('rescision-cambio'),
              tono: TonoAviso.alerta,
              mensaje: t.trabajoConsecuenciaCambio,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        if (consecuencia != null) _TarjetaConsecuencia(consecuencia),
        const SizedBox(height: EspaciadoCampo.l),
        TextField(
          key: const ValueKey('motivo-rescision'),
          controller: _motivo,
          minLines: 2,
          maxLines: 4,
          maxLength: largoMaximoMotivoTrabajo,
          enabled: !estado.enviando,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: t.trabajoRescindirMotivo,
            helperText: t.trabajoRescindirMotivoAyuda,
            helperMaxLines: 3,
            errorText: _largo > 0 && _largo < largoMinimoMotivoTrabajo
                ? t.trabajoMotivoCorto
                : null,
          ),
        ),
        if (estado.fallo != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const ValueKey('rescision-aviso-fallo'),
              tono: TonoAviso.error,
              icono: estado.fallo!.sinRed ? Icons.wifi_off_rounded : null,
              mensaje: TextosTrabajo.fallo(t, estado.fallo!),
            ),
          ),
        ],
        const SizedBox(height: EspaciadoCampo.m),
        FilledButton(
          key: const ValueKey('confirmar-rescindir'),
          style: FilledButton.styleFrom(
            backgroundColor: paleta.rellenoError,
            foregroundColor: paleta.sobreAcento,
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          ),
          onPressed: valido && !estado.enviando
              ? () => cubit.rescindir(_motivo.text.trim())
              : null,
          child: estado.enviando
              ? Text(t.trabajoEnviando)
              : Text(
                  estado.cambio
                      ? t.trabajoRescindirConfirmarDeNuevo
                      : t.trabajoRescindirConfirmar,
                ),
        ),
        TextButton(
          key: const ValueKey('volver-rescindir'),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.minimo),
          ),
          onPressed: estado.enviando ? null : () => Navigator.of(context).pop(),
          child: Text(t.trabajoVolver),
        ),
      ],
    );
  }
}

/// Una causa elegible: ícono de radio, texto y estado para lectores de
/// pantalla (no depende solo del color).
class _OpcionCausa extends StatelessWidget {
  const _OpcionCausa({
    required this.causa,
    required this.elegida,
    required this.habilitada,
    required this.alElegir,
  });

  final CausaRescision causa;
  final bool elegida;
  final bool habilitada;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final etiqueta = TextosTrabajo.causa(t, causa);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: elegida,
      enabled: habilitada,
      label: etiqueta,
      excludeSemantics: true,
      onTap: habilitada ? alElegir : null,
      child: InkWell(
        key: ValueKey('causa-${causa.codigo}'),
        onTap: habilitada ? alElegir : null,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Row(
            children: [
              Icon(
                elegida
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: elegida ? paleta.acentoTexto : paleta.textoSecundario,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Text(
                  etiqueta,
                  style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo que el servidor dice que pasará. La app no calcula nada: nombra el
/// tramo y muestra calificaciones, puntos y nivel tal como llegaron.
class _TarjetaConsecuencia extends StatelessWidget {
  const _TarjetaConsecuencia(this.c);

  final ConsecuenciaRescision c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = TipografiaCampo.cuerpo.copyWith(color: paleta.texto);
    final lineas = <Widget>[
      Text(
        TextosTrabajo.tramo(t, c.tramo),
        key: const ValueKey('consecuencia-tramo'),
        style: TipografiaCampo.etiqueta.copyWith(color: paleta.acentoTexto),
      ),
      if (c.sinPenalizacion)
        Text(
          t.trabajoConsecuenciaSinPenalizacion,
          key: const ValueKey('consecuencia-sin-penalizacion'),
          style: texto,
        )
      else ...[
        Text(
          t.trabajoConsecuenciaPeso(c.peso),
          key: const ValueKey('consecuencia-peso'),
          style: texto,
        ),
        Text(
          t.trabajoConsecuenciaPromedio(
            c.promedioActual.toString(),
            c.promedioResultante.toString(),
          ),
          key: const ValueKey('consecuencia-promedio'),
          style: texto,
        ),
        Text(
          t.trabajoConsecuenciaPuntos(
            c.puntos,
            c.puntos90dActual,
            c.puntos90dResultante,
          ),
          key: const ValueKey('consecuencia-puntos'),
          style: texto,
        ),
        if (c.nivelResultante == NivelReincidencia.prioridadBaja)
          Text(
            t.trabajoConsecuenciaHistorial,
            key: const ValueKey('consecuencia-historial'),
            style: texto,
          )
        else if (TextosTrabajo.nivel(t, c.nivelActual) !=
            TextosTrabajo.nivel(t, c.nivelResultante))
          Text(
            t.trabajoConsecuenciaNivel(
              TextosTrabajo.nivel(t, c.nivelActual),
              TextosTrabajo.nivel(t, c.nivelResultante),
            ),
            key: const ValueKey('consecuencia-nivel'),
            style: texto,
          ),
        if (c.provisional) ...[
          Text(
            t.trabajoConsecuenciaProvisional,
            key: const ValueKey('consecuencia-provisional'),
            style: texto,
          ),
          if (c.horasParaEvidencia > 0)
            Text(
              t.trabajoConsecuenciaEvidencia(c.horasParaEvidencia),
              key: const ValueKey('consecuencia-evidencia'),
              style: texto,
            ),
        ],
        if (c.proponeSuspension)
          Text(
            t.trabajoConsecuenciaSuspension,
            key: const ValueKey('consecuencia-suspension'),
            style: texto.copyWith(color: paleta.error),
          ),
      ],
    ];
    return SuperficieMarketplace(
      key: const ValueKey('tarjeta-consecuencia'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.trabajoConsecuenciaTitulo,
            style: TipografiaCampo.etiqueta.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          for (var i = 0; i < lineas.length; i++) ...[
            if (i > 0) const SizedBox(height: EspaciadoCampo.s),
            lineas[i],
          ],
        ],
      ),
    );
  }
}

/// El servidor confirmó la rescisión.
class _Resultado extends StatelessWidget {
  const _Resultado();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: AvisoMarketplace(
            key: const ValueKey('rescision-hecha'),
            icono: Icons.check_circle_rounded,
            mensaje: '${t.trabajoRescindida} ${t.trabajoRescindidaApoyo}',
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        TextButton(
          key: const ValueKey('cerrar-rescision'),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.minimo),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.trabajoListo),
        ),
      ],
    );
  }
}
