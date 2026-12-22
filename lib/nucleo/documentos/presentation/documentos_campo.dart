import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../versiones_archivo.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/chip_estado_marketplace.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';

/// Lado táctil de las acciones de las páginas de documentos del operador: 56
/// (guantes) y 72 en el oscuro de campo, el que se usa a pleno sol.
double ladoTactilDocumentos(BuildContext context) => context.paleta.esCampo
    ? ObjetivoTactilCampo.campo
    : ObjetivoTactilCampo.guantes;

/// Color del estado escrito en texto (no en pastilla): el tono semántico en su
/// variante de texto, AA en el cliente y AAA en el operador.
Color colorTextoEstado(BuildContext context, TonoEstado tono) {
  final paleta = context.paleta;
  return switch (tono) {
    TonoEstado.exito => paleta.acentoTexto,
    TonoEstado.info => paleta.info,
    TonoEstado.error => paleta.error,
    TonoEstado.alerta => paleta.alerta,
    _ => paleta.textoSecundario,
  };
}

/// Una fila de la lista de documentos de las dos apps (selfie, cédula,
/// documento de identidad), dentro de un [GrupoFilasCampo]: ícono del
/// documento, el estado en texto chico con su color, el nombre y, a la
/// derecha, el ícono del estado y el chevron. No lleva botones: toda la fila
/// abre la pantalla dedicada del documento ([PaginaDocumentoCampo]).
///
/// La llave `documento-[codigo]` queda en la parte tocable.
class FilaDocumentoCampo extends StatelessWidget {
  const FilaDocumentoCampo({
    required this.codigo,
    required this.icono,
    required this.nombre,
    required this.etiquetaEstado,
    required this.iconoEstado,
    required this.tonoEstado,
    required this.alToque,
    this.enCurso = false,
    super.key,
  });

  final String codigo;
  final IconData icono;
  final String nombre;
  final String etiquetaEstado;
  final IconData iconoEstado;
  final TonoEstado tonoEstado;
  final VoidCallback alToque;

  /// El documento se está enviando: la casilla muestra el progreso.
  final bool enCurso;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final color = colorTextoEstado(context, tonoEstado);
    return Semantics(
      button: true,
      onTap: alToque,
      label: l10n.documentosSemantica(nombre, etiquetaEstado),
      hint: l10n.documentosFilaPista,
      excludeSemantics: true,
      child: PresionableCampo(
        key: Key('documento-$codigo'),
        onTap: alToque,
        forma: BorderRadius.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ladoTactilDocumentos(context)),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.m,
            ),
            child: Row(
              children: [
                if (enCurso)
                  SizedBox.square(
                    dimension: FilaAjusteCampo.ladoIcono,
                    child: Padding(
                      padding: const EdgeInsets.all(EspaciadoCampo.s),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: paleta.acentoTexto,
                      ),
                    ),
                  )
                else
                  IconoBurbujaCampo(icono, tamano: FilaAjusteCampo.ladoIcono),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etiquetaEstado,
                        key: Key('documento-$codigo-etapa'),
                        style: TipografiaCampo.metadatoFuerte.copyWith(
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nombre,
                        style: EscalaPaginaCampo.tituloFila(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Icon(iconoEstado, color: color, size: 22),
                Icon(
                  Icons.chevron_right_rounded,
                  color: paleta.textoSecundario,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La pantalla dedicada de un documento, igual en las dos apps, como página
/// del perfil ([PaginaPerfilCampo]) con el nombre del documento de título:
///
/// - arriba, lo enviado en grande ([vistaPrevia]) o, si no hay, la
///   [ilustracion] del documento (o su [icono] en un círculo de la marca);
/// - una tarjeta con el nombre del documento y, en su esquina superior
///   derecha, el estado en su pastilla; debajo, la [vigencia], las
///   [instrucciones] y la nota de privacidad (mucha gente no lee la barra);
/// - el [motivo] de un rechazo, la [nota] (la aprobada sigue valiendo) y el
///   [aviso] de la captura;
/// - lo [extra] del flavor (las versiones del cliente);
/// - abajo, una sola [accion] (tomar o cambiar la foto).
///
/// [alterno] reemplaza el cuerpo mientras carga o tras un error.
class PaginaDocumentoCampo extends StatelessWidget {
  const PaginaDocumentoCampo({
    required this.titulo,
    required this.codigo,
    required this.icono,
    required this.etiquetaEstado,
    required this.iconoEstado,
    required this.tonoEstado,
    required this.instrucciones,
    this.ilustracion,
    this.enCurso = false,
    this.vistaPrevia,
    this.motivo,
    this.nota,
    this.vigencia,
    this.aviso,
    this.extra = const [],
    this.accion,
    this.alterno,
    super.key,
  });

  final String titulo;
  final String codigo;
  final IconData icono;
  final String etiquetaEstado;
  final IconData iconoEstado;
  final TonoEstado tonoEstado;
  final String instrucciones;

  /// Lo que se ve mientras no hay nada enviado; sin ella, el [icono].
  final IlustracionCampo? ilustracion;
  final bool enCurso;
  final Widget? vistaPrevia;
  final String? motivo;
  final String? nota;
  final String? vigencia;
  final String? aviso;
  final List<Widget> extra;
  final Widget? accion;
  final Widget? alterno;

  @override
  Widget build(BuildContext context) {
    final accion = this.accion;
    return PaginaPerfilCampo(
      titulo: titulo,
      cuerpo: alterno ?? _cuerpo(context),
      pie: alterno != null || accion == null
          ? null
          : ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: ladoTactilDocumentos(context),
              ),
              child: accion,
            ),
    );
  }

  Widget _cuerpo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final motivo = this.motivo;
    final nota = this.nota;
    final vigencia = this.vigencia;
    final aviso = this.aviso;
    final ilustracion = this.ilustracion;
    final Widget visual =
        vistaPrevia ??
        (ilustracion != null && !enCurso
            ? _IlustracionDocumento(
                ilustracion: ilustracion,
                respaldo: _IconoGrande(icono: icono, enCurso: false),
              )
            : _IconoGrande(icono: icono, enCurso: enCurso));
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        visual,
        const SizedBox(height: EspaciadoCampo.l),
        TarjetaPaginaCampo(
          key: Key('documento-$codigo-tarjeta'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // La pastilla va arriba a la derecha y no pasa de la mitad del
              // ancho: con un nombre largo, el nombre se parte en líneas.
              LayoutBuilder(
                builder: (context, c) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          titulo,
                          key: Key('documento-$codigo-titulo'),
                          style: EscalaPaginaCampo.tituloFila(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: EspaciadoCampo.m),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth / 2),
                      child: Semantics(
                        liveRegion: true,
                        label: l10n.documentosSemantica(titulo, etiquetaEstado),
                        excludeSemantics: true,
                        child: ChipEstadoMarketplace(
                          key: Key('documento-$codigo-estado'),
                          etiqueta: etiquetaEstado,
                          tono: tonoEstado,
                          icono: iconoEstado,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (vigencia != null) ...[
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  vigencia,
                  style: TipografiaCampo.metadato.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ],
              const SizedBox(height: EspaciadoCampo.m),
              Text(
                instrucciones,
                key: Key('documento-$codigo-instrucciones'),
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
          ),
        ),
        if (motivo != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            key: Key('documento-$codigo-motivo'),
            mensaje: motivo,
            tono: TonoAviso.error,
          ),
        ],
        if (nota != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(mensaje: nota, icono: Icons.verified_outlined),
        ],
        if (aviso != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(mensaje: aviso, tono: TonoAviso.error),
          ),
        ],
        for (final w in extra) ...[const SizedBox(height: EspaciadoCampo.m), w],
      ],
    );
  }
}

/// Sin nada enviado: la ilustración del documento en el mismo espacio que
/// ocupa la vista previa (4:3 del ancho), para que la pantalla no salte al
/// enviar la foto.
class _IlustracionDocumento extends StatelessWidget {
  const _IlustracionDocumento({
    required this.ilustracion,
    required this.respaldo,
  });

