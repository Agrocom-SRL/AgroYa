import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/aviso_marketplace.dart';
import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/cliente/propiedades/presentation/casilla_agregar_foto.dart';
import 'package:agroya/cliente/propiedades/presentation/fotos_terreno_cubit.dart';
import 'package:agroya/cliente/propiedades/presentation/miniatura_foto_terreno.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/presentation/asegurar_permiso.dart';

/// Galería editable de las fotos de la propiedad (hasta 8): agregar desde la
/// cámara o la galería, ver en grande, ver el avance de cada subida,
/// reintentar una que falló y quitar, con confirmación si ya estaba guardada.
/// La usan el detalle de la propiedad y el paso «Propiedad» de una solicitud.
/// Necesita un [FotosTerrenoCubit] en el contexto.
class GaleriaFotosTerreno extends StatelessWidget {
  const GaleriaFotosTerreno({this.alAbrir, this.estiloTitulo, super.key});

  /// Abre una foto a pantalla completa; por defecto usa el visor común.
  final void Function(BuildContext, List<FotoDeTerreno>, int)? alAbrir;

  /// Estilo del título; por defecto, el de una sección de formulario.
  final TextStyle? estiloTitulo;

  static void _visor(BuildContext context, List<FotoDeTerreno> fotos, int i) =>
      abrirVisorFotos(context, [
        for (final f in fotos) (bytes: f.bytes, url: f.url),
      ], i);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return BlocBuilder<FotosTerrenoCubit, FotosTerrenoEstado>(
      builder: (context, estado) {
        final cubit = context.read<FotosTerrenoCubit>();
        final nuevo = estado.terrenoId == null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.galeriaFotosPropiedad,
                      style: estiloTitulo ?? texto.titleMedium,
                    ),
                  ),
                ),
                Semantics(
                  label: l10n.terrenosFotos(
                    estado.fotos.length,
                    FotosTerrenoRepositorio.maximo,
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      '${estado.fotos.length}/${FotosTerrenoRepositorio.maximo}',
                      style: texto.labelLarge?.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              estado.fotos.isEmpty
                  ? l10n.propiedadDetalleSinFotos
                  : estado.lleno
                  ? l10n.terrenosFotosMaximo(FotosTerrenoRepositorio.maximo)
                  : nuevo
                  ? l10n.terrenosSubenCuandoPubliquesSolicitud
                  : l10n.terrenosOperadorLasAntesOfertar,
              key: estado.fotos.isEmpty
                  ? const ValueKey('propiedad-sin-fotos')
                  : null,
              style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              l10n.avancesRecordatorio,
              style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            if (estado.fotos.isEmpty)
              BotonSecundarioCampo(
                key: const Key('fotos-terreno-agregar'),
                texto: l10n.avancesAgregar,
                icono: Icons.add_a_photo_outlined,
                enAcento: true,
                anchoCompleto: true,
                onPressed: () => _elegirOrigen(context, cubit),
              )
            else
              Wrap(
                spacing: EspaciadoCampo.s,
                runSpacing: EspaciadoCampo.s,
                children: [
                  for (var i = 0; i < estado.fotos.length; i++)
                    MiniaturaFotoTerreno(
                      foto: estado.fotos[i],
                      numero: i + 1,
                      alAbrir: () =>
                          (alAbrir ?? _visor)(context, estado.fotos, i),
                      alQuitar: () => _quitar(context, cubit, estado.fotos[i]),
                      alReintentar: () =>
                          cubit.reintentar(estado.fotos[i].clave),
                    ),
                  if (!estado.lleno)
                    CasillaAgregarFoto(
                      alToque: () => _elegirOrigen(context, cubit),
                    ),
                ],
              ),
            if (estado.mensaje != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  key: const Key('fotos-terreno-aviso'),
                  mensaje: estado.mensaje!,
                  tono: !estado.esError
                      ? TonoAviso.info
                      : estado.sinRed
                      ? TonoAviso.alerta
                      : TonoAviso.error,
                  icono: !estado.esError
                      ? Icons.check_circle_rounded
                      : estado.sinRed
                      ? Icons.wifi_off_rounded
                      : null,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Una foto guardada se borra de la propiedad, también para las solicitudes
  /// ya publicadas: se confirma. Una que no llegó a subir se quita sin más.
  Future<void> _quitar(
    BuildContext context,
    FotosTerrenoCubit cubit,
    FotoDeTerreno foto,
  ) async {
    if (foto.situacion == SituacionFoto.guardada) {
      final l10n = AppLocalizations.of(context);
      final si = await showDialog<bool>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: Text(l10n.avancesQuitarTitulo),
          content: Text(l10n.terrenosQuitarDetalle),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogo).pop(false),
              child: Text(l10n.trabajoVolver),
            ),
            FilledButton(
              key: const Key('fotos-terreno-quitar-confirmar'),
              onPressed: () => Navigator.of(dialogo).pop(true),
              child: Text(l10n.avancesQuitar),
            ),
          ],
        ),
      );
      if (si != true) return;
    }
    if (!cubit.isClosed) await cubit.quitar(foto.clave);
  }

  Future<void> _elegirOrigen(BuildContext context, FotosTerrenoCubit cubit) {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('fotos-terreno-camara'),
              minTileHeight: ObjetivoTactilCampo.guantes,
              leading: Icon(
                Icons.photo_camera_outlined,
                color: context.paleta.acentoTexto,
              ),
              title: Text(l10n.terrenosTomarUnaFoto),
              onTap: () async {
                Navigator.pop(hoja);
                if (await asegurarPermiso(context, PermisoApp.camara)) {
                  cubit.agregar(OrigenFoto.camara);
                }
              },
            ),
            ListTile(
              key: const Key('fotos-terreno-galeria'),
              minTileHeight: ObjetivoTactilCampo.guantes,
              leading: Icon(
                Icons.photo_library_outlined,
                color: context.paleta.acentoTexto,
              ),
              title: Text(l10n.terrenosElegirGaleria),
              onTap: () {
                Navigator.pop(hoja);
                cubit.agregar(OrigenFoto.galeria);
              },
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
        ),
      ),
    );
  }
}
