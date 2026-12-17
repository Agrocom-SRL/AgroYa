import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';
import 'cabecera_perfil_campo.dart';
import 'cabecera_verde_campo.dart';
import 'fondo_pasto_campo.dart';
import 'barras_sistema_campo.dart';

/// La cabecera de perfil ([CabeceraPerfilCampo]) como sliver: expandida es la
/// misma banda con pasto, foto, insignia, menú, avatar, nombre, detalle y
/// estrellas; al desplazar la página colapsa a una barra fija con el nombre y
/// el menú sobre el verde con pasto de las demás cabeceras.
///
/// La interpolación sigue directamente el desplazamiento (no hay animación
/// propia, así que «reducir movimiento» ya se respeta): con `t` entre 0 y 1
/// según cuánto se colapsó, la insignia se desvanece primero, luego el
/// avatar, el detalle y las estrellas (que además se achican y suben con la
/// página), y al final aparece el nombre en la barra. La foto y el velo del
/// perfil dan paso al velo de las cabeceras de página.
///
/// Su alto expandido se mide con el texto real (escala del sistema incluida):
/// a 200 % la cabecera crece lo necesario y el nombre y el detalle se
/// recortan con elipsis tras dos líneas.
class SliverCabeceraPerfilCampo extends StatelessWidget {
  const SliverCabeceraPerfilCampo({
    required this.avatar,
    required this.nombre,
    this.detalle,
    this.extra,
    this.accion,
    this.insignia,
    this.imagen,
    this.alineacionImagen = Alignment.center,
    this.alturaAvatar = 88,
    super.key,
  });

  final Widget avatar;
  final String nombre;
  final String? detalle;
  final Widget? extra;

  /// Menú ⋮ de la esquina superior derecha; queda en la barra colapsada.
  final Widget? accion;

  /// Insignia de la esquina superior izquierda; se desvanece al colapsar.
  final Widget? insignia;

  final String? imagen;
  final AlignmentGeometry alineacionImagen;

  /// Alto del [avatar], para medir la cabecera expandida.
  final double alturaAvatar;

  /// Alto de la barra colapsada, bajo la barra de estado.
  static const double alturaBarra = kToolbarHeight;

  /// Fracción del colapso en que ya no se ve la insignia.
  static const double finInsignia = 0.4;

  /// Fracción del colapso en que ya no se ve el contenido expandido.
  static const double finContenido = 0.5;

  /// Fracción del colapso en que empieza a verse el nombre de la barra.
  static const double inicioTitulo = 0.6;

  /// Escala mínima del contenido al desvanecerse.
  static const double escalaMinima = 0.85;

  /// Alto expandido para el [ancho] dado, la barra de estado de [arriba] y el
  /// texto a la escala del sistema, medido con los mismos estilos que pinta
  /// [ContenidoPerfilCampo].
  @visibleForTesting
  static double altoExpandido({
    required BuildContext context,
    required double ancho,
    required double arriba,
    required String nombre,
    required String? detalle,
    required bool conExtra,
    required double alturaAvatar,
  }) {
    final texto = Theme.of(context).textTheme;
    final escala = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final disponible = math.max(0.0, ancho - 2 * EspaciadoCampo.l);
    double medir(String t, TextStyle? e, int lineas) {
      final p = TextPainter(
        text: TextSpan(
          text: t,
          style: DefaultTextStyle.of(context).style.merge(e),
        ),
        textDirection: dir,
        textScaler: escala,
        maxLines: lineas,
        ellipsis: '…',
      )..layout(maxWidth: disponible);
      final alto = p.height;
      p.dispose();
      return alto;
    }

    var alto =
        arriba + EspaciadoCampo.s + ObjetivoTactilCampo.minimo + alturaAvatar;
    alto += EspaciadoCampo.m + medir(nombre, texto.headlineSmall, 2);
    if (detalle != null) {
      alto += EspaciadoCampo.xs + medir(detalle, texto.bodyMedium, 2);
    }
    if (conExtra) {
      alto +=
          EspaciadoCampo.s +
          math.max(
            ObjetivoTactilCampo.minimo,
            medir(
              '5,0',
              texto.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              1,
            ),
          );
    }
    return alto + EspaciadoCampo.xl;
  }

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return SliverLayoutBuilder(
      builder: (context, restricciones) {
        final max = altoExpandido(
          context: context,
          ancho: restricciones.crossAxisExtent,
          arriba: arriba,
          nombre: nombre,
          detalle: detalle,
          conExtra: extra != null,
          alturaAvatar: alturaAvatar,
        );
        final min = math.min(max, arriba + alturaBarra);
        return SliverPersistentHeader(
          pinned: true,
          delegate: _Delegado(
            cabecera: this,
            max: max,
            min: min,
            arriba: arriba,
          ),
        );
      },
    );
  }
}

class _Delegado extends SliverPersistentHeaderDelegate {
  _Delegado({
    required this.cabecera,
    required this.max,
    required this.min,
    required this.arriba,
  });

  final SliverCabeceraPerfilCampo cabecera;
  final double max;
  final double min;
  final double arriba;

  @override
  double get maxExtent => max;

  @override
  double get minExtent => min;