  final IlustracionCampo ilustracion;
  final Widget respaldo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => IlustracionEstadoCampo(
        key: Key('documento-ilustracion-${ilustracion.archivo}'),
        ilustracion: ilustracion,
        respaldo: respaldo,
        altoDisponible:
            c.maxWidth * 3 / 4 / IlustracionMedidasCampo.fraccionAlto,
      ),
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

/// Lo enviado, en grande (`url_miniatura`, firmada y de corta vida): se
/// descarga a memoria y, al tocarlo, se ve a pantalla completa (`url_media`).
/// Sin imagen (un PDF o una vista previa que aún no existe), un ícono.
class VistaPreviaDocumentoCampo extends StatefulWidget {
  const VistaPreviaDocumentoCampo({
    required this.codigo,
    required this.nombre,
    required this.version,
    required this.descargar,
    super.key,
  });

  final String codigo;
  final String nombre;
  final VersionDocumento version;

  /// Descarga a memoria una URL firmada (`vistaPrevia` del repositorio).
  final Future<Uint8List?> Function(String url) descargar;

  @override
  State<VistaPreviaDocumentoCampo> createState() =>
      _VistaPreviaDocumentoCampoState();
}

class _VistaPreviaDocumentoCampoState extends State<VistaPreviaDocumentoCampo> {
  late Future<Uint8List?> _miniatura = _cargar();

  Future<Uint8List?> _cargar() async {
    final url = widget.version.urlMiniatura;
    if (url == null) return null;
    try {
      return await widget.descargar(url);
    } on Object {
      return null;
    }
  }

  @override
  void didUpdateWidget(VistaPreviaDocumentoCampo antes) {
    super.didUpdateWidget(antes);
    if (antes.version.id != widget.version.id) _miniatura = _cargar();
  }

  void _ampliar(Uint8List miniatura, String descripcion) {
    final url = widget.version.urlMedia;
    final media = url == null
        ? Future<Uint8List?>.value(miniatura)
        : widget.descargar(url).catchError((Object _) => miniatura);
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
    final nombre = widget.nombre;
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
                  key: Key('documento-${widget.codigo}-vista'),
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
