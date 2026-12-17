import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/presentation/documentos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/documento_detalle_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';

/// Abre «Mis documentos». [alVolver] corre al cerrarla (para releer el
/// estado de la cuenta).
Future<void> abrirDocumentos(
  BuildContext context, {
  VoidCallback? alVolver,
}) async {
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const DocumentosPantalla()));
  alVolver?.call();
}

/// «Mis documentos»: las tres fotos que el servidor pide para aprobar la
/// cuenta (selfie, cédula anverso y cédula reverso), como página del perfil
/// ([PaginaPerfilCampo]).
///
/// - Arriba, una tarjeta de resumen con el avance «N de 3 enviados».
/// - Debajo, una lista sin botones: cada fila (ícono del documento, estado en
///   texto chico con su color, nombre e ícono del estado con chevron) abre la
///   pantalla dedicada del documento ([DocumentoDetallePantalla]), que tiene
///   las instrucciones, la vista previa en grande y la única acción.
///
/// La pantalla dedicada comparte el [DocumentosCubit] de la lista: al volver,
/// la lista ya muestra lo enviado. Las fotos no se guardan en el teléfono.
class DocumentosPantalla extends StatelessWidget {
  const DocumentosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => DocumentosCubit(
        context.read<CuentaProveedorRepositorio>(),
        context.read<PreparadorFoto>(),
        l10n,
        versiones: context.read<VersionesDocumentosRepositorio?>(),
      )..cargar(),
      child: const _Pagina(),
    );
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // `inicio` (ADR 0066): no queda nada por subir, se vuelve al Inicio,
    // también si el último se envió desde la pantalla del documento.
    return BlocConsumer<DocumentosCubit, DocumentosEstado>(
      listenWhen: (antes, ahora) => ahora.terminado && !antes.terminado,
      listener: (context, _) {
        final propia = ModalRoute.of(context);
        final navegador = Navigator.of(context);
        if (propia != null && !propia.isCurrent) {
          navegador.popUntil((ruta) => ruta == propia);
        }
        navegador.maybePop();
      },
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: l10n.documentosTitulo,
        cuerpo: _Cuerpo(estado: estado),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado});

  final DocumentosEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (estado.cargando) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          EsqueletoColumnaCampo(
            separacion: PaginaPerfilCampo.separacion,
            hijos: [EsqueletoTarjetaDocumento(), EsqueletoTarjetaDocumento()],
          ),
        ],
      );
    }
    if (estado.error) {
      return EstadoErrorMarketplace(
        titulo: l10n.documentosErrorCarga,
        detalle: estado.sinRed ? l10n.cuentaSinRed : l10n.cuentaErrorDetalle,
        sinConexion: estado.sinRed,
        onReintentar: context.read<DocumentosCubit>().cargar,
      );
    }
    if (estado.items.isEmpty) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        children: [
          EstadoVacioMarketplace(
            icono: Icons.task_alt_rounded,
            ilustracion: IlustracionCampo.vacioDocumentos,
            titulo: l10n.documentosVacio,
            detalle: l10n.documentosVacioDetalle,
          ),
        ],
      );
    }
    final enviados = [
      for (final i in estado.items)
        if (i.enviado) i,
    ].length;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        _Resumen(
          pendientes: estado.items.length - enviados,
          enviados: enviados,
          total: estado.items.length,
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        GrupoFilasCampo(
          key: const Key('documentos-lista'),
          filas: [for (final item in estado.items) _FilaDocumento(item: item)],
        ),
      ],
    );
  }
}

/// Qué falta y por qué se pide, o que ya se envió todo.
class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.pendientes,
    required this.enviados,
    required this.total,
  });

  final int pendientes;
  final int enviados;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final listo = pendientes == 0;
    // Con el texto muy ampliado la casilla cede su ancho al texto.
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    return TarjetaPaginaCampo(
      key: const Key('documentos-resumen'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!ampliado) ...[
            IconoBurbujaCampo(
              listo ? Icons.task_alt_rounded : Icons.upload_file_rounded,
            ),
            const SizedBox(width: EspaciadoCampo.m),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: TituloSeccionPaginaCampo(
                    titulo: listo
                        ? l10n.documentosResumenListo
                        : l10n.documentosResumenPendientes(pendientes),
                    detalle: listo
                        ? l10n.documentosResumenListoDetalle
                        : l10n.documentosIntro,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  l10n.documentosResumenAvance(enviados, total),
                  key: const Key('documentos-avance'),
                  style: TipografiaCampo.metadato.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Una fila de la lista ([FilaDocumentoCampo], la misma del cliente): abre
/// la pantalla del documento con el mismo cubit.
class _FilaDocumento extends StatelessWidget {
  const _FilaDocumento({required this.item});

  final ItemDocumento item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DocumentosCubit>();
    return FilaDocumentoCampo(
      codigo: item.tipo.codigo,
      icono: item.tipo.icono,
      nombre: item.tipo.etiqueta(l10n),
      etiquetaEstado: item.etapa.etiqueta(l10n),
      iconoEstado: item.etapa.icono,
      tonoEstado: item.etapa.tono,
      enCurso: item.etapa == EtapaDocumento.subiendo,
      alToque: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: DocumentoDetallePantalla(tipo: item.tipo),
          ),
        ),
      ),
    );
  }
}
