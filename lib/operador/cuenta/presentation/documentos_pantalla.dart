import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/permisos/presentation/hoja_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';

/// Abre «Mis documentos». [alVolver] corre al cerrarla (para releer el estado
/// de la cuenta).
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
/// - Una [TarjetaDocumentoMarketplace] por documento, siempre en el orden
///   selfie, anverso, reverso: casilla del tipo, pastilla del estado (ícono y
///   texto), el motivo del rechazo y su propia acción.
/// - Toda foto sale de la cámara, sin galería: la selfie, de la frontal; la
///   cédula, de la trasera. Toda foto pasa por una vista previa («Repetir» /
///   «Usar foto») y se envía con la capa de progreso.
///
/// Las fotos no se muestran después ni se guardan: solo su estado. La
/// captura, la compresión y el envío los hace [DocumentosCubit].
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
      )..cargar(),
      child: const _Pagina(),
    );
  }
}

/// La foto recién tomada, antes de enviarla: `true` para usarla, `false`
/// para repetirla y `null` si se cierra la hoja. Solo vive en memoria.
Future<bool?> _vistaPrevia(
  BuildContext context,
  TipoDocumentoProveedor tipo,
  Uint8List bytes,
) {
  final l10n = AppLocalizations.of(context);
  final paleta = context.paleta;
  return mostrarHojaInferiorCampo<bool>(
    context: context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.documentosVistaPreviaTitulo,
          style: EscalaPaginaCampo.tituloSeccion(ctx),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Flexible(
          child: Semantics(
            image: true,
            label: l10n.documentosVistaPreviaSemantica(tipo.etiqueta(l10n)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(RadioCampo.cuadro),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: paleta.borde),
                  borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                ),
                child: Image.memory(
                  bytes,
                  key: const Key('documento-vista-previa'),
                  height: 280,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        BotonPrimarioCampo(
          key: const Key('documento-usar-foto'),
          texto: l10n.documentosUsarFoto,
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          anchoCompleto: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        TextButton(
          key: const Key('documento-repetir'),
          style: TextButton.styleFrom(
            foregroundColor: paleta.acentoTexto,
            minimumSize: Size.fromHeight(ladoTactilDocumentos(ctx)),
          ),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.documentosRepetir),
        ),
      ],
    ),
  );
}

