import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../paleta_campo.dart';

/// Barra de estado y de navegación del sistema transparentes, con iconos del
/// contraste correcto según el tema vigente. Se monta una sola vez por app,
/// en el `builder` del `MaterialApp`; las pantallas con banda propia (verde,
/// foto) siguen declarando su `AnnotatedRegion` y mandan sobre este.
///
/// Android 15 dibuja las apps de borde a borde: la barra de navegación no se
/// pinta sola, así que sin esto queda un bloque gris sobre el fondo.
class BarrasSistemaCampo extends StatelessWidget {
  const BarrasSistemaCampo({required this.child, super.key});

  final Widget child;

  /// Estilo de las barras para un [brillo] de tema.
  static SystemUiOverlayStyle estilo(Brightness brillo) {
    final iconos = brillo == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconos,
      statusBarBrightness: brillo,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconos,
      systemNavigationBarContrastEnforced: false,
    );
  }

  /// Estilo bajo una banda oscura que llega a sangre bajo la barra de
  /// estado (la cabecera verde, una foto): la barra sigue transparente, la
  /// hora y la batería van claras y la barra de navegación sigue el tema de
  /// la página ([brilloTema]).
  ///
  /// Nunca usar `SystemUiOverlayStyle.light` o `.dark` a secas: no traen
  /// `statusBarColor` y Android (antes del 15) conserva el último color
  /// opaco que pidió otra pantalla, que tapa la banda con una franja del
  /// fondo; además `.light` pinta de negro la barra de navegación.
  static SystemUiOverlayStyle sobreBanda(Brightness brilloTema) =>
      estilo(brilloTema).copyWith(
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estilo(Theme.of(context).brightness),
      child: child,
    );
  }
}

/// Lo que le falta a una pantalla de borde a borde para el relleno inferior:
/// el alto de la barra de navegación del sistema (o del indicador de gestos).
extension InsetsSeguros on BuildContext {
  /// Inset inferior del sistema, para sumarlo al relleno de una lista.
  double get insetInferior => MediaQuery.viewPaddingOf(this).bottom;
}

/// Pinta el fondo de la app tras la barra de estado cuando el contenido ya
/// se desplazó más allá de [umbral] píxeles, para que la hora y los iconos no
/// queden encima del texto. Con el contenido en reposo (mapa o cabecera a
/// sangre) no pinta nada.
class ScrimBarraEstadoCampo extends StatefulWidget {
  const ScrimBarraEstadoCampo({
    required this.child,
    this.umbral = 0,
    super.key,
  });

  final Widget child;

  /// Desplazamiento a partir del cual aparece el fondo tras la barra.
  final double umbral;

  @override
  State<ScrimBarraEstadoCampo> createState() => _ScrimBarraEstadoCampoState();
}

class _ScrimBarraEstadoCampoState extends State<ScrimBarraEstadoCampo> {
  bool _visible = false;

  bool _alDesplazar(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final visible = n.metrics.pixels > widget.umbral;
    if (visible != _visible) setState(() => _visible = visible);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.viewPaddingOf(context).top;
    final paleta = context.paleta;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _alDesplazar,
          child: widget.child,
        ),
        if (_visible && alto > 0)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: alto,
            child: IgnorePointer(
              child: ColoredBox(
                key: const ValueKey('scrim-barra-estado'),
                color: paleta.fondo,
              ),
            ),
          ),
      ],
    );
  }
}
