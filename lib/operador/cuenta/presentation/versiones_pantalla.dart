import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';
import 'package:agroya/operador/cuenta/presentation/versiones_cubit.dart';

Future<void> abrirVersionesDocumentos(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const VersionesPantalla()));

/// «Versiones de tus documentos» (ADR 0043): el documento vigente, el
/// reemplazo pendiente de verificación y la cola de subida por archivo.
class VersionesPantalla extends StatelessWidget {
  const VersionesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => VersionesCubit(
        context.read<VersionesDocumentosRepositorio>(),
        context.read<CuentaProveedorRepositorio>(),
        l10n,
      )..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.versionesTitulo,
        cuerpo: const _Cuerpo(),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<VersionesCubit, VersionesEstado>(
      builder: (context, estado) {
        if (estado.cargando) {
          return const Center(child: CircularProgressIndicator());
        }
        if (estado.error) {
          return EstadoErrorMarketplace(
            titulo: l10n.documentosErrorCarga,
            detalle: estado.sinRed
                ? l10n.cuentaSinRed
                : l10n.cuentaErrorDetalle,
            sinConexion: estado.sinRed,
            onReintentar: context.read<VersionesCubit>().cargar,
          );
        }
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.versionesIntro,
              style: TipografiaCampo.metadato.copyWith(
                color: context.paleta.textoSecundario,
              ),
            ),
            if (estado.mensajeAnular != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              AvisoMarketplace(
                mensaje: estado.mensajeAnular!,
                tono: TonoAviso.error,
              ),
            ],
            const SizedBox(height: PaginaPerfilCampo.separacion),
            for (final r in estado.requisitos) ...[
              _TarjetaRequisito(requisito: r),
              const SizedBox(height: EspaciadoCampo.s),
            ],
            if (estado.cola.isNotEmpty) ...[
              const SizedBox(height: EspaciadoCampo.m),
              Text(l10n.versionesColaTitulo, style: TipografiaCampo.metadato),
              const SizedBox(height: EspaciadoCampo.s),
              for (final s in estado.cola) _FilaSubida(subida: s),
            ],
          ],
        );
      },
    );
  }
}

class _TarjetaRequisito extends StatelessWidget {
  const _TarjetaRequisito({required this.requisito});