/// Pide el permiso de cámara explicando el motivo (ninguna foto cae a la
/// galería), toma la foto, la muestra para confirmarla
/// y la envía con la capa de progreso. La foto vive solo en memoria (la
/// maneja [DocumentosCubit]).
Future<void> _capturar(BuildContext context, ItemDocumento item) async {
  final cubit = context.read<DocumentosCubit>();
  final gestor = context.read<GestorPermisos>();
  final tipo = item.tipo;

  // Primero se explica para qué; solo entonces sale el aviso del sistema.
  final permiso = await pedirPermisoConExplicacion(
    context,
    gestor,
    PermisoApp.camara,
    soloCamara: tipo.esSelfie,
  );
  if (permiso != ResultadoPermiso.concedido || !context.mounted) return;

  DocumentoPorSubir? foto;
  while (true) {
    var denegada = false;
    foto = await cubit.tomar(
      tipo,
      alDenegar: () {
        gestor.registrarDenegadoParaSiempre(PermisoApp.camara);
        denegada = true;
      },
    );
    if (!context.mounted) return;
    if (denegada) {
      await pedirPermisoConExplicacion(
        context,
        gestor,
        PermisoApp.camara,
        soloCamara: tipo.esSelfie,
      );
      return;
    }
    if (foto == null) return;
    final usar = await _vistaPrevia(context, tipo, foto.bytes);
    if (usar == null || !context.mounted) return;
    if (usar) break;
  }

  final l10n = AppLocalizations.of(context);
  await enviarConCarga(
    context,
    () => cubit.enviar(foto!),
    mensaje: l10n.documentosSubiendo,
  );
  final subido = cubit.state.items.where((i) => i.tipo == tipo);
  if (subido.isNotEmpty && subido.first.etapa == EtapaDocumento.enRevision) {
    HapticaCampo.confirmacion();
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DocumentosCubit, DocumentosEstado>(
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
            hijos: [
              EsqueletoTarjetaDocumento(),
              EsqueletoTarjetaDocumento(),
              EsqueletoTarjetaDocumento(),
            ],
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
        if (estado.aviso != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              mensaje: estado.aviso!,
              tono: TonoAviso.error,
            ),
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        for (final item in estado.items) ...[
          _TarjetaDocumento(item: item),
          const SizedBox(height: EspaciadoCampo.s),
        ],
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
                  style: TipografiaCampo.cifraSecundaria.copyWith(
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

class _TarjetaDocumento extends StatelessWidget {
  const _TarjetaDocumento({required this.item});

  final ItemDocumento item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nombre = item.tipo.etiqueta(l10n);
    final etapa = item.etapa.etiqueta(l10n);
    final vence = item.venceEn;
    final vigencia = vence == null
        ? null
        : item.etapa == EtapaDocumento.vencido
        ? l10n.documentosVencio(FormatoMarketplace.fechaLarga(vence))
        : l10n.documentosVence(FormatoMarketplace.fechaLarga(vence));
    final mensaje = item.mensaje;
    final motivo = switch (item.etapa) {
      EtapaDocumento.rechazado when mensaje != null => l10n.cuentaMotivo(
        mensaje,
      ),
      EtapaDocumento.errorEnvio => mensaje,
      _ => null,
    };
    final lado = ladoTactilDocumentos(context);
    final cubit = context.read<DocumentosCubit>();
    final Widget? accion = !item.puedeCapturar
        ? null
        : item.etapa == EtapaDocumento.errorEnvio
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BotonSecundarioCampo(
                key: Key('documento-${item.tipo.codigo}-accion'),
                anchoCompleto: true,
                enAcento: true,
                onPressed: () => cubit.reintentar(item.tipo),
                icono: Icons.refresh_rounded,
                texto: l10n.documentosReintentar,
              ),
              TextButton(
                key: Key('documento-${item.tipo.codigo}-retomar'),
                style: TextButton.styleFrom(
                  foregroundColor: context.paleta.acentoTexto,
                  minimumSize: Size.fromHeight(lado),
                ),
                onPressed: () {
                  cubit.descartar(item.tipo);
                  _capturar(context, item);
                },
                child: Text(l10n.documentosVolverATomar),
              ),
            ],
          )
        : BotonSecundarioCampo(
            key: Key('documento-${item.tipo.codigo}-accion'),
            anchoCompleto: true,
            enAcento: true,
            onPressed: () => _capturar(context, item),
            icono: item.tipo.esSelfie
                ? Icons.photo_camera_front_outlined
                : Icons.add_a_photo_outlined,
            texto: switch ((
              item.tipo.esSelfie,
              item.etapa == EtapaDocumento.faltante,
            )) {
              (true, true) => l10n.documentosAccionSelfie,
              (true, false) => l10n.documentosAccionSelfieRepetir,
              (false, true) => l10n.documentosAccionCedula,
              (false, false) => l10n.documentosAccionCedulaCambiar,
            },
          );
    return TarjetaDocumentoMarketplace(
      key: Key('documento-${item.tipo.codigo}'),
      icono: item.tipo.icono,
      nombre: nombre,
      descripcion: item.tipo.descripcion(l10n),
      etiquetaEstado: etapa,
      iconoEstado: item.etapa.icono,
      tonoEstado: item.etapa.tono,
      etiquetaSemantica: l10n.documentosSemantica(nombre, etapa),
      vigencia: vigencia,
      motivo: motivo,
      enCurso: item.etapa == EtapaDocumento.subiendo,
      accion: accion,
    );
  }
}
