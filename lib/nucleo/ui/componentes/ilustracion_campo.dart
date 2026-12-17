import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Ilustraciones de Storyset (procedencia en
/// `assets/ilustraciones/FUENTES.md`) de los estados vacíos, de error, de
/// «no encontrado», sin conexión y de los documentos por subir. Una entrada por archivo.
enum IlustracionCampo {
  vacioSolicitudes('vacio_solicitudes', 1),
  vacioOfertas('vacio_ofertas', 1.5),
  vacioPropiedades('vacio_propiedades', 1.5),
  vacioCultivos('vacio_cultivos', 1),
  vacioContactos('vacio_contactos', 1),
  vacioChat('vacio_chat', 1),
  vacioAvisos('vacio_avisos', 1),
  vacioCalificaciones('vacio_calificaciones', 1),
  vacioMapaOperador('vacio_mapa_operador', 1),
  vacioMisOfertas('vacio_mis_ofertas', 1),
  vacioServicios('vacio_servicios', 1),
  vacioDrones('vacio_drones', 1),
  vacioDocumentos('vacio_documentos', 1),
  documentoSelfie('documento_selfie', 1),
  documentoCedula('documento_cedula', 1),
  sinResultados('sin_resultados', 1.5),
  noEncontrado('no_encontrado', 1.5),
  sinRed('sin_red', 1),
  error('error', 1);

  const IlustracionCampo(this.archivo, this.relacionAspecto);

  /// Nombre del archivo, sin la extensión.
  final String archivo;

  /// Ancho entre alto del `viewBox` (500 × 500 o 750 × 500).
  final double relacionAspecto;

  String get ruta => 'assets/ilustraciones/$archivo.svg';
}

/// Una [IlustracionCampo] a todo el ancho disponible, con su relación de
/// aspecto, centrada y sin pasar de [IlustracionMedidasCampo.anchoMaximo] de
/// ancho ni de [IlustracionMedidasCampo.fraccionAlto] del [altoDisponible].
///
/// Es decorativa: queda fuera de la semántica. Si el archivo no está, pinta
/// [respaldo] (el ícono de siempre) en vez de romper. Entra con un fundido
/// breve, que se omite con «reducir movimiento».
///
/// En tema oscuro los grises claros de fondo de los SVG pasan a superficies
/// del tema y los contornos oscuros a un tono claro (ver [_MapaOscuro]); el
/// verde de la marca no cambia.
class IlustracionEstadoCampo extends StatelessWidget {
  const IlustracionEstadoCampo({
    required this.ilustracion,
    this.respaldo,
    this.altoDisponible,
    super.key,
  });

  final IlustracionCampo ilustracion;

  /// Qué pintar si el archivo no carga.
  final Widget? respaldo;

  /// Alto del que sale el tope de la ilustración; por defecto, el de la
  /// pantalla.
  final double? altoDisponible;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final alto = altoDisponible ?? MediaQuery.sizeOf(context).height;
    final tope = alto * IlustracionMedidasCampo.fraccionAlto;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, c) {
          var ancho = c.maxWidth.isFinite
              ? c.maxWidth.clamp(0.0, IlustracionMedidasCampo.anchoMaximo)
              : IlustracionMedidasCampo.anchoMaximo;
          var altura = ancho / ilustracion.relacionAspecto;
          if (altura > tope) {
            altura = tope;
            ancho = altura * ilustracion.relacionAspecto;
          }
          final dibujo = SvgPicture.asset(
            ilustracion.ruta,
            width: ancho,
            height: altura,
            fit: BoxFit.contain,
            colorMapper: paleta.brillo == Brightness.dark
                ? _MapaOscuro(paleta)
                : null,
            errorBuilder: (_, _, _) =>
                respaldo ?? SizedBox(width: ancho, height: altura),
          );
          return Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.media,
              ),
              curve: MovimientoCampo.entrada,
              builder: (_, valor, hijo) => Opacity(opacity: valor, child: hijo),
              child: SizedBox(width: ancho, height: altura, child: dibujo),
            ),
          );
        },
      ),
    );
  }
}

/// Lleva los colores de la ilustración al tema oscuro: los grises de fondo
/// (`#F0F0F0`, `#F5F5F5`, `#EBEBEB`, `#E6E6E6`, `#E0E0E0`, `#FAFAFA` y el
/// blanco) a tonos de superficie y los contornos oscuros (`#263238`,
/// `#37474F`, `#455A64`) a un tono claro legible. Todo sale de la paleta.
@immutable
class _MapaOscuro extends ColorMapper {
  const _MapaOscuro(this.paleta);

  final PaletaCampo paleta;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    return switch (color.toARGB32() & 0xFFFFFF) {
      0xFFFFFF || 0xFAFAFA => paleta.superficieElevada,
      0xF5F5F5 || 0xF0F0F0 => paleta.superficie,
      0xEBEBEB || 0xE6E6E6 => paleta.superficie2,
      0xE0E0E0 => paleta.borde,
      0x263238 => paleta.textoSecundario,
      0x37474F || 0x455A64 => paleta.bordeFuerte,
      _ => color,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is _MapaOscuro && other.paleta == paleta;

  @override
  int get hashCode => paleta.hashCode;
}
