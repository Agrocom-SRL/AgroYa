import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/permisos/presentation/hoja_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';

/// Abre la pantalla de un documento con su propio [DocumentosCubit] (desde
/// «Estado de tu cuenta», sin pasar por la lista). [alVolver] corre al
/// cerrarla (para releer el estado de la cuenta).
Future<void> abrirDocumento(
  BuildContext context,
  TipoDocumentoProveedor tipo, {
  VoidCallback? alVolver,
}) async {
  final l10n = AppLocalizations.of(context);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => DocumentosCubit(
          context.read<CuentaProveedorRepositorio>(),
          context.read<PreparadorFoto>(),
          l10n,
          versiones: context.read<VersionesDocumentosRepositorio?>(),
        )..cargar(),
        child: DocumentoDetallePantalla(tipo: tipo, cerrarAlTerminar: true),
      ),
    ),
  );
  alVolver?.call();
}

/// La pantalla dedicada de un documento (selfie, cédula anverso o reverso),
/// como página del perfil ([PaginaPerfilCampo]) con el nombre del documento
/// de título:
///
/// - arriba, lo enviado en grande (se toca para verlo a pantalla completa) o,
///   si aún no hay nada, el ícono del documento en un círculo de la marca;
/// - el estado, el motivo si fue rechazado y la vigencia;
/// - las instrucciones para tomar la foto;
/// - abajo, una sola acción: tomar la foto si falta, cambiarla si ya hay algo.
///   Las reglas de `puede_subir` son las de [ItemDocumento.puedeCapturar]: en
///   revisión siempre se reemplaza; aprobado, solo si el servidor lo permite
///   y con el aviso de que el actual sigue valiendo.
///
/// Lee el [DocumentosCubit] del contexto: el de «Mis documentos» (así, al
/// volver, la lista ya refleja el cambio) o uno propio ([abrirDocumento]).
class DocumentoDetallePantalla extends StatelessWidget {
  const DocumentoDetallePantalla({
    required this.tipo,
    this.cerrarAlTerminar = false,
    super.key,
  });

  final TipoDocumentoProveedor tipo;

  /// Cierra la pantalla cuando no queda nada por subir (ADR 0066). Desde la
  /// lista lo hace la lista, que cierra las dos.
  final bool cerrarAlTerminar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<DocumentosCubit, DocumentosEstado>(
      listenWhen: (antes, ahora) =>
          cerrarAlTerminar && ahora.terminado && !antes.terminado,
      listener: (context, _) => Navigator.of(context).maybePop(),
      builder: (context, estado) {
        final item = _item(estado);
        return PaginaPerfilCampo(
          titulo: tipo.etiqueta(l10n),
          cuerpo: _Cuerpo(estado: estado, item: item),
          pie: item == null || estado.cargando || !item.puedeCapturar
              ? null
              : ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: ladoTactilDocumentos(context),
                  ),
                  child: _Accion(item: item),
                ),
        );
      },
    );
  }

  ItemDocumento? _item(DocumentosEstado estado) {
    for (final i in estado.items) {
      if (i.tipo == tipo) return i;
    }
    return null;
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado, required this.item});

  final DocumentosEstado estado;
  final ItemDocumento? item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    if (estado.cargando && this.item == null) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        physics: const NeverScrollableScrollPhysics(),
        children: const [EsqueletoTarjetaDocumento()],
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
    final item = this.item;
    if (item == null) {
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
    final conVista =
        version != null &&
        version.urlMiniatura != null &&
        item.etapa != EtapaDocumento.subiendo;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        if (conVista)
          VistaPreviaDocumento(tipo: item.tipo, version: version)
        else
          _IconoGrande(
            icono: item.tipo.icono,
            enCurso: item.etapa == EtapaDocumento.subiendo,
          ),
        const SizedBox(height: EspaciadoCampo.l),
        Semantics(
          liveRegion: true,
          label: l10n.documentosSemantica(nombre, etapa),
          excludeSemantics: true,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChipEstadoMarketplace(
              key: Key('documento-${item.tipo.codigo}-estado'),
              etiqueta: etapa,
              tono: item.etapa.tono,
              icono: item.etapa.icono,
            ),
          ),
        ),
        if (motivo != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            key: Key('documento-${item.tipo.codigo}-motivo'),
            mensaje: motivo,
            tono: TonoAviso.error,
          ),
        ],
        if (item.reemplazoEnEspera) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            mensaje: l10n.versionesVigenteSigue,
            icono: Icons.verified_outlined,
          ),
        ],
        if (vigencia != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            vigencia,
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ],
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
        const SizedBox(height: EspaciadoCampo.l),
        Text(
          item.tipo.descripcion(l10n),
          key: Key('documento-${item.tipo.codigo}-instrucciones'),
          style: EscalaPaginaCampo.cuerpo(context),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          l10n.documentosDetallePrivacidad,
          style: EscalaPaginaCampo.secundario(
            context,
          ).copyWith(color: paleta.textoSecundario),
        ),
      ],
    );
  }
}