  final RequisitoDocumento requisito;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tipo = requisito.tipo;
    final vigente = requisito.vigente;
    final pendiente = requisito.reemplazoPendiente;
    final rechazado = requisito.reemplazoRechazado;
    final actual = requisito.versionActual;
    // Sin vigente se muestra la versión actual (sin revisar o rechazada).
    final principal = vigente ?? actual;
    return TarjetaPaginaCampo(
      key: Key('requisito-${tipo.codigo}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tipo.etiqueta(l10n), style: TipografiaCampo.metadato),
          const SizedBox(height: EspaciadoCampo.s),
          if (principal == null)
            _Etiqueta(
              clave: Key('estado-${tipo.codigo}'),
              texto: l10n.versionesSinSubir,
              tono: TonoEstado.neutro,
              icono: Icons.upload_file_rounded,
            )
          else
            _FilaVersion(
              clave: 'vigente-${tipo.codigo}',
              version: principal,
              etiqueta: _etiqueta(l10n, principal, vigente: vigente != null),
            ),
          if (pendiente != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _FilaVersion(
              clave: 'pendiente-${tipo.codigo}',
              version: pendiente,
              etiqueta: _Etiqueta(
                texto: l10n.versionesPendiente,
                tono: TonoEstado.alerta,
                icono: Icons.hourglass_top_rounded,
              ),
            ),
            if (vigente != null) ...[
              const SizedBox(height: EspaciadoCampo.s),
              AvisoMarketplace(mensaje: l10n.versionesVigenteSigue),
            ],
          ],
          if (rechazado != null && pendiente == null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _FilaVersion(
              clave: 'rechazado-${tipo.codigo}',
              version: rechazado,
              etiqueta: _Etiqueta(
                texto: l10n.versionesRechazado,
                tono: TonoEstado.error,
                icono: Icons.cancel_outlined,
              ),
            ),
          ],
          if (requisito.puedeSubir) ...[
            const SizedBox(height: EspaciadoCampo.s),
            BotonSecundarioCampo(
              key: Key('subir-${tipo.codigo}'),
              anchoCompleto: true,
              enAcento: true,
              icono: Icons.upload_file_rounded,
              texto: principal == null
                  ? l10n.versionesSubir
                  : l10n.versionesReemplazar,
              onPressed: () => _elegir(context, tipo),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _etiqueta(
    AppLocalizations l10n,
    VersionDocumento v, {
    required bool vigente,
  }) => switch (v.estado) {
    EstadoVersion.aprobado when vigente => _Etiqueta(
      texto: l10n.versionesVigente,
      tono: TonoEstado.exito,
      icono: Icons.verified_outlined,
    ),
    EstadoVersion.rechazado => _Etiqueta(
      texto: l10n.versionesRechazado,
      tono: TonoEstado.error,
      icono: Icons.cancel_outlined,
    ),
    EstadoVersion.vencido => _Etiqueta(
      texto: l10n.versionesVencido,
      tono: TonoEstado.error,
      icono: Icons.event_busy_outlined,
    ),
    _ => _Etiqueta(
      texto: l10n.versionesSinRevisar,
      tono: TonoEstado.alerta,
      icono: Icons.hourglass_top_rounded,
    ),
  };

  Future<void> _elegir(
    BuildContext context,
    TipoDocumentoProveedor tipo,
  ) async {
    final cubit = context.read<VersionesCubit>();
    final archivos = await context.read<SelectorArchivos>().elegirVarios();
    if (archivos.isEmpty) return;
    await cubit.subirArchivos(tipo, archivos);
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({
    required this.texto,
    required this.tono,
    required this.icono,
    this.clave,
  });

  final String texto;
  final TonoEstado tono;
  final IconData icono;
  final Key? clave;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ChipEstadoMarketplace(
      key: clave,
      etiqueta: texto,
      tono: tono,
      icono: icono,
    ),
  );
}

/// Una versión: pastilla de estado, tipo y peso, motivo si lo hay y «Anular»
/// cuando el servidor lo permite.
class _FilaVersion extends StatelessWidget {
  const _FilaVersion({
    required this.clave,
    required this.version,
    required this.etiqueta,
  });

  final String clave;
  final VersionDocumento version;
  final Widget etiqueta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final mb = (version.bytes / (1024 * 1024)).toStringAsFixed(1);
    final tipo = version.tipoArchivo == TipoArchivo.pdf
        ? l10n.versionesPdf
        : l10n.versionesImagen;
    final motivo = version.motivoRechazo;
    return Column(
      key: Key(clave),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        etiqueta,
        const SizedBox(height: EspaciadoCampo.xs),
        Row(
          children: [
            Icon(
              version.tipoArchivo == TipoArchivo.pdf
                  ? Icons.picture_as_pdf_outlined
                  : Icons.image_outlined,
              size: 18,
              color: paleta.textoSecundario,
            ),
            const SizedBox(width: EspaciadoCampo.xs),
            Expanded(
              child: Text(
                '$tipo · ${l10n.versionesTamano(mb)}',
                style: TipografiaCampo.metadato.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ),
            if (version.puedeAnular)
              TextButton(
                key: Key('anular-${version.id}'),
                onPressed: () =>
                    context.read<VersionesCubit>().anular(version.id),
                child: Text(l10n.versionesAnular),
              ),
          ],
        ),
        if (motivo != null)
          Text(
            l10n.versionesMotivo(motivo),
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
      ],
    );
  }
}

class _FilaSubida extends StatelessWidget {
  const _FilaSubida({required this.subida});

  final SubidaArchivo subida;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<VersionesCubit>();
    final enCurso = subida.etapa == EtapaSubida.subiendo;
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: TarjetaPaginaCampo(
        key: Key('subida-${subida.clave}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subida.nombre, overflow: TextOverflow.ellipsis),
            const SizedBox(height: EspaciadoCampo.xs),
            if (enCurso)
              Text(l10n.versionesSubiendo)
            else
              Text(
                subida.mensaje ?? '',
                style: TipografiaCampo.metadato.copyWith(
                  color: context.paleta.textoSecundario,
                ),
              ),
            if (!enCurso)
              Wrap(
                children: [
                  if (subida.puedeReintentar)
                    TextButton(
                      key: Key('reintentar-${subida.clave}'),
                      onPressed: () => cubit.reintentar(subida.clave),
                      child: Text(l10n.versionesVuelveAIntentar),
                    ),
                  TextButton(
                    key: Key('quitar-${subida.clave}'),
                    onPressed: () => cubit.descartar(subida.clave),
                    child: Text(l10n.versionesQuitar),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