  @override
  bool shouldRebuild(covariant _Delegado anterior) => true;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final rango = max - min;
    final t = rango <= 0 ? 0.0 : (shrinkOffset / rango).clamp(0.0, 1.0);
    return _CabeceraColapsable(
      cabecera: cabecera,
      t: t,
      desplazamiento: shrinkOffset.clamp(0.0, rango),
      max: max,
      arriba: arriba,
    );
  }
}

/// Fracción de 0 a 1 de [t] entre [desde] y [hasta].
double _tramo(double t, double desde, double hasta) =>
    ((t - desde) / (hasta - desde)).clamp(0.0, 1.0);

class _CabeceraColapsable extends StatelessWidget {
  const _CabeceraColapsable({
    required this.cabecera,
    required this.t,
    required this.desplazamiento,
    required this.max,
    required this.arriba,
  });

  final SliverCabeceraPerfilCampo cabecera;
  final double t;
  final double desplazamiento;
  final double max;
  final double arriba;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final forma = BorderRadius.vertical(
      bottom: Radius.circular(
        RadioCampo.tarjeta +
            (CabeceraVerdeCampo.radio - RadioCampo.tarjeta) * t,
      ),
    );

    final opInsignia = 1 - _tramo(t, 0, SliverCabeceraPerfilCampo.finInsignia);
    final opContenido =
        1 - _tramo(t, 0, SliverCabeceraPerfilCampo.finContenido);
    final opTitulo = _tramo(t, SliverCabeceraPerfilCampo.inicioTitulo, 1);
    final escala =
        1 -
        (1 - SliverCabeceraPerfilCampo.escalaMinima) *
            _tramo(t, 0, SliverCabeceraPerfilCampo.finContenido);

    // La fila superior baja de 8 a 4 dp para centrar el menú en la barra.
    const alturaFila = ObjetivoTactilCampo.minimo;
    const margenFila = (SliverCabeceraPerfilCampo.alturaBarra - alturaFila) / 2;
    final arribaFila =
        arriba + EspaciadoCampo.s + (margenFila - EspaciadoCampo.s) * t;
    final arribaContenido =
        arriba + EspaciadoCampo.s + alturaFila - desplazamiento;
    final reservaMenu = cabecera.accion == null
        ? 0.0
        : ObjetivoTactilCampo.minimo + EspaciadoCampo.s;
    final contenidoVisible = opContenido > 0;

    Widget fondoFijo(Widget hijo) =>
        Positioned(left: 0, right: 0, top: 0, height: max, child: hijo);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Íconos claros de la barra de estado sobre el verde, colapsada o no.
      value: BarrasSistemaCampo.sobreBanda(paleta.brillo),
      child: DecoratedBox(
        decoration: BoxDecoration(color: paleta.cabecera, borderRadius: forma),
        child: ClipRRect(
          borderRadius: forma,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // El fondo conserva el alto expandido y se recorta por abajo: el
              // pasto y la foto no se reescalan al colapsar.
              fondoFijo(const FondoPastoCampo()),
              if (contenidoVisible)
                fondoFijo(
                  Opacity(
                    opacity: opContenido,
                    child: FondoPerfilCampo(
                      imagen: cabecera.imagen,
                      alineacionImagen: cabecera.alineacionImagen,
                      conPasto: false,
                    ),
                  ),
                ),
              if (t > 0)
                Opacity(
                  opacity: t,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: CabeceraVerdeCampo.veloPasto(paleta),
                    ),
                  ),
                ),
              if (contenidoVisible)
                Positioned(
                  left: EspaciadoCampo.l,
                  right: EspaciadoCampo.l,
                  top: arribaContenido,
                  height: max,
                  child: IgnorePointer(
                    // Ya casi invisible: no debe recibir toques.
                    ignoring: opContenido < 0.5,
                    child: Opacity(
                      opacity: opContenido,
                      child: Transform.scale(
                        scale: escala,
                        alignment: Alignment.topCenter,
                        // El alto lo da el contenido; si la medida se queda
                        // corta, se recorta en vez de desbordar.
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          minHeight: 0,
                          maxHeight: double.infinity,
                          child: ContenidoPerfilCampo(
                            avatar: cabecera.avatar,
                            nombre: cabecera.nombre,
                            detalle: cabecera.detalle,
                            extra: cabecera.extra,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: EspaciadoCampo.l,
                right: EspaciadoCampo.l,
                top: arribaFila,
                height: alturaFila,
                child: Stack(
                  children: [
                    if (cabecera.insignia case final i? when opInsignia > 0)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IgnorePointer(
                          child: Opacity(opacity: opInsignia, child: i),
                        ),
                      ),
                    if (opTitulo > 0)
                      Positioned.fill(
                        right: reservaMenu,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Opacity(
                            opacity: opTitulo,
                            // Mientras se ve el contenido expandido, su nombre
                            // es el encabezado; al colapsar lo toma la barra.
                            child: Semantics(
                              header: !contenidoVisible,
                              excludeSemantics: contenidoVisible,
                              child: Text(
                                cabecera.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: texto.titleLarge?.copyWith(
                                  color: paleta.sobreCabecera,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (cabecera.accion case final a?)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        // El botón mide 48 y su ícono 28: se corre 10 para que
                        // el ícono quede al ras del margen.
                        child: Transform.translate(
                          offset: const Offset(10, 0),
                          child: a,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