/// Sin nada enviado: el ícono del documento en un círculo de la marca (o el
/// progreso mientras se envía).
class _IconoGrande extends StatelessWidget {
  const _IconoGrande({required this.icono, required this.enCurso});

  final IconData icono;
  final bool enCurso;

  static const double _lado = 112;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: Center(
        child: Container(
          width: _lado,
          height: _lado,
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: enCurso
              ? SizedBox.square(
                  dimension: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: paleta.sobreAcentoContenedor,
                  ),
                )
              : Icon(icono, size: 56, color: paleta.sobreAcentoContenedor),
        ),
      ),
    );
  }
}

/// La acción única de la pantalla: tomar o cambiar la foto; tras un envío
/// fallido, reintentar (y, como texto, volver a tomarla).
class _Accion extends StatelessWidget {
  const _Accion({required this.item});

  final ItemDocumento item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DocumentosCubit>();
    final clave = Key('documento-${item.tipo.codigo}-accion');
    if (item.etapa == EtapaDocumento.errorEnvio) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotonPrimarioCampo(
            key: clave,
            anchoCompleto: true,
            onPressed: () => cubit.reintentar(item.tipo),
            icono: Icons.refresh_rounded,
            texto: l10n.documentosReintentar,
          ),
          TextButton(
            key: Key('documento-${item.tipo.codigo}-retomar'),
            style: TextButton.styleFrom(
              foregroundColor: context.paleta.acentoTexto,
              minimumSize: Size.fromHeight(ladoTactilDocumentos(context)),
            ),
            onPressed: () {
              cubit.descartar(item.tipo);
              capturarDocumento(context, item);
            },
            child: Text(l10n.documentosVolverATomar),
          ),
        ],
      );
    }
    final selfie = item.tipo.esSelfie;
    final faltante = item.etapa == EtapaDocumento.faltante;
    final texto = switch ((selfie, faltante)) {
      (true, true) => l10n.documentosAccionSelfie,
      (true, false) => l10n.documentosAccionSelfieRepetir,
      (false, true) => l10n.documentosAccionCedula,
      (false, false) => l10n.documentosAccionCedulaCambiar,
    };
    return BotonPrimarioCampo(
      key: clave,
      anchoCompleto: true,
      onPressed: () => capturarDocumento(context, item),
      icono: selfie
          ? Icons.photo_camera_front_outlined
          : Icons.add_a_photo_outlined,
      texto: texto,
    );
  }
}

/// Pide el permiso de cámara con el aviso del sistema (ninguna foto cae a la
/// galería), toma la foto, la muestra para confirmarla y la envía con la capa
/// de progreso. La foto vive solo en memoria (la maneja [DocumentosCubit]).
Future<void> capturarDocumento(BuildContext context, ItemDocumento item) async {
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

/// Lo enviado, en grande (`url_miniatura`, firmada y de corta vida): se
/// descarga a memoria y, al tocarlo, se ve a pantalla completa (`url_media`).
/// Sin imagen (un PDF o una vista previa que aún no existe), un ícono.
class VistaPreviaDocumento extends StatefulWidget {
  const VistaPreviaDocumento({
    required this.tipo,
    required this.version,
    super.key,
  });

  final TipoDocumentoProveedor tipo;
  final VersionDocumento version;

  @override
  State<VistaPreviaDocumento> createState() => _VistaPreviaDocumentoState();
}

class _VistaPreviaDocumentoState extends State<VistaPreviaDocumento> {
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
  void didUpdateWidget(VistaPreviaDocumento antes) {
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
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Icon(
                        Icons.image_outlined,
                        size: 48,
                        color: paleta.sobreAcentoContenedor,
                      ),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: bytes != null,
              label: l10n.documentosVerEnviado(nombre),
              excludeSemantics: true,
              child: Material(
                color: paleta.acentoContenedor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                  side: context.bordePerfil,
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('documento-${widget.tipo.codigo}-vista'),
                  onTap: bytes == null ? null : () => _ampliar(bytes, nombre),
                  child: AspectRatio(aspectRatio: 4 / 3, child: contenido),
                ),
              ),
            ),
            if (bytes != null) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              ExcludeSemantics(
                child: Text(
                  l10n.documentosDetalleTocaParaAmpliar,
                  textAlign: TextAlign.center,
                  style: TipografiaCampo.metadato.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
