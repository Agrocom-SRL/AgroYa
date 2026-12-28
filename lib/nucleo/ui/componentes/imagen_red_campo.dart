import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../entorno/url_servidor.dart';
import '../paleta_campo.dart';

/// Imagen que viene del backend (fotos de avance, del dron, del perfil o del
/// terreno) o un recurso empaquetado (`assets/…`).
///
/// Las de red se guardan en disco (`cached_network_image`): con mala señal una
/// foto ya vista no se vuelve a pedir. Mientras carga muestra un fondo tenue y,
/// si falla, un ícono; nunca rompe el layout. [respaldo] reemplaza a ambos
/// cuando ya hay algo debajo (las iniciales de un avatar).
class ImagenRedCampo extends StatelessWidget {
  const ImagenRedCampo({
    required this.referencia,
    this.ancho,
    this.alto,
    this.fit = BoxFit.cover,
    this.respaldo,
    this.rutaRespaldo,
    this.cargando,
    this.error,
    super.key,
  });

  /// `assets/…` o una URL. Las relativas del servidor (`/api/…`) se completan
  /// aquí con la base de la API: quien la usa pasa lo que recibió.
  final String referencia;
  final double? ancho;
  final double? alto;
  final BoxFit fit;
  final Widget? respaldo;

  /// `assets/…` que se muestra mientras carga y si la foto de red no llega
  /// (por ejemplo, porque venció su URL firmada).
  final String? rutaRespaldo;

  /// Lo que se ve mientras carga y si falla, cuando la pantalla necesita algo
  /// más que el fondo tenue y el ícono (la foto a pantalla completa).
  final Widget? cargando;
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    if (referencia.startsWith('assets/')) {
      return Image.asset(
        referencia,
        width: ancho,
        height: alto,
        fit: fit,
        errorBuilder: (_, _, _) => error ?? _vacio(context),
      );
    }
    final ruta = rutaRespaldo;
    final respaldo =
        this.respaldo ??
        (ruta == null
            ? null
            : Image.asset(ruta, width: ancho, height: alto, fit: fit));
    return CachedNetworkImage(
      // Sin `cacheKey` propio: la clave es la URL completa, con su firma. Con
      // la ruta sola, una foto cambiada seguiría mostrando la anterior.
      imageUrl: resolverUrlServidor(referencia),
      width: ancho,
      height: alto,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (context, _) => cargando ?? respaldo ?? _cargando(context),
      errorWidget: (context, _, _) => error ?? respaldo ?? _vacio(context),
    );
  }

  Widget _cargando(BuildContext context) =>
      ColoredBox(color: context.paleta.borde);

  Widget _vacio(BuildContext context) {
    final paleta = context.paleta;
    return ColoredBox(
      color: paleta.borde,
      child: Center(
        child: Icon(Icons.image_outlined, color: paleta.textoSecundario),
      ),
    );
  }
}
