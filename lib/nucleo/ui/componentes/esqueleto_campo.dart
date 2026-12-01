import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Marcador de carga con la forma del contenido que viene — evita el salto
/// de layout al llegar los datos. Brilla con un barrido suave; con
/// "reducir movimiento" queda estático.
///
/// Se usa donde sí hay espera de red: el flavor cliente (online-first) y la
/// superficie del proveedor (ofertas, perfil, drones). En el lote (offline) los datos salen de `drift` y no hay
/// esqueleto: la pantalla ya tiene contenido.
class EsqueletoCampo extends StatefulWidget {
  const EsqueletoCampo({
    this.ancho,
    this.alto = 16,
    this.radio = 8,
    this.sobreCabecera = false,
    super.key,
  });

  /// Línea de texto de [lineas] líneas, la última más corta.
  static Widget texto({int lineas = 3, double alto = 14}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lineas; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == lineas - 1 ? 0 : 8),
            child: LayoutBuilder(
              builder: (context, c) => EsqueletoCampo(
                ancho: i == lineas - 1 && lineas > 1 ? c.maxWidth * 0.6 : null,
                alto: alto,
              ),
            ),
          ),
      ],
    );
  }

  final double? ancho;
  final double alto;
  final double radio;

  /// Bloque sobre la banda verde de cabecera: toma el tono del texto de la
  /// cabecera, tenue, en vez del gris de la superficie.
  final bool sobreCabecera;

  /// Opacidad del bloque sobre la cabecera y de su brillo.
  static const double opacidadSobreCabecera = 0.18;
  static const double opacidadBrilloSobreCabecera = 0.30;

  @override
  State<EsqueletoCampo> createState() => _EsqueletoCampoState();
}

class _EsqueletoCampoState extends State<EsqueletoCampo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador = AnimationController(
    vsync: this,
    duration: MovimientoCampo.esqueleto,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MovimientoCampo.reducido(context)) {
      _controlador.stop();
    } else if (!_controlador.isAnimating) {
      _controlador.repeat();
    }
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final base = widget.sobreCabecera
        ? paleta.sobreCabecera.withValues(
            alpha: EsqueletoCampo.opacidadSobreCabecera,
          )
        : paleta.colorEsqueleto;
    final brillo = widget.sobreCabecera
        ? paleta.sobreCabecera.withValues(
            alpha: EsqueletoCampo.opacidadBrilloSobreCabecera,
          )
        : paleta.colorEsqueletoBrillo;
    final bloque = AnimatedBuilder(
      animation: _controlador,
      builder: (context, _) {
        final t = _controlador.value;
        return Container(
          width: widget.ancho,
          height: widget.alto,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radio),
            gradient: _controlador.isAnimating
                ? LinearGradient(
                    begin: Alignment(-1.5 + 3 * t, 0),
                    end: Alignment(-0.5 + 3 * t, 0),
                    colors: [base, brillo, base],
                  )
                : null,
            color: _controlador.isAnimating ? null : base,
          ),
        );
      },
    );
    // Dentro de un [EsqueletoPantallaCampo] el «Cargando» se anuncia una sola
    // vez, en la raíz: los bloques no repiten la etiqueta.
    if (EsqueletoPantallaCampo.dentro(context)) return bloque;
    return Semantics(
      label: l10n.componentesCargando,
      excludeSemantics: true,
      child: bloque,
    );
  }
}

/// Raíz de un esqueleto de pantalla: anuncia «Cargando…» una sola vez y deja
/// a sus bloques [EsqueletoCampo] sin etiqueta propia. Anidado dentro de otro,
/// no repite el anuncio. Las variantes del catálogo lo traen puesto.
class EsqueletoPantallaCampo extends StatelessWidget {
  const EsqueletoPantallaCampo({required this.child, this.etiqueta, super.key});

  final Widget child;

  /// Lo que lee el lector de pantalla; por defecto, «Cargando».
  final String? etiqueta;

  /// Si [context] ya cuelga de una raíz de esqueleto.
  static bool dentro(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_RaizEsqueleto>() != null;

  @override
  Widget build(BuildContext context) {
    if (dentro(context)) return child;
    return Semantics(
      label: etiqueta ?? AppLocalizations.of(context).componentesCargando,
      excludeSemantics: true,
      child: _RaizEsqueleto(child: child),
    );
  }
}

class _RaizEsqueleto extends InheritedWidget {
  const _RaizEsqueleto({required super.child});

  @override
  bool updateShouldNotify(_RaizEsqueleto oldWidget) => false;
}
