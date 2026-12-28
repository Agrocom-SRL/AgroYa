import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'galeria_fotos_campo.dart';

/// Abre las fotos a pantalla completa, en la [inicial]: deslizar entre ellas,
/// pellizcar para acercar, «2 de 5» arriba (con una sola foto no hay
/// contador; el lector oye la descripción de la imagen), cerrar con ✕ o arrastrando hacia
/// abajo. Con [heroId] (el de la galería que lo abre) la foto sale de su
/// celda con una transición corta; sin ella, o con «reducir movimiento», solo
/// aparece.
void abrirVisorFotosCampo(
  BuildContext context, {
  required List<FotoGaleriaCampo> fotos,
  int inicial = 0,
  Object? heroId,
}) {
  if (fotos.isEmpty) return;
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: MovimientoCampo.duracion(
        context,
        MovimientoCampo.rapida,
      ),
      reverseTransitionDuration: MovimientoCampo.duracion(
        context,
        MovimientoCampo.rapida,
      ),
      pageBuilder: (_, _, _) => VisorFotosCampo(
        fotos: fotos,
        inicial: inicial.clamp(0, fotos.length - 1),
        heroId: heroId,
      ),
      transitionsBuilder: (_, animacion, _, hijo) =>
          FadeTransition(opacity: animacion, child: hijo),
    ),
  );
}

/// El visor de fotos a pantalla completa sobre fondo negro
/// ([ColoresCampo.visorFoto]). Cada foto se pellizca hasta 4 veces; con zoom
/// se desplaza dentro de la foto y el deslizamiento entre fotos y el gesto de
/// cerrar quedan quietos hasta volver al tamaño original. Doble toque alterna
/// el zoom.
class VisorFotosCampo extends StatefulWidget {
  const VisorFotosCampo({
    required this.fotos,
    this.inicial = 0,
    this.heroId,
    super.key,
  });

  final List<FotoGaleriaCampo> fotos;
  final int inicial;
  final Object? heroId;

  @override
  State<VisorFotosCampo> createState() => _VisorFotosCampoState();
}

class _VisorFotosCampoState extends State<VisorFotosCampo> {
  late final PageController _paginas = PageController(
    initialPage: widget.inicial,
  );
  late int _actual = widget.inicial;
  bool _ampliada = false;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _cerrar() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = widget.fotos.length;
    return Scaffold(
      backgroundColor: ColoresCampo.visorFoto,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Dismissible(
            key: const ValueKey('visor-fotos-cerrar-gesto'),
            direction: _ampliada
                ? DismissDirection.none
                : DismissDirection.down,
            onDismissed: (_) => _cerrar(),
            child: PageView.builder(
              key: const ValueKey('visor-fotos-paginas'),
              controller: _paginas,
              itemCount: total,
              physics: _ampliada ? const NeverScrollableScrollPhysics() : null,
              onPageChanged: (i) => setState(() => _actual = i),
              itemBuilder: (context, i) => _PaginaFoto(
                foto: widget.fotos[i],
                heroTag: widget.heroId == null ? null : (widget.heroId!, i),
                alAmpliar: (ampliada) {
                  if (i == _actual && ampliada != _ampliada) {
                    setState(() => _ampliada = ampliada);
                  }
                },
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(EspaciadoCampo.s),
                child: Row(
                  children: [
                    Tooltip(
                      message: l10n.galeriaCerrar,
                      child: Semantics(
                        button: true,
                        onTap: _cerrar,
                        label: l10n.galeriaCerrar,
                        excludeSemantics: true,
                        child: GestureDetector(
                          key: const ValueKey('visor-fotos-cerrar'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _cerrar,
                          child: SizedBox.square(
                            dimension: ObjetivoTactilCampo.minimo,
                            child: Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: paleta.grafito.withValues(alpha: 0.6),
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox.square(
                                  dimension: ControlFlotanteCampo.visible,
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: paleta.sobreGrafito,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (total > 1) ...[
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            l10n.galeriaContador(_actual + 1, total),
                            key: const ValueKey('visor-fotos-contador'),
                            textAlign: TextAlign.center,
                            style: TipografiaCampo.dato.copyWith(
                              color: paleta.sobreGrafito,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      // Equilibra la fila para que el contador quede al centro.
                      const SizedBox.square(
                        dimension: ObjetivoTactilCampo.minimo,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginaFoto extends StatefulWidget {
  const _PaginaFoto({
    required this.foto,
    required this.heroTag,
    required this.alAmpliar,
  });

  final FotoGaleriaCampo foto;
  final Object? heroTag;
  final ValueChanged<bool> alAmpliar;

  @override
  State<_PaginaFoto> createState() => _PaginaFotoState();
}

class _PaginaFotoState extends State<_PaginaFoto> {
  static const double _zoomMaximo = 4;
  static const double _zoomDobleToque = 2.5;

  final _transformacion = TransformationController();
  bool _ampliada = false;

  @override
  void initState() {
    super.initState();
    _transformacion.addListener(_alCambiar);
  }

  @override
  void dispose() {
    _transformacion
      ..removeListener(_alCambiar)
      ..dispose();
    super.dispose();
  }

  void _alCambiar() {
    final ampliada = _transformacion.value.getMaxScaleOnAxis() > 1.02;
    if (ampliada == _ampliada) return;
    _ampliada = ampliada;
    widget.alAmpliar(ampliada);
    // El cambio de `panEnabled` se pinta en el cuadro siguiente.
    if (mounted) setState(() {});
  }

  void _dobleToque(Size tamano) {
    if (_ampliada) {
      _transformacion.value = Matrix4.identity();
      return;
    }
    final dx = tamano.width * (_zoomDobleToque - 1) / 2;
    final dy = tamano.height * (_zoomDobleToque - 1) / 2;
    _transformacion.value = Matrix4.identity()
      ..translateByDouble(-dx, -dy, 0, 1)
      ..scaleByDouble(_zoomDobleToque, _zoomDobleToque, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    Widget visor = LayoutBuilder(
      builder: (context, c) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => _dobleToque(c.biggest),
        child: InteractiveViewer(
          transformationController: _transformacion,
          maxScale: _zoomMaximo,
          panEnabled: _ampliada,
          child: SizedBox.fromSize(
            size: c.biggest,
            child: widget.foto.imagen(BoxFit.contain),
          ),
        ),
      ),
    );
    final tag = widget.heroTag;
    if (tag != null) visor = Hero(tag: tag, child: visor);
    return Semantics(
      image: true,
      container: widget.foto.conAcciones,
      label: widget.foto.descripcion,
      excludeSemantics: !widget.foto.conAcciones,
      child: visor,
    );
  }
}
