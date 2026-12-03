import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../colores_campo.dart';
import '../imagenes_campo.dart';

/// Símbolo de AgroYa, el mismo en las dos apps. Sobre fondo oscuro o sobre una
/// foto ([sobreOscuro]) o con el tema oscuro usa la variante `-oscuro`, con el
/// verde aclarado para mantener el contraste.
class SimboloAgroYa extends StatelessWidget {
  const SimboloAgroYa({
    required this.alto,
    this.sobreOscuro = false,
    super.key,
  });

  /// Ancho/alto del PNG (`agroya-simbolo.png`, 86x96).
  static const double relacionAncho = 86 / 96;

  final double alto;
  final bool sobreOscuro;

  @override
  Widget build(BuildContext context) {
    final oscuro =
        sobreOscuro || Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      oscuro ? ImagenesCampo.simboloOscuro : ImagenesCampo.simbolo,
      width: alto * relacionAncho,
      height: alto,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }
}

/// El logo de AgroYa (símbolo y nombre) tal como va sobre una foto o sobre
/// `fondoProfundo`. Es lo que nombra a la app en pantalla: ninguna pantalla
/// escribe "AgroYa" además de mostrarlo (ver `CLAUDE.md`, convenciones).
///
/// Con [horizontal] muestra la versión apaisada, para donde el alto es escaso.
/// Con el tema oscuro o con [sobreOscuro] (sobre una foto) usa la variante
/// `-oscuro`.
///
/// [sombra] reproduce el `drop-shadow` del mockup con una copia del propio
/// PNG teñida de negro y desenfocada debajo, que sigue la silueta real del
/// logo, cosa que un `BoxShadow` rectangular no haría. Se apaga donde el
/// fondo ya es liso y oscuro (no aporta nada ahí).
///
/// El alto se fija desde la relación de aspecto del PNG, no se deja
/// calcular al cargar: así la pantalla reserva el espacio correcto desde el
/// primer frame (sin salto cuando decodifica) y, dentro de un
/// `IntrinsicHeight`, `RenderImage` no responde con el alto que tendría al
/// ancho total disponible, que es lo que hace cuando solo conoce `width`.
class LogoAgroYa extends StatelessWidget {
  const LogoAgroYa({
    this.ancho = 170,
    this.sombra = true,
    this.horizontal = false,
    this.sobreOscuro = false,
    super.key,
  });

  /// Alto/ancho del PNG vertical (`agroya-logo-vertical.png`, 160x127) y del
  /// horizontal (`agroya-logo-horizontal.png`, 240x60). Si el asset cambia de
  /// proporción, se actualiza acá.
  static const double relacionAlto = 127 / 160;
  static const double relacionAltoHorizontal = 60 / 240;

  final double ancho;
  final bool sombra;
  final bool horizontal;
  final bool sobreOscuro;

  double get _alto =>
      ancho * (horizontal ? relacionAltoHorizontal : relacionAlto);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final oscuro =
        sobreOscuro || Theme.of(context).brightness == Brightness.dark;
    final ruta = horizontal
        ? (oscuro
              ? ImagenesCampo.logoHorizontalOscuro
              : ImagenesCampo.logoHorizontal)
        : (oscuro
              ? ImagenesCampo.logoVerticalOscuro
              : ImagenesCampo.logoVertical);
    final logo = Image.asset(
      ruta,
      width: ancho,
      height: _alto,
      fit: BoxFit.contain,
      semanticLabel: l10n.componentesAgroya,
    );
    if (!sombra) return logo;
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0, 8),
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                ColoresCampo.sombraLogo,
                BlendMode.srcATop,
              ),
              child: Image.asset(
                ruta,
                width: ancho,
                height: _alto,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        logo,
      ],
    );
  }
}
