import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../saludo_por_hora.dart';
import '../tipografia_campo.dart';

/// Saludo por hora sobre un mapa, SIN fondo propio: dos líneas de texto,
/// «Buenos días» en el texto principal de la paleta y «Hola, Hugo» con el
/// nombre en el verde de marca ([PaletaCampo.acentoTexto], su variante clara
/// en el modo campo), alineadas al margen. Se lee como un encabezado.
///
/// La legibilidad no sale de un contenedor sino del texto: en el tema claro,
/// texto oscuro con un halo blanco; en el modo campo, texto claro con sombra
/// negra y, detrás del borde superior del mapa, un [VeloSuperiorMapaCampo]
/// (degradado del mapa, no fondo del texto). Sobre un mapa su escalado se
/// acota a [escalaMaxima] (como el título de una barra de Material), para que
/// quede sitio al mapa, y el nombre baja a dos líneas en vez de ocultarse.
class SaludoSobreMapaCampo extends StatelessWidget {
  const SaludoSobreMapaCampo({
    required this.franja,
    this.nombre,
    this.colapsaConTextoGrande = true,
    super.key,
  });

  /// Acota el texto grande a [escalaMaxima] (el mapa no tiene sitio para
  /// más); en una pantalla con espacio (el inicio del cliente) se apaga.
  final bool colapsaConTextoGrande;

  final FranjaDelDia franja;

  /// Nombre de pila; sin él se muestra solo la franja.
  final String? nombre;

  /// Tope del escalado del saludo sobre un mapa.
  static const double escalaMaxima = 1.34;

  static List<Shadow> sombras(PaletaCampo paleta) {
    final color = paleta.esCampo
        ? ColoresCampo.sombraTextoMapa
        : ColoresCampo.haloTextoMapa;
    return [
      Shadow(color: color, blurRadius: 2),
      Shadow(color: color, blurRadius: 8),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = this.nombre?.trim() ?? '';
    final sistema = MediaQuery.textScalerOf(context);
    final escala = colapsaConTextoGrande
        ? sistema.clamp(maxScaleFactor: escalaMaxima)
        : sistema;
    final dosLineas = !colapsaConTextoGrande || sistema.scale(1) > 1;
    final sombras = SaludoSobreMapaCampo.sombras(paleta);
    final saludo = franja.saludo(l10n);
    final hola = nombre.isEmpty ? null : l10n.inicioHola(nombre);
    return Semantics(
      header: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            saludo,
            key: const ValueKey('saludo-franja'),
            textScaler: escala,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TipografiaCampo.etiquetaCampo.copyWith(
              fontWeight: FontWeight.w600,
              color: paleta.texto,
              shadows: sombras,
            ),
          ),
          if (hola != null)
            Text.rich(
              TextSpan(
                text: nombre.isEmpty
                    ? hola
                    : hola.substring(0, hola.lastIndexOf(nombre)),
                children: [
                  if (nombre.isNotEmpty)
                    TextSpan(
                      text: hola.substring(hola.lastIndexOf(nombre)),
                      style: TextStyle(color: paleta.acentoTexto),
                    ),
                ],
              ),
              key: const ValueKey('saludo-hola'),
              textScaler: escala,
              maxLines: dosLineas ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: TipografiaCampo.tituloPagina.copyWith(
                color: paleta.texto,
                shadows: sombras,
              ),
            ),
        ],
      ),
    );
  }
}

/// Degradado del velo del mapa SOLO en su borde superior, para que el saludo
/// (texto sin fondo) se lea en el modo campo aunque la tesela sea clara.
/// No es un fondo del texto: va por debajo de todos los controles, no recibe
/// toques, es opaco al 80 % tras el texto y se desvanece hacia abajo. En el
/// tema claro no pinta nada (texto oscuro con halo basta: más de 7:1).
class VeloSuperiorMapaCampo extends StatelessWidget {
  const VeloSuperiorMapaCampo({required this.alto, super.key});

  final double alto;

  /// Opacidad del velo detrás del texto, sobre el fondo de la paleta.
  static const double opacidad = 0.8;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    if (!paleta.esCampo) return const SizedBox.shrink();
    final base = paleta.fondo;
    return IgnorePointer(
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                base.withValues(alpha: opacidad),
                base.withValues(alpha: opacidad),
                base.withValues(alpha: 0),
              ],
              stops: const [0, 0.6, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// La cabecera de las dos apps: [avatar] a la izquierda, el saludo en dos
/// líneas a continuación y, a la derecha, [accion] (la campana). El avatar y
/// la acción traen su propia área táctil; el saludo toma el ancho que sobra.
class SaludoConAvatarCampo extends StatelessWidget {
  const SaludoConAvatarCampo({
    required this.franja,
    required this.avatar,
    this.nombre,
    this.accion,
    this.colapsaConTextoGrande = true,
    super.key,
  });

  final FranjaDelDia franja;
  final String? nombre;
  final Widget avatar;
  final Widget? accion;
  final bool colapsaConTextoGrande;

  /// Separación entre el avatar y el saludo.
  static const double separacion = 12;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        avatar,
        const SizedBox(width: separacion),
        Expanded(
          child: SaludoSobreMapaCampo(
            key: const ValueKey('saludo-texto'),
            franja: franja,
            nombre: nombre,
            colapsaConTextoGrande: colapsaConTextoGrande,
          ),
        ),
        if (accion != null) ...[const SizedBox(width: 8), accion!],
      ],
    );
  }
}
