import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'boton_secundario_campo.dart';
import 'cabecera_verde_campo.dart';
import 'esqueleto_campo.dart';
import 'galeria_fotos_campo.dart';
import 'visor_fotos_campo.dart';

/// En qué está la carga de las fotos de una [PaginaFotosCampo].
enum EstadoPaginaFotosCampo { cargando, listo, error, sinRed }

/// Página «todas las fotos»: cuadrícula de miniaturas bajo una cabecera con
/// volver. Tocar una abre el visor ([abrirVisorFotosCampo]) con
/// deslizamiento entre todas.
///
/// Cubre todos los estados: carga con esqueleto de la misma cuadrícula,
/// vacío con [textoVacio], error y sin red con «Reintentar» ([onReintentar]);
/// nunca finge un éxito. [ladoTactil] es el alto de la flecha y del botón
/// (48 por defecto; el operador pasa 56 o 72). Pinta la
/// [FotoGaleriaCampo.miniatura] y deja el original para el visor.
///
/// Las pantallas de cada app la usan con sus fotos (terreno del operador,
/// propiedad del cliente); la página no sabe de dónde vienen.
class PaginaFotosCampo extends StatefulWidget {
  const PaginaFotosCampo({
    required this.titulo,
    required this.fotos,
    this.estado = EstadoPaginaFotosCampo.listo,
    this.onReintentar,
    this.textoVacio,
    this.ladoTactil = ObjetivoTactilCampo.minimo,
    this.claveBase = 'pagina-foto',
    super.key,
  });

  final String titulo;
  final List<FotoGaleriaCampo> fotos;
  final EstadoPaginaFotosCampo estado;
  final VoidCallback? onReintentar;

  /// Lo que se dice sin fotos; por defecto, el texto común.
  final String? textoVacio;
  final double ladoTactil;

  /// Prefijo de las llaves de las miniaturas (`<claveBase>-<i>`).
  final String claveBase;

  @override
  State<PaginaFotosCampo> createState() => _PaginaFotosCampoState();
}

class _PaginaFotosCampoState extends State<PaginaFotosCampo> {
  final Object _id = Object();

  void _abrir(int i) => abrirVisorFotosCampo(
    context,
    fotos: widget.fotos,
    inicial: i,
    heroId: _id,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final conFotos =
        widget.estado == EstadoPaginaFotosCampo.listo &&
        widget.fotos.isNotEmpty;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraVerdeCampo(
            titulo: widget.titulo,
            subtitulo: conFotos
                ? l10n.galeriaTotalFotos(widget.fotos.length)
                : null,
            alVolver: () => Navigator.of(context).maybePop(),
            etiquetaVolver: l10n.componentesVolver,
            ladoVolver: widget.ladoTactil,
          ),
          Expanded(child: _cuerpo(l10n)),
        ],
      ),
    );
  }

  Widget _cuerpo(AppLocalizations l10n) {
    switch (widget.estado) {
      case EstadoPaginaFotosCampo.cargando:
        return Semantics(
          label: l10n.galeriaCargando,
          liveRegion: true,
          child: ExcludeSemantics(
            child: _Cuadricula(
              cantidad: 9,
              celda: (_) => const EsqueletoCampo(radio: RadioCampo.chip),
            ),
          ),
        );
      case EstadoPaginaFotosCampo.error:
        return _Aviso(
          icono: Icons.error_outline_rounded,
          texto: l10n.galeriaError,
          accion: _reintentar(l10n),
        );
      case EstadoPaginaFotosCampo.sinRed:
        return _Aviso(
          icono: Icons.wifi_off_rounded,
          texto: l10n.galeriaSinRed,
          accion: _reintentar(l10n),
        );
      case EstadoPaginaFotosCampo.listo:
        if (widget.fotos.isEmpty) {
          return _Aviso(
            icono: Icons.photo_library_outlined,
            texto: widget.textoVacio ?? l10n.galeriaSinFotos,
          );
        }
        return _Cuadricula(
          cantidad: widget.fotos.length,
          celda: (i) => _Miniatura(
            key: ValueKey('${widget.claveBase}-$i'),
            foto: widget.fotos[i],
            heroTag: (_id, i),
            alTocar: () => _abrir(i),
          ),
        );
    }
  }

  Widget? _reintentar(AppLocalizations l10n) => widget.onReintentar == null
      ? null
      : ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.ladoTactil),
          child: BotonSecundarioCampo(
            texto: l10n.galeriaReintentar,
            onPressed: widget.onReintentar,
          ),
        );
}

class _Cuadricula extends StatelessWidget {
  const _Cuadricula({required this.cantidad, required this.celda});

  final int cantidad;
  final Widget Function(int) celda;

  /// Miniatura mínima: con 360 de ancho caben tres por fila.
  static const double _ladoMinimo = 104;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final margen = EspaciadoCampo.margenLateral(c.maxWidth);
        final util = c.maxWidth - 2 * margen;
        final columnas = (util / (_ladoMinimo + EspaciadoCampo.xs))
            .floor()
            .clamp(2, 6);
        return GridView.builder(
          key: const ValueKey('pagina-fotos-cuadricula'),
          padding: EdgeInsets.fromLTRB(
            margen,
            EspaciadoCampo.m,
            margen,
            EspaciadoCampo.xl,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnas,
            mainAxisSpacing: EspaciadoCampo.xs,
            crossAxisSpacing: EspaciadoCampo.xs,
          ),
          itemCount: cantidad,
          itemBuilder: (context, i) => celda(i),
        );
      },
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({
    required this.foto,
    required this.heroTag,
    required this.alTocar,
    super.key,
  });

  final FotoGaleriaCampo foto;
  final Object heroTag;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      button: true,
      onTap: alTocar,
      label: foto.descripcion,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RadioCampo.chip),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(tag: heroTag, child: foto.paraMiniatura(BoxFit.cover)),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: alTocar),
            ),
          ],
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, this.accion});

  final IconData icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EspaciadoCampo.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(icono, size: 40, color: paleta.textoSecundario),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: TipografiaCampo.cuerpo.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            if (accion != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              accion!,
            ],
          ],
        ),
      ),
    );
  }
}
