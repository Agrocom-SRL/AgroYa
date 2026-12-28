import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/foto_preparador.dart';
import '../../marketplace/ui/marketplace_ui.dart';
import '../../notificaciones/presentation/suscripcion_a_solicitud.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/trabajo.dart';
import '../domain/avances.dart';
import 'avances_cubit.dart';
import 'nueva_foto_avance_pantalla.dart';

/// «Fotos del avance» (ADR 0066), debajo de lo acordado en el trabajo de las
/// dos apps. El operador las sube y quita las suyas; el cliente las mira. Qué
/// se puede hacer lo dice el servidor (`puede_subir`, `puede_quitar`);
/// [parte] y [enMarcha] solo eligen los textos.
///
/// Se actualiza sola cuando el trabajo cambia. Terminado y sin fotos no pinta
/// nada, ni tampoco sin [AvancesRepositorio] en el árbol. Trae su propio
/// espacio superior.
class SeccionAvances extends StatefulWidget {
  const SeccionAvances({
    required this.solicitudId,
    required this.parte,
    required this.enMarcha,
    super.key,
  });

  final int solicitudId;
  final ParteTrabajo parte;
  final bool enMarcha;

  @override
  State<SeccionAvances> createState() => _SeccionAvancesState();
}

class _SeccionAvancesState extends State<SeccionAvances>
    with AutomaticKeepAliveClientMixin {
  AvancesCubit? _cubit;

  /// Al desplazar la página no se vuelve a leer.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final repositorio = context.read<AvancesRepositorio?>();
    if (repositorio != null) {
      _cubit = AvancesCubit(repositorio, widget.solicitudId)..cargar();
    }
  }

  @override
  void didUpdateWidget(SeccionAvances anterior) {
    super.didUpdateWidget(anterior);
    // Terminó o se rescindió: cambia lo que el servidor deja hacer.
    if (anterior.enMarcha != widget.enMarcha) unawaited(_cubit?.cargar());
  }

  @override
  void dispose() {
    unawaited(_cubit?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return SuscripcionASolicitud(
      solicitudId: widget.solicitudId,
      alRecargar: (_) => cubit.cargar(),
      child: BlocProvider.value(
        value: cubit,
        child: BlocBuilder<AvancesCubit, AvancesEstado>(
          builder: (context, estado) {
            final hayFotos = estado.avances?.fotos.isNotEmpty ?? false;
            if (estado.noDisponible || (!widget.enMarcha && !hayFotos)) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: EspaciadoCampo.l),
              child: _Tarjeta(
                estado: estado,
                operador: widget.parte == ParteTrabajo.proveedor,
                enMarcha: widget.enMarcha,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Tarjeta extends StatefulWidget {
  const _Tarjeta({
    required this.estado,
    required this.operador,
    required this.enMarcha,
  });

  final AvancesEstado estado;
  final bool operador;
  final bool enMarcha;

  @override
  State<_Tarjeta> createState() => _TarjetaState();
}

class _TarjetaState extends State<_Tarjeta> {
  /// Cuántas se ven antes de «Ver las N fotos».
  static const _resumen = 3;

  bool _todas = false;

  /// Por qué falló lo último que se intentó aquí.
  String? _aviso;

  Future<void> _agregar() async {
    final cubit = context.read<AvancesCubit>();
    final l10n = AppLocalizations.of(context);
    setState(() => _aviso = null);
    try {
      final bytes = await elegirFotoAvance(context);
      if (bytes == null || !mounted) return;
      await abrirNuevaFotoAvance(
        context,
        solicitudId: cubit.solicitudId,
        bytes: bytes,
      );
    } on Object catch (e) {
      _fallo(e, l10n.fotoNoProcesable);
      return;
    }
    // También si salió sin subir: pudo guardarse aunque no llegara respuesta.
    await cubit.cargar();
  }

  Future<void> _quitar(Avance foto) async {
    final cubit = context.read<AvancesCubit>();
    final l10n = AppLocalizations.of(context);
    final si = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(l10n.avancesQuitarTitulo),
        content: Text(l10n.avancesQuitarDetalle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: Text(l10n.trabajoVolver),
          ),
          FilledButton(
            key: const ValueKey('avance-quitar-confirmar'),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(l10n.avancesQuitar),
          ),
        ],
      ),
    );
    if (si != true || !mounted) return;
    setState(() => _aviso = null);
    try {
      await enviarConCarga(
        context,
        () => cubit.quitar(foto.id),
        mensaje: l10n.avancesQuitando,
      );
    } on Object catch (e) {
      _fallo(e, l10n.avancesErrorQuitar);
    }
  }

  void _fallo(Object e, String porDefecto) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    setState(
      () => _aviso = describirFalla(
        e,
        l10n: l10n,
        porDefecto: porDefecto,
      ).mensaje,
    );
  }

  Future<void> _ver(Avance foto) async {
    final cubit = context.read<AvancesCubit>();
    await cubit.renovar();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final fotos = cubit.state.avances?.fotos ?? const <Avance>[];
    final i = fotos.indexWhere((f) => f.id == foto.id);
    if (i < 0) return;
    abrirVisorFotosCampo(
      context,
      inicial: i,
      fotos: [
        for (final f in fotos)
          FotoGaleriaCampo(
            imagen: (ajuste) => ImagenRedCampo(referencia: f.url, fit: ajuste),
            descripcion: _descripcion(l10n, f),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final avances = widget.estado.avances;
    final fotos = avances?.fotos ?? const <Avance>[];
    final visibles = _todas ? fotos : fotos.take(_resumen).toList();
    final puedeSubir = avances?.puedeSubir ?? false;
    final fallo = widget.estado.fallo;
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: EspaciadoCampo.m,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.avancesTitulo,
                  style: EscalaPaginaCampo.tituloSeccion(context),
                ),
              ),
              if (widget.operador && widget.enMarcha && fotos.isNotEmpty)
                Text(
                  l10n.avancesConteo(fotos.length, avances!.maximo),
                  style: EscalaPaginaCampo.secundario(context),
                ),
            ],
          ),
          if (avances == null && fallo != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              describirFalla(
                fallo,
                l10n: l10n,
                porDefecto: l10n.avancesErrorCargar,
              ).mensaje,
              key: const ValueKey('avances-error'),
              style: EscalaPaginaCampo.secundario(context),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const ValueKey('avances-reintentar'),
              texto: l10n.avancesReintentar,
              icono: Icons.refresh_rounded,
              enAcento: true,
              anchoCompleto: true,
              onPressed: context.read<AvancesCubit>().cargar,
            ),
          ] else if (avances == null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            const ExcludeSemantics(
              child: SizedBox(
                height: _Fila.lado,
                child: EsqueletoCampo(radio: RadioCampo.chip),
              ),
            ),
          ] else if (fotos.isEmpty) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              widget.operador
                  ? l10n.avancesVacioOperador
                  : l10n.avancesVacioCliente,
              key: const ValueKey('avances-vacio'),
              style: EscalaPaginaCampo.secundario(context),
            ),
          ],
          for (var i = 0; i < visibles.length; i++) ...[
            if (i > 0)
              Divider(height: EspaciadoCampo.xl, color: paleta.borde)
            else
              const SizedBox(height: EspaciadoCampo.m),
            _Fila(
              key: ValueKey('avance-${visibles[i].id}'),
              foto: visibles[i],
              alVer: () => _ver(visibles[i]),
              alQuitar: visibles[i].puedeQuitar
                  ? () => _quitar(visibles[i])
                  : null,
            ),
          ],
          if (fotos.length > _resumen) ...[
            const SizedBox(height: EspaciadoCampo.s),
            TextButton(
              key: const ValueKey('avances-ver-todas'),
              onPressed: () => setState(() => _todas = !_todas),
              style: TextButton.styleFrom(
                foregroundColor: paleta.acentoTexto,
                minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
                textStyle: TipografiaCampo.etiquetaCampo,
              ),
              child: Text(
                _todas
                    ? l10n.avancesVerMenos
                    : l10n.avancesVerTodas(fotos.length),
              ),
            ),
          ],
          if (_aviso case final aviso?) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              child: AvisoMarketplace(
                key: const ValueKey('avances-aviso'),
                mensaje: aviso,
                tono: TonoAviso.error,
              ),
            ),
          ],
          if (puedeSubir) ...[
            const SizedBox(height: EspaciadoCampo.l),
            BotonSecundarioCampo(
              key: const ValueKey('avances-agregar'),
              texto: l10n.avancesAgregar,
              icono: Icons.add_a_photo_outlined,
              enAcento: true,
              anchoCompleto: true,
              onPressed: _agregar,
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.avancesRecordatorio,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ] else if (widget.operador &&
              widget.enMarcha &&
              (avances?.lleno ?? false)) ...[
            const SizedBox(height: EspaciadoCampo.l),
            AvisoMarketplace(
              key: const ValueKey('avances-maximo'),
              mensaje: l10n.avancesMaximo(avances!.maximo),
              icono: Icons.photo_library_outlined,
            ),
          ],
        ],
      ),
    );
  }
}

