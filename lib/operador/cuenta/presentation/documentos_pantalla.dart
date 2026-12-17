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
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';

/// Abre «Mis documentos», con [enfocar] a la vista si viene de tocar ese
/// documento en «Qué falta». [alVolver] corre al cerrarla (para releer el
/// estado de la cuenta).
Future<void> abrirDocumentos(
  BuildContext context, {
  TipoDocumentoProveedor? enfocar,
  VoidCallback? alVolver,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DocumentosPantalla(enfocar: enfocar),
    ),
  );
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
/// - Lo enviado se ve en una miniatura (la vista previa firmada del servidor)
///   que se toca para verla en grande. Si el servidor deja reemplazarlo
///   (`puede_subir`), la acción toma otra foto: antes de la revisión
///   reemplaza a la anterior; con una aprobada, espera la verificación y la
///   aprobada sigue valiendo.
///
/// Es la única pantalla de documentos del operador. Las fotos no se guardan
/// en el teléfono: la miniatura se descarga y vive solo en memoria. La
/// captura, la compresión y el envío los hace [DocumentosCubit].
class DocumentosPantalla extends StatelessWidget {
  const DocumentosPantalla({this.enfocar, super.key});

  /// Documento que se lleva a la vista al abrir.
  final TipoDocumentoProveedor? enfocar;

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
      child: _Pagina(enfocar: enfocar),
    );
  }
}

