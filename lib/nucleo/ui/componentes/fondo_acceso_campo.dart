import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../sobre_foto_campo.dart';
import '../tokens_campo.dart';

/// Marco de las pantallas de acceso (ingreso, registro, recuperación): una
/// foto a sangre y fija detrás, con la marca encima, y una hoja con el
/// formulario sobre la superficie de la paleta. Las dos apps lo usan con su
/// propia foto; la hoja garantiza el contraste de campos, textos y botones, y
/// el velo el del texto que va directo sobre la foto.
///
/// La foto no se mueve ni se deforma con el teclado: el cuerpo no se
/// redimensiona (`resizeToAvoidBottomInset: false`) y es el contenido el que
/// sube con el alto del teclado. Con [desplazable] el encabezado y la hoja
/// se desplazan juntos sobre la foto; sin él, el [child] se encarga de su
/// propio desplazamiento y el encabezado se oculta con el teclado abierto.
class FondoAccesoCampo extends StatelessWidget {
  const FondoAccesoCampo({
    required this.imagen,
    required this.child,
    this.encabezado,
    this.panelExpandido,
    this.alineacion = Alignment.center,
    this.desplazable = true,
    super.key,
  });

  /// Ruta del asset (ver `ImagenesCampo`).
  final String imagen;

  /// Qué parte de la foto queda a la vista al recortarla.
  final Alignment alineacion;

  /// Marca o título que va sobre la foto, en blanco: lo recibe ya sobre el
  /// velo (ver [opacidadVeloTexto]).
  final Widget? encabezado;

  /// Contenido de la hoja.
  final Widget child;

  /// En ancho expandido (iPad horizontal) la foto pasa a un panel lateral
  /// con este contenido y el formulario queda a la derecha sin hoja. Sin él,
  /// el marco de teléfono se usa en todos los anchos.
  final Widget? panelExpandido;

  /// Si la hoja se desplaza con el encabezado (formularios cortos) o su
  /// [child] trae su propio desplazamiento y barras fijas (registro).
  final bool desplazable;

  /// Ancho máximo del formulario dentro de la hoja.
  static const double anchoFormulario = 440;

  /// Opacidad del velo arriba, bajo la barra de estado: sin ella los íconos
  /// claros se pierden sobre un cielo claro.
  static const double opacidadVeloBarraEstado = 0.55;

  /// Opacidad del velo en el medio de la foto: la deja a la vista.
  static const double opacidadVeloFoto = 0.25;

  /// Opacidad mínima del velo en la mitad inferior de la foto, donde va el
  /// texto del [encabezado]. Con blanco puro como peor píxel de la foto, el
  /// texto blanco queda por encima de 4,5:1 (lo vigila
  /// `test/nucleo/ui/fondo_acceso_campo_test.dart`).
  static const double opacidadVeloTexto = 0.72;

  /// Opacidad del velo al pie de la foto, junto a la hoja.
  static const double opacidadVeloPie = 0.8;

  /// Ampliación máxima del texto del encabezado: la foto mide una fracción
  /// fija de la pantalla y el texto de marca no debe salirse de ella. El
  /// formulario sí escala hasta 200 %.
  static const double escalaMaximaEncabezado = 1.3;

  /// Color del velo en [paleta]: el de las cabeceras con pasto (verde de
  /// cabecera en el claro, casi negro en el oscuro).
  static Color colorVelo(PaletaCampo paleta) => paleta.brillo == Brightness.dark
      ? ColoresCampo.veloPastoOscuro
      : paleta.cabecera;

  /// Fracción del alto de la foto desde donde el velo ya es el del texto.
  static const double inicioZonaTexto = 0.5;

