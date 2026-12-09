import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Foto de avance, del dron o del chat. Una ruta `assets/…` es un recurso
/// empaquetado (la demo); cualquier otra se descarga con [descargar] (la
/// sesión de la cuenta), en memoria y sin caché en disco, porque
/// las fotos del servidor no son públicas. Mientras carga muestra un fondo
/// tenue y, si falla, un ícono: nunca rompe el layout.
class FotoRemota extends StatelessWidget {
  const FotoRemota({
    required this.ruta,
    required this.descargar,
    this.alto,
    this.ancho,
    this.etiqueta,
    this.ajuste = BoxFit.cover,
    this.conMarco = true,
    super.key,
  });

  final String ruta;

  /// Descarga autenticada de la foto (el repositorio de la app).
  final Future<Uint8List> Function(String ruta) descargar;
  final double? alto;
  final double? ancho;

  /// Lo que anuncia el lector de pantalla.
  final String? etiqueta;

  /// Cómo llena su caja: recortada, o entera en un visor.
  final BoxFit ajuste;

  /// Sin marco no recorta ni anuncia nada: quien la contiene (una celda de
  /// la galería) ya lo hace.
  final bool conMarco;

  /// Descargas ya hechas: una foto no cambia, y volver a abrir la pantalla
  /// no debe volver a pedirla. Se vacía al cerrar sesión.
  static final _cache = <String, Future<Uint8List>>{};

  static void limpiarCache() => _cache.clear();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    Widget marco(Widget hijo) => !conMarco
        ? hijo
        : Semantics(
            image: true,
            label: etiqueta ?? l10n.comunFoto,
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(RadioCampo.chip),
                child: SizedBox(width: ancho, height: alto, child: hijo),
              ),
            ),
          );
    final vacio = ColoredBox(
      color: paleta.borde,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: paleta.textoSecundario,
          size: 28,
        ),
      ),
    );
    if (ruta.startsWith('assets/')) {
      return marco(
        Image.asset(ruta, fit: ajuste, errorBuilder: (_, _, _) => vacio),
      );
    }
    final futuro = _cache.putIfAbsent(ruta, () => descargar(ruta));
    return marco(
      FutureBuilder<Uint8List>(
        future: futuro,
        builder: (context, snap) {
          if (snap.hasError) {
            _cache.remove(ruta);
            return vacio;
          }
          final bytes = snap.data;
          if (bytes == null) return ColoredBox(color: paleta.borde);
          return Image.memory(
            bytes,
            fit: ajuste,
            errorBuilder: (_, _, _) => vacio,
          );
        },
      ),
    );
  }
}