/// Pide el permiso de cámara con el aviso del sistema (ninguna foto cae a la
/// galería), toma la foto, la muestra para confirmarla
/// y la envía con la capa de progreso. La foto vive solo en memoria (la
/// maneja [DocumentosCubit]).
Future<void> _capturar(BuildContext context, ItemDocumento item) async {
  final cubit = context.read<DocumentosCubit>();
  final gestor = context.read<GestorPermisos>();
  final tipo = item.tipo;

  // Directo al aviso del sistema (ADR 0055); bloqueado, ofrece los ajustes.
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
    final usar = await mostrarVistaPreviaFoto(
      context,
      bytes: foto.bytes,
      descripcion: tipo.etiqueta(AppLocalizations.of(context)),
    );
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

class _Pagina extends StatefulWidget {
  const _Pagina({this.enfocar});

  final TipoDocumentoProveedor? enfocar;

  @override
  State<_Pagina> createState() => _PaginaState();
}

class _PaginaState extends State<_Pagina> {
  final _claves = {
    for (final t in TipoDocumentoProveedor.values) t: GlobalKey(),
  };

  /// Al terminar la carga, lleva a la vista el documento pedido.
  void _enfocar() {
    final tipo = widget.enfocar;
    if (tipo == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final destino = _claves[tipo]?.currentContext;
      if (destino == null || !destino.mounted) return;
      Scrollable.ensureVisible(
        destino,
        alignment: 0.1,
        duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // `inicio` (ADR 0066): no queda nada por subir, se vuelve al Inicio.
    return BlocConsumer<DocumentosCubit, DocumentosEstado>(
      listenWhen: (antes, ahora) =>
          (ahora.terminado && !antes.terminado) ||
          (antes.cargando && !ahora.cargando),
      listener: (context, estado) {
        if (estado.terminado) {
          Navigator.of(context).maybePop();
        } else {
          _enfocar();
        }
      },
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: l10n.documentosTitulo,
        cuerpo: _Cuerpo(estado: estado, claves: _claves),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado, required this.claves});

  final DocumentosEstado estado;
  final Map<TipoDocumentoProveedor, GlobalKey> claves;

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
          KeyedSubtree(
            key: claves[item.tipo],
            child: _TarjetaDocumento(item: item),
          ),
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
    final version = item.version;
    final vistaPrevia =
        version == null ||
            version.urlMiniatura == null ||
            item.etapa == EtapaDocumento.subiendo
        ? null
        : _VistaPrevia(tipo: item.tipo, version: version);
    final lado = ladoTactilDocumentos(context);
    final cubit = context.read<DocumentosCubit>();
    final Widget? accion = !item.puedeCapturar
        ? null
        : item.etapa == EtapaDocumento.errorEnvio
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BotonPrimarioCampo(
                key: Key('documento-${item.tipo.codigo}-accion'),
                anchoCompleto: true,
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
        : _accionCaptura(context, item);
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
      vistaPrevia: vistaPrevia,
      nota: item.reemplazoEnEspera ? l10n.versionesVigenteSigue : null,
      enCurso: item.etapa == EtapaDocumento.subiendo,
      accion: accion,
    );
  }
}

/// Tomar la foto: el primario ámbar cuando falta o hay que rehacerla
/// (rechazada, vencida); con algo enviado que espera o vale, un secundario
/// «Cambiar», para que la tarjeta no compita con lo que sí falta.
Widget _accionCaptura(BuildContext context, ItemDocumento item) {
  final l10n = AppLocalizations.of(context);
  final selfie = item.tipo.esSelfie;
  final faltante = item.etapa == EtapaDocumento.faltante;
  final texto = switch ((selfie, faltante)) {
    (true, true) => l10n.documentosAccionSelfie,
    (true, false) => l10n.documentosAccionSelfieRepetir,
    (false, true) => l10n.documentosAccionCedula,
    (false, false) => l10n.documentosAccionCedulaCambiar,
  };
  final icono = selfie
      ? Icons.photo_camera_front_outlined
      : Icons.add_a_photo_outlined;
  final clave = Key('documento-${item.tipo.codigo}-accion');
  final secundaria =
      item.etapa == EtapaDocumento.enRevision ||
      item.etapa == EtapaDocumento.aprobado;
  if (secundaria) {
    return BotonSecundarioCampo(
      key: clave,
      texto: texto,
      icono: icono,
      anchoCompleto: true,
      enAcento: true,
      onPressed: () => _capturar(context, item),
    );
  }
  return BotonPrimarioCampo(
    key: clave,
    anchoCompleto: true,
    onPressed: () => _capturar(context, item),
    icono: icono,
    texto: texto,
  );
}

/// La miniatura de lo enviado (`url_miniatura`, firmada y de corta vida):
/// se descarga a memoria y, al tocarla, se ve en grande (`url_media`). Sin
/// imagen (un PDF o una vista previa que aún no existe), un ícono.
class _VistaPrevia extends StatefulWidget {
  const _VistaPrevia({required this.tipo, required this.version});

  final TipoDocumentoProveedor tipo;
  final VersionDocumento version;

  @override
  State<_VistaPrevia> createState() => _VistaPreviaState();
}

class _VistaPreviaState extends State<_VistaPrevia> {
  late Future<Uint8List?> _miniatura = _cargar();

  Future<Uint8List?> _cargar() async {
    final url = widget.version.urlMiniatura;
    if (url == null) return null;
    try {
      return await context.read<DocumentosCubit>().vistaPrevia(url);
    } on Object {
      return null;
    }
  }

  @override
  void didUpdateWidget(_VistaPrevia antes) {
    super.didUpdateWidget(antes);
    if (antes.version.id != widget.version.id) _miniatura = _cargar();
  }

  void _ampliar(Uint8List miniatura, String descripcion) {
    final cubit = context.read<DocumentosCubit>();
    final url = widget.version.urlMedia;
    final media = url == null
        ? Future<Uint8List?>.value(miniatura)
        : cubit.vistaPrevia(url).catchError((Object _) => miniatura);
    abrirVisorFotosCampo(
      context,
      fotos: [
        FotoGaleriaCampo(
          descripcion: descripcion,
          imagen: (ajuste) => FutureBuilder<Uint8List?>(
            future: media,
            builder: (_, s) => Image.memory(
              s.data ?? miniatura,
              fit: ajuste,
              gaplessPlayback: true,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = widget.tipo.etiqueta(l10n);
    const lado = 96.0;
    return FutureBuilder<Uint8List?>(
      future: _miniatura,
      builder: (context, s) {
        final bytes = s.data;
        final cargando = s.connectionState != ConnectionState.done;
        final Widget contenido = bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
            : Center(
                child: cargando
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Icon(Icons.image_outlined, color: paleta.textoSecundario),
              );
        return Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: bytes != null,
            label: l10n.documentosVerEnviado(nombre),
            child: Material(
              color: paleta.acentoContenedor,
              borderRadius: BorderRadius.circular(RadioCampo.chip),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('documento-${widget.tipo.codigo}-vista'),
                onTap: bytes == null ? null : () => _ampliar(bytes, nombre),
                child: SizedBox.square(dimension: lado, child: contenido),
              ),
            ),
          ),
        );
      },
    );
  }
}