  /// Velo de la foto: fuerte arriba (barra de estado), suave en el medio
  /// (foto visible) y de texto desde [inicioZonaTexto].
  static LinearGradient velo(PaletaCampo paleta) {
    final color = colorVelo(paleta);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, 0.25, inicioZonaTexto, 1],
      colors: [
        color.withValues(alpha: opacidadVeloBarraEstado),
        color.withValues(alpha: opacidadVeloFoto),
        color.withValues(alpha: opacidadVeloTexto),
        color.withValues(alpha: opacidadVeloPie),
      ],
    );
  }

  /// Alto de la foto: una fracción de la pantalla, con tope en tablets.
  static double alturaFoto(Size pantalla) =>
      (pantalla.height * 0.36).clamp(240.0, 360.0);

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final pantalla = MediaQuery.sizeOf(context);
    final expandido =
        panelExpandido != null &&
        ClasePantallaCampo.deAncho(pantalla.width) ==
            ClasePantallaCampo.expandido;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Íconos claros de la barra de estado: arriba siempre hay velo oscuro.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: paleta.fondo,
        resizeToAvoidBottomInset: false,
        body: expandido ? _cuerpoExpandido(context) : _cuerpoTelefono(context),
      ),
    );
  }

  Widget _cuerpoExpandido(BuildContext context) {
    final pantalla = MediaQuery.sizeOf(context);
    final inferior = MediaQuery.viewInsetsOf(context).bottom;
    final margen = EspaciadoCampo.margenLateral(pantalla.width);
    return Row(
      children: [
        Expanded(flex: 5, child: panelExpandido!),
        Expanded(
          flex: 6,
          child: Padding(
            padding: EdgeInsets.only(bottom: inferior),
            child: SafeArea(
              child: !desplazable
                  ? child
                  : Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: margen,
                          vertical: EspaciadoCampo.xl,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: anchoFormulario,
                          ),
                          child: child,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cuerpoTelefono(BuildContext context) {
    final paleta = context.paleta;
    final media = MediaQuery.of(context);
    final alto = alturaFoto(media.size);
    final margen = EspaciadoCampo.margenLateral(media.size.width);
    final teclado = media.viewInsets.bottom > 0;
    final arriba = media.padding.top;
    // La hoja sube hasta cubrir la mitad de su radio de la foto, para que la
    // foto asome en las esquinas redondeadas.
    final espacioFoto = math.max(0.0, alto - RadioCampo.hoja / 2 - arriba);
    Widget cabecera() {
      final contenido = encabezado;
      return Padding(
        padding: EdgeInsets.only(top: arriba),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: espacioFoto),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: contenido == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      margen,
                      EspaciadoCampo.s,
                      margen,
                      EspaciadoCampo.xl,
                    ),
                    child: MediaQuery(
                      data: media.copyWith(
                        textScaler: media.textScaler.clamp(
                          maxScaleFactor: escalaMaximaEncabezado,
                        ),
                      ),
                      child: contenido,
                    ),
                  ),
          ),
        ),
      );
    }

    final hoja = Material(
      color: paleta.superficie,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(RadioCampo.hoja),
        ),
      ),
      child: desplazable
          ? SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: anchoFormulario),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      margen,
                      EspaciadoCampo.xl,
                      margen,
                      EspaciadoCampo.xl,
                    ),
                    child: child,
                  ),
                ),
              ),
            )
          : child,
    );

    final contenido = desplazable
        ? LayoutBuilder(
            // La hoja llega al borde de abajo aunque el contenido sea corto.
            builder: (context, c) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cabecera(),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0.0,
                        c.maxHeight - arriba - espacioFoto,
                      ),
                    ),
                    child: hoja,
                  ),
                ],
              ),
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (teclado)
                SizedBox(height: arriba + EspaciadoCampo.s)
              else
                cabecera(),
              Expanded(child: hoja),
            ],
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: alto,
          child: _FotoConVelo(
            imagen: imagen,
            alineacion: alineacion,
            velo: velo(paleta),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: contenido,
        ),
      ],
    );
  }
}

class _FotoConVelo extends StatelessWidget {
  const _FotoConVelo({
    required this.imagen,
    required this.alineacion,
    required this.velo,
  });

  final String imagen;
  final Alignment alineacion;
  final LinearGradient velo;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Se decodifica al ancho de la pantalla, no al del archivo.
    final ancho = (media.size.width * media.devicePixelRatio).round();
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            imagen,
            fit: BoxFit.cover,
            alignment: alineacion,
            cacheWidth: ancho,
            excludeFromSemantics: true,
          ),
          DecoratedBox(decoration: BoxDecoration(gradient: velo)),
        ],
      ),
    );
  }
}

/// Barra de una pantalla de acceso secundaria (recuperar acceso, cuenta ya
/// registrada) que va como encabezado de [FondoAccesoCampo]: flecha para
/// volver y título, en blanco sobre el velo de la foto.
class BarraSobreFotoAcceso extends StatelessWidget {
  const BarraSobreFotoAcceso({this.titulo, super.key});

  final String? titulo;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final titulo = this.titulo;
    return Row(
      children: [
        Transform.translate(
          offset: const Offset(-EspaciadoCampo.m, 0),
          child: IconButton(
            key: const Key('acceso-volver'),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            constraints: const BoxConstraints.tightFor(
              width: ObjetivoTactilCampo.guantes,
              height: ObjetivoTactilCampo.guantes,
            ),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
            color: SobreFotoCampo.texto,
          ),
        ),
        if (titulo != null)
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                titulo,
                style: texto.titleLarge?.copyWith(color: SobreFotoCampo.texto),
              ),
            ),
          ),
      ],
    );
  }
}