String _fecha(AppLocalizations l10n, DateTime f) => l10n.avancesFecha(
  FormatoMarketplace.fechaCorta(f),
  FormatoMarketplace.hora(f),
);

String _descripcion(AppLocalizations l10n, Avance f) => [
  l10n.avancesFotoSemantica(_fecha(l10n, f.creadoEn)),
  ?f.comentario,
].join('. ');

/// La miniatura, cuándo se subió, el comentario y, si se puede, «Quitar».
class _Fila extends StatelessWidget {
  const _Fila({
    required this.foto,
    required this.alVer,
    required this.alQuitar,
    super.key,
  });

  static const double lado = 88;

  final Avance foto;
  final VoidCallback alVer;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final comentario = foto.comentario;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          image: true,
          button: true,
          onTap: alVer,
          label: _descripcion(l10n, foto),
          excludeSemantics: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(RadioCampo.chip),
            child: SizedBox.square(
              dimension: lado,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImagenRedCampo(referencia: foto.miniatura),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: ValueKey('avance-ver-${foto.id}'),
                      onTap: alVer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _fecha(l10n, foto.creadoEn),
                style: EscalaPaginaCampo.secundario(context),
              ),
              if (comentario != null) ...[
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  comentario,
                  style: TipografiaCampo.cuerpo.copyWith(color: paleta.texto),
                ),
              ],
              if (alQuitar != null)
                TextButton.icon(
                  key: ValueKey('avance-quitar-${foto.id}'),
                  onPressed: alQuitar,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: Text(l10n.avancesQuitar),
                  style: TextButton.styleFrom(
                    foregroundColor: paleta.error,
                    padding: EdgeInsets.zero,
                    alignment: AlignmentDirectional.centerStart,
                    minimumSize: const Size(
                      ObjetivoTactilCampo.guantes,
                      ObjetivoTactilCampo.minimo,
                    ),
                    textStyle: TipografiaCampo.etiquetaCampo,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
