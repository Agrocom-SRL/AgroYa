import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// La foto de un dron que ya está en el servidor. No es pública: se baja con
/// la sesión de la cuenta ([DronesRepositorio.descargarFoto]) y se recuerda
/// mientras la app vive, para no pedirla de nuevo al reabrir la página. Si no
/// llega, muestra un ícono en vez de romper el layout.
class FotoDronRemota extends StatelessWidget {
  const FotoDronRemota({required this.foto, this.etiqueta, super.key});

  final FotoDelDron foto;

  /// Lo que anuncia el lector de pantalla.
  final String? etiqueta;

  static final _cache = <int, Future<Uint8List>>{};

  /// Vacía lo ya descargado (al cerrar sesión).
  static void limpiarCache() => _cache.clear();

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final vacio = ColoredBox(
      color: paleta.borde,
      child: Center(
        child: Icon(Icons.image_outlined, color: paleta.textoSecundario),
      ),
    );
    final repo = context.read<DronesRepositorio>();
    final futuro = _cache.putIfAbsent(foto.id, () => repo.descargarFoto(foto));
    return Semantics(
      image: true,
      label: etiqueta,
      child: ExcludeSemantics(
        child: FutureBuilder<Uint8List>(
          future: futuro,
          builder: (context, snap) {
            if (snap.hasError) {
              _cache.remove(foto.id);
              return vacio;
            }
            final bytes = snap.data;
            if (bytes == null) return ColoredBox(color: paleta.borde);
            if (bytes.isEmpty) return vacio;
            return Image.memory(
              bytes,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => vacio,
            );
          },
        ),
      ),
    );
  }
}
