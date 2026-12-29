import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Cuánto del mapa tapa lo que flota encima (la cabecera medida arriba, la
/// esquina de la hoja abajo y las columnas de botones a los lados). Lo pone
/// `MapaConHojaCampo` y lo lee lo que va dentro del mapa y tiene texto
/// (`MapaNoDisponibleCampo`); Google Maps no lo usa.
class AreaTapadaMapaCampo extends InheritedWidget {
  const AreaTapadaMapaCampo({
    required this.tapado,
    required super.child,
    super.key,
  });

  final EdgeInsets tapado;

  static EdgeInsets? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AreaTapadaMapaCampo>()?.tapado;

  @override
  bool updateShouldNotify(AreaTapadaMapaCampo anterior) =>
      tapado != anterior.tapado;
}

/// Avisa el alto real de [child] después de cada layout en que cambia.
class MedidorDeAltoCampo extends SingleChildRenderObjectWidget {
  const MedidorDeAltoCampo({
    required this.alMedir,
    required super.child,
    super.key,
  });

  final ValueChanged<double> alMedir;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMedidor(alMedir);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMedidor).alMedir = alMedir;
}

class _RenderMedidor extends RenderProxyBox {
  _RenderMedidor(this.alMedir);

  ValueChanged<double> alMedir;
  double? _alto;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _alto) return;
    _alto = size.height;
    // No se puede pedir otro cuadro desde el layout: se avisa al terminarlo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) alMedir(size.height);
    });
  }
}
